extends Node3D

const PLAYER_SPEED := 6.0
const START_MONEY := 120
const MAX_CARRY := 12

var money := START_MONEY
var carried := 0
var gym_level := 1
var machines := 3
var visitors := 0
var income_timer := 0.0
var move_input := Vector2.ZERO
var joystick_active := false
var joystick_origin := Vector2.ZERO
var joystick_vector := Vector2.ZERO
var player: CharacterBody3D
var camera_pivot: Node3D
var carry_visuals: Array[Node3D] = []
var hud_label: Label
var message_label: Label
var money_label: Label
var interact_button: Button
var unlock_area: Area3D
var delivery_area: Area3D
var collectables: Array[Area3D] = []
var unlocked := false

func _ready() -> void:
    _build_world()
    _build_player()
    _build_hud()
    _spawn_collectables(22)
    _spawn_visitors()
    _refresh_hud()
    _show_message("СОБИРАЙ ГАНТЕЛИ И ПОПОЛНЯЙ ЗАЛ!")

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.62, 0.78)
    environment.ambient_light_energy = 0.75
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.4
    sun.shadow_enabled = true
    add_child(sun)

    _box("Gym Floor", Vector3(0, -0.25, 0), Vector3(28, 0.5, 24), Color(0.12, 0.15, 0.19))
    _box("Back Wall", Vector3(0, 3.2, -12), Vector3(28, 6.4, 0.5), Color(0.08, 0.11, 0.16))
    _box("Left Wall", Vector3(-14, 3.2, 0), Vector3(0.5, 6.4, 24), Color(0.08, 0.11, 0.16))
    _box("Right Wall", Vector3(14, 3.2, 0), Vector3(0.5, 6.4, 24), Color(0.08, 0.11, 0.16))
    _box("Front Trim", Vector3(0, 0.05, 11.8), Vector3(28, 0.2, 0.25), Color(0.1, 0.8, 0.62))

    # Rubber training mats
    for i in range(4):
        _box("Training Mat", Vector3(-8.5 + i * 5.7, 0.015, -2.0), Vector3(4.8, 0.04, 7.5), Color(0.17, 0.20, 0.25))

    # Reception and branding
    _box("Reception Desk", Vector3(0, 0.65, 8.5), Vector3(5.5, 1.3, 1.4), Color(0.04, 0.52, 0.42))
    _box("Desk Top", Vector3(0, 1.35, 8.5), Vector3(5.8, 0.15, 1.6), Color(0.12, 0.9, 0.68))
    _box("GYM RUSH Sign", Vector3(0, 4.9, -11.65), Vector3(9.5, 1.1, 0.16), Color(0.05, 0.8, 0.62))
    _box("Sign Glow", Vector3(0, 5.55, -11.6), Vector3(5.5, 0.12, 0.12), Color(1.0, 0.72, 0.2))

    # Existing machines
    _create_machine(Vector3(-8.5, 0, -3.0), Color(0.12, 0.65, 0.95), "BENCH")
    _create_machine(Vector3(-2.8, 0, -3.0), Color(0.95, 0.48, 0.16), "CABLE")
    _create_machine(Vector3(8.5, 0, -3.0), Color(0.62, 0.35, 0.95), "PRESS")

    # Dumbbell racks
    _box("Dumbbell Rack", Vector3(-8.5, 0.55, 3.0), Vector3(4.2, 0.9, 0.8), Color(0.22, 0.25, 0.3))
    for j in range(5):
        _make_dumbbell(Vector3(-10.0 + j * 0.75, 1.15, 3.0), 0.7)

    # Treadmill display
    for i in range(3):
        var x := 3.2 + i * 2.4
        _box("Treadmill Base", Vector3(x, 0.35, 3.0), Vector3(1.5, 0.25, 3.0), Color(0.08, 0.1, 0.13))
        _box("Treadmill Belt", Vector3(x, 0.5, 3.0), Vector3(1.25, 0.06, 2.6), Color(0.25, 0.29, 0.34))
        _box("Treadmill Console", Vector3(x, 1.35, 1.65), Vector3(1.3, 1.3, 0.12), Color(0.08, 0.75, 0.6))
        _box("Treadmill Handle", Vector3(x, 1.0, 1.9), Vector3(1.5, 0.08, 0.12), Color(0.35, 0.4, 0.45))

    # Locked expansion zone
    _box("Expansion Floor", Vector3(0, 0.025, -8.7), Vector3(25, 0.06, 5.5), Color(0.13, 0.18, 0.22))
    _box("Expansion Stripe", Vector3(0, 0.08, -6.0), Vector3(25, 0.12, 0.16), Color(1.0, 0.68, 0.12))
    unlock_area = Area3D.new()
    unlock_area.name = "UnlockZone"
    unlock_area.position = Vector3(0, 0.5, -8.5)
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(4.0, 1.5, 3.0)
    col.shape = shape
    unlock_area.add_child(col)
    unlock_area.body_entered.connect(_on_unlock_entered)
    unlock_area.body_exited.connect(_on_unlock_exited)
    add_child(unlock_area)
    _box("Unlock Pad", Vector3(0, 0.12, -8.5), Vector3(3.8, 0.12, 2.8), Color(0.9, 0.55, 0.08))
    _label_3d("EXPAND  $250", Vector3(0, 1.0, -8.5), 28, Color(1.0, 0.9, 0.55))

    delivery_area = Area3D.new()
    delivery_area.name = "DeliveryZone"
    delivery_area.position = Vector3(0, 0.6, 6.3)
    var dcol := CollisionShape3D.new()
    var dshape := BoxShape3D.new()
    dshape.size = Vector3(6.5, 1.6, 2.4)
    dcol.shape = dshape
    delivery_area.add_child(dcol)
    delivery_area.body_entered.connect(_on_delivery_entered)
    add_child(delivery_area)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 0.95, 5.0)
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.55
    var body_mesh := MeshInstance3D.new()
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.0
    body_mesh.material_override = _mat(Color(0.08, 0.78, 0.62))
    player.add_child(body_mesh)
    var head := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.29
    sphere.height = 0.58
    head.mesh = sphere
    head.position = Vector3(0, 0.9, 0)
    head.material_override = _mat(Color(0.95, 0.72, 0.53))
    player.add_child(head)
    var collision := CollisionShape3D.new()
    var cshape := CapsuleShape3D.new()
    cshape.radius = 0.42
    cshape.height = 1.7
    collision.shape = cshape
    player.add_child(collision)
    add_child(player)

    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 5.5, 9.0)
    player.add_child(camera_pivot)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 1.5, 8.5)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    camera.fov = 58
    camera.current = true
    camera_pivot.add_child(camera)

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18, 18)
    panel.custom_minimum_size = Vector2(280, 116)
    layer.add_child(panel)
    var vbox := VBoxContainer.new()
    panel.add_child(vbox)
    money_label = Label.new()
    money_label.add_theme_font_size_override("font_size", 25)
    money_label.add_theme_color_override("font_color", Color(0.1, 0.85, 0.63))
    vbox.add_child(money_label)
    hud_label = Label.new()
    hud_label.add_theme_font_size_override("font_size", 17)
    vbox.add_child(hud_label)
    message_label = Label.new()
    message_label.position = Vector2(0, 140)
    message_label.size = Vector2(1280, 45)
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.add_theme_font_size_override("font_size", 24)
    message_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.3))
    layer.add_child(message_label)

    var hint := Label.new()
    hint.text = "WASD / СТИК — ДВИЖЕНИЕ     E / КНОПКА — ДЕЙСТВИЕ"
    hint.position = Vector2(350, 20)
    hint.size = Vector2(580, 40)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_font_size_override("font_size", 16)
    layer.add_child(hint)

    # Touch joystick
    var stick := Control.new()
    stick.position = Vector2(35, 470)
    stick.size = Vector2(170, 170)
    stick.mouse_filter = Control.MOUSE_FILTER_STOP
    stick.draw.connect(func():
        stick.draw_circle(Vector2(85, 85), 76, Color(0.05, 0.08, 0.12, 0.45))
        stick.draw_circle(Vector2(85 + joystick_vector.x * 48, 85 + joystick_vector.y * 48), 34, Color(0.1, 0.85, 0.65, 0.8))
    )
    stick.gui_input.connect(func(event):
        if event is InputEventScreenTouch:
            joystick_active = event.pressed
            if event.pressed:
                joystick_origin = event.position
            else:
                joystick_vector = Vector2.ZERO
                move_input = Vector2.ZERO
            stick.queue_redraw()
        elif event is InputEventScreenDrag and joystick_active:
            var delta: Vector2 = event.position - joystick_origin
            joystick_vector = (delta / 55.0).limit_length(1.0)
            move_input = joystick_vector
            stick.queue_redraw()
    )
    layer.add_child(stick)

    interact_button = Button.new()
    interact_button.text = "ДЕЙСТВИЕ"
    interact_button.position = Vector2(1040, 545)
    interact_button.size = Vector2(190, 105)
    interact_button.add_theme_font_size_override("font_size", 22)
    interact_button.pressed.connect(_interact)
    layer.add_child(interact_button)

    var keyboard_hint := Label.new()
    keyboard_hint.text = "E"
    keyboard_hint.position = Vector2(1115, 650)
    keyboard_hint.size = Vector2(40, 28)
    keyboard_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layer.add_child(keyboard_hint)

