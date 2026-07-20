# Draft PR to henrywoo/kazam — DO NOT SUBMIT (draft only)

Target: `henrywoo/kazam` `master` (base `aff1ea4`).
Patch set: `patches/0001…0004` (git format-patch, apply with `git am`).

---

**Title:** Fix source installs, missing-binary crashes and Ubuntu 24.04
indicator fallback

**Body:**

Hi Henry — thanks for keeping Kazam alive. While packaging Kazam 2.x for
Ubuntu 22.04/24.04 I ran the app through container matrices on both
releases and fixed the concrete breakages I could reproduce. Four small
commits, no behaviour changes beyond the fixes:

1. **`fix: import time in window_area`** — `cb_keypress_event` calls
   `time.time()` but the module never imports `time`; nudging a selected
   area with the arrow keys crashes with `NameError` on every system.

2. **`fix: tolerate missing xdotool/canberra binaries, prefer Ayatana
   AppIndicator`** —
   - `is_xdotool_installed()` only caught `CalledProcessError` /
     `PermissionError`; when xdotool isn't installed, `subprocess.run`
     raises `FileNotFoundError` and recording setup dies.
   - the screenshot shutter sound calls `canberra-gtk-play` unguarded —
     same crash class.
   - `from gi.repository import AppIndicator3` is unversioned and fails on
     systems that ship only `gir1.2-ayatanaappindicator3-0.1` (increasingly
     the default in the 24.04 era); Kazam then silently falls back to
     `Gtk.StatusIcon`, which GNOME ≥ 40 never shows, so users have *no*
     start/pause/finish menu at all — I suspect this is what reports like
     #51 ("Recording start … not active" on 24.04) are seeing. Order is now
     AyatanaAppIndicator3 → AppIndicator3 → StatusIcon.

3. **`build: make source installs work`** — `pip install .` currently
   fails everywhere: setup.py imports `DistUtilsExtra` and `hiq` at
   metadata-generation time (absent from pip's isolated build env; there is
   no pyproject.toml), and declares a `kazam.data` package that doesn't
   exist in the repo. Also `distutils.core` is gone from Python 3.12's
   stdlib. This commit switches to setuptools with DistUtilsExtra as an
   *optional* cmdclass (still used for i18n/icons when present), adds
   pyproject.toml, ships a pre-generated `data/kazam.desktop`, and prunes
   `install_requires` to what the code imports at runtime — notably
   dropping `hiq-python`, which pulls in the `py-itree` C++ extension and
   forces every user to have cmake + build-essential.
   One judgement call included: the metadata said Apache-2.0, but the
   source files carry GPL-3 headers from the original project which were
   never relicensed, so the license field now says GPL-3.0-or-later —
   happy to split that into a separate commit if you prefer.
   (This commit also removes the committed `__pycache__` directories.)

4. **`refactor: drop deprecated GObject.threads_init, version the Gst
   import`** — removes a PyGObject deprecation warning that fires on
   Ubuntu 24.04 and the `PyGIWarning` from the unversioned Gst import.

Verified on pristine ubuntu:22.04 and ubuntu:24.04 containers (Xvfb +
PulseAudio null sink): GUI renders, hotkey-driven record → pause → resume →
finish produces a valid H264/MP4 with a non-silent audio track (checked
with ffprobe/astats and a frame-difference motion check), `kazam -f`
screenshot works, and `pip install .` succeeds from a clean checkout on
Python 3.10 and 3.12.

Not touched: Wayland (ximagesrc/wnck/keybinder are X11-only — that's a
bigger conversation), broadcast/OCR/webcam code paths.
