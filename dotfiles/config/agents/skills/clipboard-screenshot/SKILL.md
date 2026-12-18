---
name: clipboard-screenshot
description: >-
  Extract an image or screenshot from the system clipboard to a temporary PNG
  file and inspect it with the file-reading tool. Use whenever the user says a
  screenshot, image, or error capture is on their clipboard, or asks you to look
  at what they just copied/screenshotted.
---

# Clipboard Screenshot

Read an image from the OS clipboard by saving it to a PNG file and opening that
file with your `read` tool.

## Workflow

1. Pick a temporary output path.
   - Prefer the session's approved temp directory if one is provided (for
     example `$TMPDIR` or the harness temp dir), otherwise `/tmp`.
   - Use a filename like `clipboard-screenshot.png`.

2. Run the helper script from this skill's directory (or the inline command
   below):

   ```bash
   ~/.config/agents/skills/clipboard-screenshot/scripts/save-clipboard-image.sh "${TMPDIR:-/tmp}/clipboard-screenshot.png"
   ```

3. Call your `read` tool on the printed `.png` path to view the screenshot.

## Inline Commands (if running without the script)

### macOS

Uses `pngpaste` if installed, otherwise `swift` with `AppKit`'s `NSPasteboard`
(avoids `osascript`, which can hang in `?E` exit state under background-service
shells):

```bash
swift - "${TMPDIR:-/tmp}/clipboard-screenshot.png" <<'SWIFT'
import AppKit
import Foundation
let outURL = URL(fileURLWithPath: CommandLine.arguments[1])
let pb = NSPasteboard.general
if let png = pb.data(forType: .png) {
    try png.write(to: outURL, options: .atomic)
    print(outURL.path)
} else if let img = NSImage(pasteboard: pb),
          let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) {
    try png.write(to: outURL, options: .atomic)
    print(outURL.path)
} else {
    fputs("error: clipboard does not contain image data\n", stderr)
    exit(1)
}
SWIFT
```

### Linux

- **Wayland** (`wl-clipboard`):
  ```bash
  wl-paste --type image/png > "${TMPDIR:-/tmp}/clipboard-screenshot.png"
  ```
- **X11** (`xclip`):
  ```bash
  xclip -selection clipboard -t image/png -o > "${TMPDIR:-/tmp}/clipboard-screenshot.png"
  ```

## Failure Modes

| Symptom | Cause | Fix |
| --- | --- | --- |
| `clipboard does not contain image data` / `does not contain image/png` | Clipboard holds text or a file reference rather than image bytes | On macOS, the helper script reads PNG, TIFF, and any `NSImage`-readable pasteboard type via `AppKit`; ask the user to copy the image itself (e.g. `Cmd+Ctrl+Shift+4` on macOS) |
| `no GUI clipboard tool available` (Linux) | Missing `wl-paste`/`xclip`, or running in a headless/SSH session without `DISPLAY`/`WAYLAND_DISPLAY` | Install `wl-clipboard` or `xclip`, or have the user save the screenshot to a file path |
| `read` shows an old screenshot | Reused path after a failed overwrite | Check exit status of the save step before calling `read` |

## Done Means

- The PNG was written with non-zero size.
- You inspected the saved `.png` via the `read` tool and answered based on what is actually visible.
