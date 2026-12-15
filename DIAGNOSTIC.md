# rh26 one-tap CAPackage diagnostic export

This update adds a one-tap export flow so no terminal or file manager is needed. After installing and respringing, the SpringBoard-side bounded CAPackage trace is retained in the tweak's shared preferences domain. The Settings preference page reads it and presents the native share sheet, creating a temporary `.log` file only when you tap Export.

**The existing rh24 CAPackage cleaner remains enabled** in this diagnostic package. New logging does not add any view/layer property writes and does not inspect image pixels. The cleaner's prior behavior remains in effect.

## Capture and share

1. Install rh26 and respring.
2. In Settings, open **Home Backdrop Glass Test** and ensure the master and **灵动岛液态** switches are on.
3. Return to SpringBoard. Reproduce the island with the left/right activity icons, leave it stable for several seconds, then collapse/reopen once. Wait two seconds for the buffered log to flush.
4. Return to **Settings → Home Backdrop Glass Test → 诊断 → 导出灵动岛诊断日志**.
5. In the iOS share sheet, choose **存储到“文件”** and save somewhere easy to find, or share the `.log` file directly to this chat if the app appears as a share target. Then attach/upload the saved file here.

The export includes only bounded view/layer metadata and the hook/install/candidate trace; it does not include screenshot pixels or app text. It can contain class names, layer names (truncated to 80 characters), and process-local object addresses. Please share only the exported diagnostic `.log` file.

## Diagnostic bounds and meaning

- At most 8 visible active candidate hosts per SpringBoard process.
- At most 24 layer/mask records per snapshot, depth 5, and at least one second between samples of the same host.
- Retained text buffer capped at 96 Ki characters; older lines are trimmed first.
- Hook install/hit records show callback status, not proof that a given layer owns the visible black pod. Interpret against the video and stable UI state.
