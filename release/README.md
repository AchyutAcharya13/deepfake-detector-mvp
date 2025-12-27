Deepfake Detector — MVP

Files in this folder:
- flutter_app2-windows.zip  — ZIP package containing the release build (exe + DLLs)
- index.html               — Minimal landing page with a download link

How to serve locally

1. From the project root run a quick static server (requires Python 3):

```powershell
cd release
python -m http.server 8000
```

2. Open http://localhost:8000 in your browser and click the download link.

How to publish (quick):
- Option A: Push repository to GitHub and enable GitHub Pages (set source to `release/` branch/folder) — then the page will be served publicly.
- Option B: Upload `flutter_app2-windows.zip` to a file hosting service (Dropbox/Google Drive/Your server) and share the link.

Notes:
- The app is a native Windows build and must be distributed with the included DLLs.
- Consider code signing and packaging into an installer for production.