func _physics_process(delta: float) -> void:
    var input_vec := Vector2.ZERO
    input_vec.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    input_vec.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if move_input.length() > 0.08:
        input_vec = move_input
    input_vec = input_vec.limit_length(1.0)
    var direction := Vector3(input_vec.x, 0, input_vec.y)
    player.velocity.x = direction.x * PLAYER_SPEED
    player.velocity.z = direction.z * PLAYER_SPEED
    player.velocity.y = 0
    player.move_and_slide()
    if direction.length() > 0.1:
        player.rotation.y = atan2(direction.x, direction.z)
    income_timer += delta
    if income_timer >= 3.0:
        income_timer = 0.0
        if machines > 0:
            money += machines * 2
            visitors = min(visitors + 1, 30)
            _refresh_hud()
    if Input.is_action_just_pressed("ui_accept") or Input.is_key_pressed(KEY_E):
        _interact()

func _interact() -> void:
    if _inside_unlock:
        if not unlocked:
            if money >= 250:
                money -= 250
                unlocked = true
                gym_level = 2
                _box("New Zone Floor", Vector3(0, 0.07, -8.5), Vector3(23, 0.08, 5.0), Color(0.18, 0.22, 0.28))
                _create_machine(Vector3(-7, 0, -8.5), Color(0.95, 0.35, 0.5), "SQUAT")
                _create_machine(Vector3(0, 0, -8.5), Color(0.25, 0.7, 1.0), "ROW")
                _create_machine(Vector3(7, 0, -8.5), Color(0.9, 0.7, 0.15), "BIKE")
                machines += 3
                _show_message("НОВАЯ ЗОНА ОТКРЫТА!")
            else:
                _show_message("НУЖНО ЕЩЁ $%d" % (250 - money))
        else:
            _show_message("ЗОНА УЖЕ ОТКРЫТА")
    elif carried > 0:
        var gained := carried * 15
        money += gained
        machines += max(1, int(carried / 3))
        _clear_carry()
        _show_message("ОБОРУДОВАНИЕ УСТАНОВЛЕНО! +$%d" % gained)
    else:
        _show_message("СОБЕРИ ГАНТЕЛИ НА СТОЙКЕ")

