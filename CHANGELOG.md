# Changelog

## 2.0.0~git20260719 (modernize/ubuntu-current) — 2026-07-19

Based on henrywoo/kazam master `aff1ea4` (2025-02-12).

### Fixed
- `pip install .` from a git checkout (previously always failed:
  build-time DistUtilsExtra/hiq imports, ghost `kazam.data` package,
  no build-system declaration). Plain setuptools now suffices;
  DistUtilsExtra remains optional for i18n/icon builds.
- NameError in area selection: `window_area.py` used `time.time()`
  without importing `time` (arrow-key nudging crashed).
- FileNotFoundError crashes when `xdotool` (window capture setup) or
  `canberra-gtk-play` (screenshot shutter sound) are not installed.
- Tray indicator on systems shipping only Ayatana:
  `AyatanaAppIndicator3` is now preferred, with fallback to legacy
  `AppIndicator3`, then `Gtk.StatusIcon`.
- Icon search path is derived from the install prefix at runtime
  (works for deb, pip and venv layouts alike).

### Changed
- Runtime dependency set reduced to what the code imports:
  python-xlib, dbus-python, PyGObject, pyxdg, pycairo, distro.
  Removed: hiq-python (never imported at runtime; pulled in the
  py-itree C++ extension which required cmake + build-essential at
  install time), cmake, distutils-extra-python.
- License metadata corrected to GPL-3.0-or-later / LGPL-3.0-or-later
  (matching the source headers; previous metadata claimed Apache-2.0).
- Removed deprecated `GObject.threads_init()`; `Gst` import is now
  versioned (silences PyGObject warnings on Ubuntu 24.04).
- Committed `__pycache__` directories removed; `.gitignore` added.

### Added
- Debian packaging (`packaging/debian`, `packaging/build-deb.sh`) for
  Ubuntu 22.04 and 24.04; version scheme supersedes the archive's
  unmaintained 1.4.5 packages.
- Reproduction/verification harnesses under `repro/` (Xvfb GUI drive,
  ffprobe/astats/frame-difference validation, host X11 test).
- Documentation: README, INSTALL, BUILDING, SECURITY, docs/*.

### Known limitations (unchanged)
- X11 only: Wayland sessions record black video (ximagesrc); window
  picking (libwnck), hotkeys (Keybinder) and xdotool are X11-only.
- Global hotkeys are hardcoded (Super+Ctrl+R/F/P/W/Q).
- Broadcast stream keys stored in plain text config.

## 2.0.0 (henrywoo fork) — 2024
- Webcam recording, Twitch/YouTube RTMP broadcast, OCR capture,
  Python 3 / GTK3 maintenance of the original code base.

## 1.4.5 (original, David Klasinc) — 2014
- Last release of the original Launchpad project.
