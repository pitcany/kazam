# Security Notes

## Privacy: this program records your screen and audio

- Kazam captures **everything visible on the selected screen/window/area**,
  including notifications, password managers momentarily on screen, and any
  other sensitive content, plus (if enabled) all speaker output and the
  microphone. Review recordings before sharing; prefer area/window capture
  over fullscreen when tutoring/streaming.
- Recordings are first written as temp files (`kazam_*.movie`) in your
  Videos directory and only renamed on save; a crashed session can leave
  such temp files behind. They are created with `tempfile.mkstemp` (0600).
- The countdown/indicator makes recording visible, but there is no
  system-level recording indicator on X11 — anyone using your session can
  start a capture.

## Broadcast mode (RTMP)

- Twitch/YouTube **stream keys are stored in plain text** in
  `~/.config/kazam/kazam.conf`. Treat that file as a secret; anyone with the
  key can stream to your channel. Rotate keys after testing on shared
  machines. (Inherited from the fork; hardening it — e.g. libsecret — is a
  reasonable future contribution.)
- The RTMP URL is plain `rtmp://` (unencrypted) as required by the services'
  ingest endpoints.

## Supply chain

- This branch removed the `hiq-python`/`py-itree`/`cmake` pip dependencies
  (unused at runtime, compiled C++ from PyPI at install time).
- The optional OCR feature imports `pytesseract`/`rapidocr-onnxruntime`
  only if you install them yourself.
- Install from the checksummed .debs (`SHA256SUMS`) rather than PyPI where
  possible.

## X11 model

Kazam relies on the X11 security model: any X client can read the screen and
inject input. That is what makes it work — and what a Wayland compositor
deliberately forbids. Do not expect Wayland-style capture isolation.

## Reporting

Report issues at https://github.com/henrywoo/kazam/issues (upstream fork) —
do not include recordings containing sensitive content in bug reports.