func _on_unlock_entered(body: Node3D) -> void:
    if body == player:
        _inside_unlock = true
        _show_message("НАЖМИ ДЕЙСТВИЕ, ЧТОБЫ ОТКРЫТЬ ЗОНУ ЗА $250")

var _inside_unlock := false

func _on_unlock_exited(body: Node3D) -> void:
    if body == player:
        _inside_unlock = false

func _on_delivery_entered(body: Node3D) -> void:
    if body == player and carried > 0:
        _show_message("НАЖМИ ДЕЙСТВИЕ, ЧТОБЫ УСТАНОВИТЬ ОБОРУДОВАНИЕ")

func _spawn_collectables(amount: int) -> void:
    for i in range(amount):
        var item := Area3D.new()
        item.position = Vector3(randf_range(-11, 11), 0.55, randf_range(-1, 5.5))
        var mesh := MeshInstance3D.new()
        var cylinder := CylinderMesh.new()
        cylinder.top_radius = 0.22
        cylinder.bottom_radius = 0.22
        cylinder.height = 0.42
        mesh.mesh = cylinder
        mesh.rotation_degrees.z = 90
        mesh.material_override = _mat(Color(0.95, 0.65, 0.12))
        item.add_child(mesh)
        var shape_node := CollisionShape3D.new()
        var shape := SphereShape3D.new()
        shape.radius = 0.65
        shape_node.shape = shape
        item.add_child(shape_node)
        item.body_entered.connect(func(body): _collect_item(item, body))
        add_child(item)
        collectables.append(item)

