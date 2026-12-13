# Ashfall: Meridian — Android

The game is the Godot project in `godot/` (Godot 4.8, Mobile renderer, Android first). Its plan and the history of
every build are in `godot/PLAN.md`; credits and licences in `godot/CREDITS.md`.

## Getting the APK
Every push to `main` that touches `godot/` builds it on GitHub (`.github/workflows/godot-apk.yml`) and publishes a
release named `godot-N` with:
- `AshfallMeridian.apk`, the full game, to install (allow "install unknown apps" for your browser or Files app);
- `e4.8-base-N.pck` and `e4.8-patch-bN.pck`, update packs the installed game downloads for itself.

Every build is signed with the same key (`godot/keys/debug.keystore`), so new versions install over old ones and keep
your save.

## The old WebView build
The first Ashfall (builds 1–13: three.js in an Android WebView) lived in `app/` until build 55. The Godot game has
everything it had and more, so it was retired: its last state is kept on the branch **`webview-final`**
(`git checkout webview-final` to see it, or pick that branch on GitHub).
