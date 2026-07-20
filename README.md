# Kazam — Screen Recorder and Screenshot Tool (modernized for Ubuntu 22.04/24.04)

Kazam is the classic lightweight GTK screencasting and screenshot tool for
X11 desktops: pick fullscreen / all-screens / window / area, optionally mix
speaker and microphone audio (PulseAudio), press Capture, get an MP4 (H264),
WebM (VP8) or lossless file.

This tree is the **`modernize/ubuntu-current` branch**: the actively
developed **henrywoo/kazam fork ("Kazam 2.x")** plus targeted fixes and real
apt packaging for Ubuntu 22.04 (jammy) and 24.04 (noble).

## Lineage

| Stage | Where | Status |
|---|---|---|
| Original Kazam (David Klasinc) | https://launchpad.net/kazam (bzr) | **dead since 2014** (last release 1.4.5). Ubuntu still ships that snapshot as `1.4.5-5` (22.04) / `1.4.5-6` (24.04). Launchpad hosts bzr only, so no git remote for it can be carried here; provenance is preserved through the code copyright headers, NEWS and `docs/upstream-status.md`. |
| henrywoo fork (Kazam 2.x) | https://github.com/henrywoo/kazam | active through Feb 2025 (PyPI `kazam` 2.0.0, adds webcam/broadcast/OCR). **Adopted as upstream** — this repository is a clone of it. |
| This branch | `modernize/ubuntu-current` | fork + fixes below + `packaging/` + docs. |

## What this branch fixes (vs fork master)

- `pip install .` from source was impossible (`setup.py` imported
  DistUtilsExtra/hiq at build time, declared a nonexistent `kazam.data`
  package, no `pyproject.toml`). Now: setuptools build, optional
  DistUtilsExtra, minimal runtime dependencies (removes `hiq-python` and
  `cmake`, which forced a C++ build on every user install).
- Crash fixes: missing `import time` in area selection (NameError on
  arrow keys), uncaught `FileNotFoundError` when `xdotool` or
  `canberra-gtk-play` are not installed.
- Tray/indicator works on Ayatana-only systems (Ubuntu 24.04 era):
  `AyatanaAppIndicator3` → `AppIndicator3` → `Gtk.StatusIcon` fallback chain.
- Deprecation cleanups (PyGObject 3.48 / Python 3.12): no
  `GObject.threads_init()`, versioned `Gst` imports, no `distutils`.
- License metadata corrected to GPL-3.0-or-later (matching the source
  headers; earlier metadata wrongly claimed Apache-2.0/LGPL).
- Proper Debian packaging for jammy and noble under `packaging/`
  (supersedes the distro 1.4.5 package).

See `CHANGELOG.md`, `docs/original-failure-analysis.md`,
`docs/modernization-plan.md`, `docs/test-results.md`.

## Install

See **INSTALL.md** for the apt (.deb) route, the no-root pip/venv fallback,
and uninstall instructions. Building from source: **BUILDING.md**.

## Requirements & limitations

- **X11 session required.** Capture uses GStreamer `ximagesrc`; on Wayland
  Kazam records black video. Window selection (libwnck) and the global
  hotkeys (Keybinder: `Super+Ctrl+R` record, `…+F` finish, `…+P` pause,
  `…+W` show/hide, `…+Q` quit) are also X11-only. No portal/PipeWire
  backend is planned in this branch.
- The tray menu needs an AppIndicator-capable shell (GNOME: the
  AppIndicator extension; Zorin ships one).
- Audio capture is PulseAudio (works with PipeWire's PulseAudio server).
- Broadcast mode stores RTMP stream keys in
  `~/.config/kazam/kazam.conf` in plain text — see SECURITY.md.

## Usage

```
kazam            # GUI
kazam --debug    # verbose logging (attach this to bug reports)
kazam -f         # instant fullscreen screenshot
kazam -a / -s -w # area / window screenshots
kazam --silent   # start hidden, control via hotkeys
```

The upstream fork's README (broadcast setup for Twitch/YouTube, OCR
dependencies, recording tips) is preserved at `docs/README.upstream.md`.

## License

GPL-3.0-or-later (COPYING); `kazam/pulseaudio/` is LGPL-3.0-or-later
(COPYING.LGPL).
