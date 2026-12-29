# GYM RUSH — cloud Android build

This is the uploaded Godot 4.3 project with a GitHub Actions workflow and Android export preset added.

## Build APK in GitHub Actions

1. Create a new empty GitHub repository named `GYM-RUSH`.
2. Upload the **contents** of this folder to the repository root (not the ZIP file itself).
3. Open the repository's **Actions** tab.
4. Select **Build Android APK** and press **Run workflow**. A push to `main` also starts a build.
5. When the run finishes successfully, open the run and download the artifact named `GYM-RUSH-Android-APK`.
6. Extract the artifact ZIP; it contains `GYM_RUSH.apk`.

The workflow uses a Godot CI container. APK creation is not complete until the GitHub Actions run succeeds.

## Notes

- This archive is source code, not an APK.
- The uploaded source was the earlier `GYM_RUSH_Godot_Project.zip` version (four project files). It is not the later Industrial Visual Pass archive.
- This is a debug APK for testing, not a Play Store release.
