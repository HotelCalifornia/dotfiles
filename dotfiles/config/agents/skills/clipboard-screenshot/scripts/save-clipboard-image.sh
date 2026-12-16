#!/usr/bin/env bash
set -euo pipefail

out="${1:-${TMPDIR:-/tmp}/clipboard-screenshot.png}"
mkdir -p "$(dirname "$out")"

case "$(uname -s)" in
  Darwin)
    if osascript - "$out" <<'APPLESCRIPT' 2>/dev/null; then
on run argv
  set outPath to item 1 of argv
  set imgData to the clipboard as «class PNGf»
  set f to open for access POSIX file outPath with write permission
  set eof f to 0
  write imgData to f
  close access f
end run
APPLESCRIPT
      echo "$out"
      exit 0
    fi

    # Fallback: some macOS apps copy TIFF instead of PNG
    tiff_tmp="${out%.png}.tiff"
    if osascript - "$tiff_tmp" <<'APPLESCRIPT' 2>/dev/null; then
on run argv
  set outPath to item 1 of argv
  set imgData to the clipboard as «class TIFF»
  set f to open for access POSIX file outPath with write permission
  set eof f to 0
  write imgData to f
  close access f
end run
APPLESCRIPT
      sips -s format png "$tiff_tmp" --out "$out" >/dev/null
      rm -f "$tiff_tmp"
      echo "$out"
      exit 0
    fi

    echo "error: clipboard does not contain PNG or TIFF image data" >&2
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