func _collect_item(item: Area3D, body: Node3D) -> void:
    if body != player or carried >= MAX_CARRY:
        return
    carried += 1
    _add_carry_visual()
    item.queue_free()
    collectables.erase(item)
    _refresh_hud()
    if carried == MAX_CARRY:
        _show_message("СТОПКА ЗАПОЛНЕНА! НЕСИ К ЗОНЕ УСТАНОВКИ")

func _add_carry_visual() -> void:
    var node := Node3D.new()
    node.position = Vector3(0, 1.0 + carried * 0.28, -0.15)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.65, 0.22, 0.42)
    mesh.mesh = box
    mesh.material_override = _mat(Color(0.95, 0.65, 0.12))
    node.add_child(mesh)
    player.add_child(node)
    carry_visuals.append(node)

func _clear_carry() -> void:
    for node in carry_visuals:
        if is_instance_valid(node):
            node.queue_free()
    carry_visuals.clear()
    carried = 0
    _refresh_hud()
    if collectables.size() < 8:
        _spawn_collectables(12)

func _spawn_visitors() -> void:
    for i in range(5):
        var visitor := Node3D.new()
        visitor.position = Vector3(randf_range(-9, 9), 0.85, randf_range(-5, 1))
        var body := MeshInstance3D.new()
        var capsule := CapsuleMesh.new()
        capsule.radius = 0.32
        capsule.height = 1.4
        body.mesh = capsule
        body.material_override = _mat([Color(0.9,0.3,0.35), Color(0.25,0.55,0.95), Color(0.9,0.75,0.2)][i % 3])
        visitor.add_child(body)
        add_child(visitor)

func _create_machine(pos: Vector3, color: Color, title: String) -> void:
    _box(title + " Base", pos + Vector3(0, 0.25, 0), Vector3(1.7, 0.5, 1.3), Color(0.08, 0.1, 0.13))
    _box(title + " Seat", pos + Vector3(0, 0.85, 0.15), Vector3(0.9, 0.22, 0.75), Color(0.12, 0.15, 0.18))
    _box(title + " Upright", pos + Vector3(-0.65, 1.25, -0.4), Vector3(0.12, 2.1, 0.12), color)
    _box(title + " Bar", pos + Vector3(0.0, 2.2, -0.4), Vector3(1.6, 0.12, 0.12), color)
    _label_3d(title, pos + Vector3(0, 2.65, 0), 20, Color.WHITE)

func _make_dumbbell(pos: Vector3, scale_value: float) -> void:
    var bar := MeshInstance3D.new()
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.07 * scale_value
    cyl.bottom_radius = 0.07 * scale_value
    cyl.height = 0.65 * scale_value
    bar.mesh = cyl
    bar.rotation_degrees.z = 90
    bar.position = pos
    bar.material_override = _mat(Color(0.7, 0.75, 0.8))
    add_child(bar)

func _box(n: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.name = n
    mesh.position = pos
    mesh.material_override = _mat(color)
    add_child(mesh)
    return mesh

func _mat(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = 0.12
    material.roughness = 0.58
    return material

func _label_3d(text_value: String, pos: Vector3, font_size: int, color: Color) -> void:
    var label := Label3D.new()
    label.text = text_value
    label.position = pos
    label.font_size = font_size
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.modulate = color
    add_child(label)

func _refresh_hud() -> void:
    if money_label:
        money_label.text = "💵  $%d" % money
        hud_label.text = "Гантели: %d/%d   |   Тренажёры: %d\nПосетители: %d   |   Уровень зала: %d" % [carried, MAX_CARRY, machines, visitors, gym_level]

func _show_message(text_value: String) -> void:
    if message_label:
        message_label.text = text_value
