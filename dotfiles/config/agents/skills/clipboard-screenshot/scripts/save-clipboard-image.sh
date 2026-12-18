#!/usr/bin/env bash
set -euo pipefail

out="${1:-${TMPDIR:-/tmp}/clipboard-screenshot.png}"
mkdir -p "$(dirname "$out")"

case "$(uname -s)" in
  Darwin)
    if command -v pngpaste >/dev/null 2>&1; then
      if pngpaste "$out" 2>/dev/null; then
        echo "$out"
        exit 0
      fi
      echo "error: clipboard does not contain image data" >&2
      exit 1
    fi

    if command -v swift >/dev/null 2>&1; then
      exec swift - "$out" <<'SWIFT'
import AppKit
import Foundation

guard CommandLine.arguments.count > 1 else {
    fputs("error: missing output path\n", stderr)
    exit(2)
}

let outURL = URL(fileURLWithPath: CommandLine.arguments[1])
let pb = NSPasteboard.general

func writePNG(_ data: Data) -> Never {
    do {
        try data.write(to: outURL, options: .atomic)
        print(outURL.path)
        exit(0)
    } catch {
        fputs("error: failed to write \(outURL.path): \(error.localizedDescription)\n", stderr)
        exit(1)
    }
}

if let png = pb.data(forType: .png) {
    writePNG(png)
}

if let tiff = pb.data(forType: .tiff),
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    writePNG(png)
}

if let img = NSImage(pasteboard: pb),
   let tiff = img.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    writePNG(png)
}

fputs("error: clipboard does not contain image data\n", stderr)
exit(1)
SWIFT
    fi

    echo "error: neither pngpaste nor swift is available on macOS (avoid osascript, which can hang in background service shells)" >&2
    exit 1
    ;;

  Linux)
    if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-paste >/dev/null 2>&1; then
      if wl-paste --list-types 2>/dev/null | grep -q '^image/png$'; then
        wl-paste --type image/png > "$out"
        echo "$out"
        exit 0
      fi
      echo "error: clipboard does not contain image/png (Wayland)" >&2
      exit 1
    elif [ -n "${DISPLAY:-}" ] && command -v xclip >/dev/null 2>&1; then
      if xclip -selection clipboard -t TARGETS -o 2>/dev/null | grep -q '^image/png$'; then
        xclip -selection clipboard -t image/png -o > "$out"
        echo "$out"
        exit 0
      fi
      echo "error: clipboard does not contain image/png (X11)" >&2
      exit 1
    else
      echo "error: no GUI clipboard tool available (need wl-paste on Wayland or xclip on X11)" >&2
      exit 1
    fi
    ;;

  *)
    echo "error: unsupported OS: $(uname -s)" >&2
    exit 1
    ;;
esac
