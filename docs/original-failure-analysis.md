# Kazam — Original Failure Analysis

Date: 2026-07-19.
Subjects:
1. Ubuntu-archive **kazam 1.4.5** (jammy `1.4.5-5`, noble `1.4.5-6`) — the dead
   2014 upstream snapshot Ubuntu still ships.
2. The **henrywoo/kazam fork 2.0.0** ("Kazam2", PyPI `kazam`, git master
   `aff1ea4`, last activity Feb 2025) — the adoption target.

Test rigs: pristine `ubuntu:22.04` and `ubuntu:24.04` Docker containers,
Xvfb 1920x1080, session D-Bus, PulseAudio with a null sink (+ 440 Hz sine
module for audio tests), openbox, xdotool. Sources mounted read-only and
copied inside. Scripts: `repro/distro.sh`, `repro/fork.sh`,
`repro/record-test.sh`; raw logs under `repro/out/` (not committed).

Host check: Zorin 17.3 (jammy), GNOME/X11, dual 4K (`Monitor 0
0,0 3840x2160; Monitor 1 3840,0 3840x2160; combined 7680x2160, scale 1`),
PulseAudio 15.99.

## 1. Distro kazam 1.4.5 (jammy + noble)

Command: `apt-get install kazam; kazam --debug` under Xvfb.

**Result: launches and renders on both 22.04 and 24.04** (screenshots
`repro/out/{jammy,noble}-distro/screen-initial.png`). A decade of Debian
patches (`perf_counter.patch`, `setlocale.patch`,
`configparser_api_changes.patch`, `fix-PyGIWarnings.patch`) keeps it
starting. The package is not broken-at-launch; it is broken as a product:

