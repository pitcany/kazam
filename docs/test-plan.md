# Kazam Test Plan (Ubuntu 22.04 / 24.04 / host)

Principle: a recording only counts if the produced file proves it — correct
codec, expected duration (±10% of the driven wall-clock), nonzero bitrate,
inter-frame motion, non-silent audio. Black/empty/frozen output = FAIL.

## Environments
- `ubuntu:22.04` and `ubuntu:24.04` containers: Xvfb 1920x1080x24, session
  D-Bus, openbox, PulseAudio with `module-null-sink` + `module-sine`
  (440 Hz) so a "speakers" (monitor) source exists and carries a tone,
  `gst-launch videotestsrc pattern=ball ! ximagesink` as on-screen motion.
  Sources mounted `:ro`, copied inside; outputs `chown 1000:1000`.
- Host: Zorin 17.3 GNOME/X11 `:1`, dual 4K (7680x2160 span), PulseAudio
  15.99. Sandboxed via private `XDG_CONFIG_HOME`/user-dirs; session may be
  locked, so host video content can legitimately be static — host video is
  verified structurally (codec/duration/bitrate/audio), not for motion.

## Install variants under test
1. `pypi` — fork 2.0.0 wheel exactly per upstream README (baseline).
2. `local` — this patched tree via `pip install .` (the previously broken
   path).
3. `deb` — the built `kazam_2.0.0~git*.deb` installed with apt (upgrade over
   distro 1.4.5 is implied by version ordering; the container install also
   proves dependency closure).
4. host venv — patched tree, real X server.

## Test cases
| ID | What | Pass criteria |
|----|------|---------------|
| T1 | GUI render under Xvfb | full-window screenshot shows toolbar, modes, Capture button |
| T2 | Record fullscreen H264 + speakers audio, with pause/unpause, via hotkeys (Super+Ctrl+R/P/F) | MP4 exists; h264 video stream 1920x1080; mp3/audio stream present; duration ≈ driven active time ±10% (pause must shorten it); video bitrate > 0 |
| T3 | Motion check | mean `signalstats.YDIF` over all frames > 0.05 and > 20% of frames with YDIF > 0 (not frozen, not black) |
| T4 | Audio non-silence | astats overall RMS level > -60 dB (sine tone captured) |
| T5 | Screenshot (`kazam -f`, autosave) | PNG exists, correct dimensions, luma stddev > 0.01 (non-uniform) |
| T6 | Host record (few seconds) | same structural checks as T2/T4; motion not required (locked screen) |
| T7 | deb hygiene | lintian: no errors (warnings recorded); SHA256SUMS present |
| T8 | Source install | `pip install .` exit 0 on 22.04 & 24.04 |

## Known-limitation checks (documented, not fixed)
- Wayland session → black recording (not tested here; X11-only stack).
- Global hotkeys are X11 Keybinder grabs; nothing on Wayland.
- Broadcast (RTMP), OCR, webcam modes: launch-path only, no functional test
  (no camera/RTMP endpoint in rig).
