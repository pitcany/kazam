# Kazam Test Results

Date: 2026-07-19. Raw artifacts: `repro/out/` (containers, not committed),
host sandbox in the session scratchpad. Test IDs refer to
`docs/test-plan.md`. Drive pattern for T2: hotkey start → 1 s countdown →
~10 s recording containing a 3 s pause/unpause → hotkey finish; expected
encoded duration ≈ 11–12 s.

## Containers — Xvfb 1920x1080, PulseAudio null sink + 440 Hz sine, bouncing-ball motion window

| Check | 22.04 PyPI (as-shipped) | 24.04 PyPI (as-shipped) | 22.04 fixed tree (pip) | 24.04 fixed tree (pip) | 22.04 .deb | 24.04 .deb |
|---|---|---|---|---|---|---|
| Install | PASS (needs cmake/build-essential preinstalled; fails otherwise — see below) | PASS (same caveat) | PASS (`pip exit 0`, no compilers) | PASS | PASS (`apt exit 0`, dep closure resolved) | PASS |
| T1 GUI render | PASS (screenshot) | PASS | PASS | PASS | PASS | PASS |
| T2 record/pause/finish | PASS — h264 1920x1080, dur 11.27 s, vbit 70.7 kb/s, mp3 97.2 kb/s | PASS — h264, 11.27 s, 69.8 kb/s | PASS — 11.33 s | PASS — 11.27 s | PASS — 11.27 s, 68.8 kb/s | PASS — 11.27 s, 69.6 kb/s |
| T3 motion (YDIF mean/max over ~169 frames) | 0.142 / 0.240 | 0.142 / 0.240 | 0.142 / 0.240 | 0.142 / 0.240 | 0.142 / 0.240 | 0.141 / 0.240 |
| T4 audio non-silence (astats RMS) | −9.05 dB | −9.04 dB | −9.04 dB | −9.05 dB | −9.05 dB | −9.04 dB |
| T5 screenshot `kazam -f` | PASS 1920x1080, luma stddev 0.0657 | PASS 0.0657 | PASS | PASS | PASS | PASS |

Pause verification: wall-clock active recording ≈ 12 s with a 3 s pause;
encoded 11.27–11.33 s (within ±10%); an unpaused run would be ≈ 14–15 s —
pause/unpause demonstrably took effect. Motion: YDIF > 0.01 on 168/169
frames (not frozen, not black).

Failed baselines (expected, documented in original-failure-analysis.md):
- `pip install kazam` **without** cmake → FAIL
  (`RuntimeError: CMake must be installed … _itree`) on both releases.
- `pip install .` from fork git master → FAIL
  (`ModuleNotFoundError: DistUtilsExtra`) on both releases. Fixed tree: PASS.
- Fork issue #51 (record controls dead on 24.04): **not reproducible** with
  a complete install — record/pause/finish work on 24.04 (see table).

## Distro kazam 1.4.5 (baseline)
- Launches and renders on 22.04 and 24.04 under Xvfb (screenshots captured).
- Codec detection falsely reports missing encoders as supported
  (`detect_codecs` bug, log evidence); recording untestable headlessly in
  that rig (no WM at the time); not pursued further — the package is
  superseded, not fixed.

## deb hygiene (T7)
- lintian: **0 errors** on both packages; warnings are inherited upstream
  icon-size mismatches, the intentional `~ubuntuXX` version suffix, and a
  Standards-Version newer than jammy's lintian knows. `lintian.txt` kept
  next to each package. SHA256SUMS present.
- Final packages contain `/usr/bin/kazam`, UI/sounds data, hicolor +
  symbolic icons, localized `/usr/share/applications/kazam.desktop`
  (restored via the setup.cfg-equivalent fix), man page, translations.

## Host — Zorin 17.3, GNOME/X11 `:1`, dual 4K (7680x2160), PulseAudio 15.99

- Launch check (fork wheel, silent mode): PASS — both monitors and the
  7680x2160 combined span detected, `scale: 1`, GStreamer 1.20.3.
- Screenshot `kazam -f` (fixed tree, sandboxed config): PASS —
  **7680x2160** PNG (full dual-4K span), luma stddev 0.139 (real content).
- Recording (T6): the session was **locked** during the test window.
  The lock screen's keyboard grab swallows both Keybinder hotkeys and
  XTEST-injected keys, and GTK ignores XSendEvent-synthesized keys, so the
  GUI record button could not be automated. Instead, Kazam's own
  `Screencast` engine (the exact code path behind the Capture button) was
  driven programmatically on `:1` with a 440 Hz sine playing:
  **PASS** — h264 **3840x2160** (monitor 0), 4.67 s (6 s driven minus
  pipeline preroll), video 272.9 kb/s + mp3 96.4 kb/s, astats RMS
  **−9.07 dB** / peak −6.0 dB (tone captured), frame extraction shows the
  actual lock screen (clock "18:07 Sunday July 19", notification stack) —
  content-correct, not black. YDIF ≈ 0 as expected for a static locked
  screen; motion was validated in the container matrix.
  **Caveat:** a fully GUI-driven host recording (button click) remains
  untested until the session is unlocked; engine-level capture, geometry,
  and audio on the real X server are verified.

## Upgrade over distro package (T-upgrade)
noble container: `apt install kazam` → 1.4.5-6, then
`apt install ./kazam_2.0.0~git20260719-1~ubuntu24.04.1_all.deb` →
`2.0.0~git20260719-1~ubuntu24.04.1`; `/usr/share/applications/kazam.desktop`
(localized, 21 KB) installed; `kazam --version` → `kazam 2.0.0 'Jammy'`.
**PASS.**

## Final artifacts
```
packaging/out/22.04: kazam_2.0.0~git20260719-1~ubuntu22.04.1_all.deb
  sha256 13716760dd008d06b4bc976da4c1443d9a6049bb3daf05261770ddf0a6095eb2
packaging/out/24.04: kazam_2.0.0~git20260719-1~ubuntu24.04.1_all.deb
  sha256 6ebe984cdd5c9ee44337796c8c6dbd4f5145a6c1d8f7c6979568ee7239712447
```
(+ .dsc, orig/debian tarballs, buildinfo/changes, lintian.txt, SHA256SUMS in
each directory.) The record-test table above was re-run against these final
packages (identical metrics; the only delta vs the earlier build was the
added desktop file).

## Not tested (honest list)
- Wayland behaviour (out of scope; known black-video limitation).
- Broadcast (RTMP), OCR, webcam modes beyond code inspection/launch.
- Area/window record modes end-to-end (fullscreen mode tested; window/area
  share the same pipeline with different coordinates; area-selection UI
  crash fix covered by code inspection + import test only).