| # | Class | Finding | Evidence |
|---|-------|---------|----------|
| D1 | GStreamer/packaging | Codec detection is a no-op: `detect_codecs()` logs `Error loading ['x264enc'...] GStreamer plugin - support disabled` and then **still registers the codec as supported**, selecting H264 as default with no encoder present (kazam 1.4.5 Depends does not guarantee `x264enc` availability paths in minimal installs). First record attempt then fails at pipeline link time. | `repro/out/*-distro/kazam-debug.log` lines "Error loading …" followed by "Setting H264 as default codec." |
| D2 | Runtime | `locale.setlocale` raises `locale.Error: unsupported locale setting` in non-localized environments (logged EXCEPTION, non-fatal). | jammy-distro log traceback at `app.py:828` |
| D3 | GUI | `kazam.ui` triggers `GtkIconSize is invalid or out of range` warnings and "Can't set a parent on widget which has a parent" (menu attach done twice). Cosmetic. | both distro logs |
| D4 | Display server | On default GNOME **Wayland** sessions (22.04/24.04 default) recording produces black video — capture is `ximagesrc`-only (LP #1980699). Not reproducible in these X11 rigs; documented limitation. | Launchpad #1980699 |
| D5 | Staleness | Upstream dead since 2014: no fixes for any of the above will ever land; window tracking (libwnck), hotkeys (keybinder) untouched. | Launchpad project history |

Classification: **packaging/GStreamer** (D1), **runtime** (D2), **GUI** (D3),
**architecture/display-server** (D4).

## 2. henrywoo fork 2.0.0 as shipped

### 2.1 Install path A — `pip install kazam` (README's instruction)

* **22.04 (Python 3.10): works**, but only because the README also tells you
  to apt-install `cmake`, `build-essential`, `libdbus-1-dev`, `libcairo2-dev`,
  `libgirepository1.0-dev` first. Reason: `install_requires` pulls
  **hiq-python → py-itree**, a C++ extension with no manylinux wheel that
  hard-requires cmake (`RuntimeError: CMake must be installed to build the
  following extensions: _itree`, reproduced when cmake absent —
  `repro/out/noble-record-pypi/pip.log` of run 1). `hiq` is **never imported
  at runtime** — it is a profiling library imported only in `setup.py`.
  Classification: **dependency/packaging defect**.
* **24.04 (Python 3.12): same behaviour** — wheel installs with the full
  build-dep stack present, fails without it.
* App launch under Xvfb: **successful on both releases**; PulseAudio sources
  enumerated, UI renders, GStreamer 1.20.3 (jammy) / 1.24.2 (noble) detected.

### 2.2 Install path B — `pip install .` from the git tree ("From Source Code" README section)

**Broken on both releases**, two independent causes:

1. `setup.py` imports `DistUtilsExtra` (and `hiq`) at metadata-generation
   time. There is no `pyproject.toml`, so pip's isolated build environment
   contains neither → `ModuleNotFoundError: No module named 'DistUtilsExtra'`
   (`repro/out/{jammy,noble}-fork/pip-git.log`).
2. Even past that, `setup.py` declares a `kazam.data` package that **does not
   exist in the git tree** (the PyPI 2.0.0 wheel visibly was built from an
   unclean local checkout; the repo also has `__pycache__/*.cpython-37.pyc`
   committed).

Classification: **packaging defect** (fixed in this work; verified
`pip exit: 0` on 24.04 afterwards, `repro/out/noble-pipcheck/`).

### 2.3 Fork issue #51 ("Recording start, pause, finish not active" on 24.04)

Issue text (rakibulinux, 2024-05-28, installed from git): "Kazam Recording
start, push, and finished is not active when I run it on Ubuntu 24.04 LTS" +
UI screenshot; closed without a recorded fix.

Reproduction findings on 24.04:

* Idle launch is clean; the record path is exercised in
  `repro/record-test.sh` via the global hotkeys / a seeded config
  (results in `docs/test-results.md`).
* What *is* reproducibly broken for a git-install on 24.04 is install path B
  above — a user who "installed kazam from git repo" (issue author's words)
  on 24.04 ends up with a mix of a broken source install over an older PyPI
  wheel, missing data files (ghost `kazam.data` package) and, when
  `xdotool`/`canberra-gtk-play` are missing, callbacks that die mid-flight:
  - `is_xdotool_installed()` raised **FileNotFoundError** (uncaught — only
    `CalledProcessError`/`PermissionError` were handled) as soon as window
    off-screen handling ran with xdotool absent → record setup aborts.
  - screenshot `grab()` called `canberra-gtk-play` unguarded →
    **FileNotFoundError** → capture dies after the flash.
  - `window_area.py` uses `time.time()` **without importing `time`** →
    arrow-key adjustment of a selection area dies with NameError.
* Additionally on 24.04-flavours without the legacy
  `gir1.2-appindicator3-0.1` typelib, the unversioned
  `from gi.repository import AppIndicator3` import fails and Kazam silently
  falls back to `Gtk.StatusIcon`, which GNOME 46 does not display → the
  start/pause/finish **indicator menu simply does not exist anywhere**
  visible — matching the issue title's "not active" from the tray
  perspective.

### 2.4 Other fork defects found by inspection/runtime

| # | Class | Finding |
|---|-------|---------|
| F1 | Python 3.12 | `setup.py` used `distutils.core` (removed from the stdlib in 3.12; only worked because setuptools injects a shim). |
| F2 | Deprecation | `GObject.threads_init()` at import time — deprecated no-op, warns on PyGObject 3.48 (noble). |
| F3 | Deprecation | `Gst` imported without `gi.require_version` in `detect_codecs()` → PyGIWarning every start. |
| F4 | Licensing | Code files carry GPL-3.0-or-later headers (inherited from David Klasinc's kazam); setup.py/README claim Apache-2.0/LGPL. GPL-3 cannot be relicensed that way; packaging metadata corrected to GPL-3.0-or-later. |
| F5 | Hygiene | `__pycache__` directories committed to git. |
| F6 | Runtime (host) | On the real dual-4K X11 host, monitors and the 7680x2160 combined span are detected correctly (`scale: 1`); geometry math verified in code (`startx/endx` device-pixel arithmetic in `setup_video_source`, per-monitor `scale` multiplication). |

## 3. What was NOT broken (verified)

* Fork launch, UI render, PulseAudio source enumeration on 22.04 **and**
  24.04 (Xvfb + host X11 launch check).
* `time.perf_counter` migration (Python 3.8+) — already fixed in the fork.
* `setlocale` — fork already carries the Debian fix.
* GTK 3.24 API usage — identical GTK on jammy/noble, no hard breakage.

## 4. Wayland (documented limitation, out of scope)

The entire capture stack is X11-only: GStreamer `ximagesrc`, libwnck window
lists, Keybinder global hotkeys, xdotool window moves. On Wayland sessions
Kazam records black video (LP #1980699, fork issue #14). Fixing this means an
xdg-desktop-portal/PipeWire capture engine — an explicit non-goal here; the
target host runs GNOME on X11.
