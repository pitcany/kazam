# Kazam Modernization Plan — Ubuntu 22.04 / 24.04

Date: 2026-07-19. Base: henrywoo/kazam master `aff1ea4` (adopted fork; the
original Launchpad upstream is dead since 2014 and bzr-only, so no git remote
can be added — provenance is documented in README/upstream-status instead).
Branch: `modernize/ubuntu-current`. Evidence for every "why" is in
`docs/original-failure-analysis.md`.

Strategy in one line: **adopt the living fork, fix the small set of real
defects that make it unreliable/uninstallable on 22.04/24.04, and give it the
apt packaging Ubuntu never got past 1.4.5** — no rewrites, no Wayland portal
engine.

## Changes

### C1. Source installability (`setup.py`/`pyproject.toml`/`requirements.txt`)
- **Why**: `pip install .` fails on both targets (`ModuleNotFoundError:
  DistUtilsExtra` in pip's isolated env; ghost `kazam.data` package). PyPI
  wheel drags `hiq-python`→`py-itree` (C++/cmake) for a library never
  imported at runtime. `distutils.core` is removed in Python 3.12.
- **Smallest fix**: setuptools import, optional DistUtilsExtra cmdclass,
  `pyproject.toml` with setuptools backend, prune `install_requires` to real
  runtime deps, drop ghost package, ship pre-generated `kazam.desktop` for
  non-DistUtilsExtra installs.
- **Security**: removes an unnecessary compiled third-party dependency
  (py-itree) from every user install — net reduction of supply-chain surface.
- **User-visible**: `pip install .` and `pip install kazam` no longer require
  cmake/build-essential; deb build gets a working `setup.py`.
- **Test**: `pip install --no-deps .` in a clean noble container (passed);
  full record test from local tree on both targets.
- **Regression risk**: low; deb builds keep DistUtilsExtra behaviour when the
  module is present.
- **Upstreamable**: yes (single commit `cc692c5`).

### C2. Crash fixes on missing tools / typos
- **Why**: three uncaught-exception paths found by reproduction+inspection:
  `is_xdotool_installed()` (FileNotFoundError), shutter sound
  `canberra-gtk-play` (FileNotFoundError), `window_area.py` `time.time()`
  without import (NameError). Each kills a user-visible action mid-flight —
  the class of failure behind "controls do nothing" reports such as fork
  issue #51.
- **Smallest fix**: catch `OSError`, guard subprocess call, add `import time`.
- **Security**: none.
- **User-visible**: area-selection arrow keys work; screenshots work without
  canberra; window capture works without xdotool (with a warning popup).
- **Test**: unit-level import + record/screenshot flows in containers.
- **Regression risk**: negligible.
- **Upstreamable**: yes (commits `e105aa6`, `6e5a7ec`).

### C3. Indicator on modern Ubuntu (Ayatana AppIndicator)
- **Why**: unversioned `from gi.repository import AppIndicator3`; several
  24.04-era flavours ship only `gir1.2-ayatanaappindicator3-0.1`. When the
  import fails Kazam falls back to `Gtk.StatusIcon`, which GNOME ≥40 never
  displays → the start/pause/finish menu is unreachable ("not active").
- **Smallest fix**: try `AyatanaAppIndicator3` → `AppIndicator3` →
  StatusIcon; `gi.require_version` on each. Marked as compatibility shim.
- **User-visible**: tray menu appears on Ayatana-only systems (with a GNOME
  appindicator extension, as before).
- **Test**: container has both typelibs — import path exercised; noble deb
  lists the Ayatana typelib as first alternative.
- **Regression risk**: low (API-compatible fork).
- **Upstreamable**: yes (part of `6e5a7ec`).

### C4. Deprecation hygiene
- **Why**: `GObject.threads_init()` warns on PyGObject 3.48 (noble);
  unversioned Gst import warns on every start.
- **Fix**: remove no-op call; `gi.require_version('Gst','1.0')` in
  `detect_codecs`. Commit `5e8a46f`.
- **Risk**: negligible (no-op removal).

### C5. apt packaging for jammy + noble (new)
- **Why**: Ubuntu ships the 2014 corpse (1.4.5-5/-6); the fork is pip-only.
  The task is a proper .deb that upgrades over the distro package.
- **Fix**: `debian/` derived from Ubuntu's kazam 1.4.5-5 packaging
  (dh-python/pybuild, DistUtilsExtra build), version
  `2.0.0~git20260719-1~<series>1` (sorts above 1.4.5-6, below a future real
  2.0.0-1), Depends aligned with the old package plus `python3-distro`,
  `python3-xlib`, `xdotool`; `gir1.2-ayatanaappindicator3-0.1 |
  gir1.2-appindicator3-0.1` per series. lintian-checked, SHA256SUMS.
- **Security**: users get signed-checksum artifacts instead of `pip install`
  as root; no PyPI at runtime.
- **User-visible**: `apt install ./kazam_*.deb` replaces distro 1.4.5.
- **Test**: install + full Xvfb record test inside each target container.
- **Risk**: medium (packaging always is); mitigated by container installs.
- **Upstreamable**: debian/ dir offered upstream; realistically lives
  downstream or in a PPA.

### C6. License metadata correction
- **Why**: sources carry GPL-3.0-or-later headers (Klasinc-era); fork
  metadata claims Apache-2.0/LGPL, which is not a permissible relicensing.
- **Fix**: `GPL-3.0-or-later` in setup.py + debian/copyright. Headers
  untouched.
- **Upstreamable**: yes, with a polite explanation in the PR draft.

## Explicit non-goals (documented limitations)
- **Wayland**: capture stack is X11-only (`ximagesrc`, wnck, keybinder,
  xdotool). A portal/PipeWire backend is a capture-engine rewrite — out of
  scope. Kazam must be run in an X11 session (this host's default).
- **Global keyboard shortcuts**: Keybinder works on X11 only, and the
  bindings are hardcoded (Super+Ctrl+R/F/P/W/Q). On GNOME Wayland these do
  nothing; no hack around GNOME's shortcut portal is attempted.
- **Broadcast/OCR/webcam features**: untouched (OCR deps optional), not
  regression-tested beyond launch — flagged in test docs.
- **Fork's snap/PyPI publishing**: untouched (no publishing from here).

## Test matrix (details in docs/test-plan.md)
| Target | Install | GUI render | Record+pause (H264+audio) | Screenshot | ffprobe/astats/YDIF |
|---|---|---|---|---|---|
| 22.04 container | PyPI wheel (as-shipped) | ✓ | ✓ | ✓ | ✓ |
| 24.04 container | PyPI wheel (as-shipped) | ✓ | ✓ | ✓ | ✓ |
| 22.04 container | fixed tree (pip) | ✓ | ✓ | ✓ | ✓ |
| 24.04 container | fixed tree (pip) | ✓ | ✓ | ✓ | ✓ |
| 22.04+24.04 container | .deb | ✓ | ✓ | ✓ | ✓ |
| Host X11 (:1, dual-4K) | venv from fixed tree | launch ✓ | engine-level ✓ (locked-screen caveat, see test-results) | ✓ 7680x2160 | ✓ |

Outcome: all green; see docs/test-results.md for numbers.
