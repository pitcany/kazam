#!/bin/bash
# Full record/screenshot exercise of kazam under Xvfb.
# Drives recording via Kazam's global hotkeys (Keybinder grabs work on Xvfb).
# Verifies the output with ffprobe/ffmpeg (codec, duration, motion, audio).
#
#   docker run --rm -e INSTALL_MODE=pypi -v <repo>:/src:ro -v <outdir>:/out \
#       ubuntu:24.04 bash /src/repro/record-test.sh
#
# INSTALL_MODE:
#   pypi  - install the fork exactly as its README says (pip install kazam)
#   local - pip install the (possibly patched) tree copied from /src
#   deb   - apt install the built package from /debs (mount packaging/out/XX.04)
set -ux
export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8
INSTALL_MODE="${INSTALL_MODE:-pypi}"

apt-get update -qq
apt-get install -y -qq build-essential libpython3-dev \
    libdbus-1-dev libcairo2-dev libgirepository1.0-dev \
    gir1.2-gudev-1.0 gir1.2-keybinder-3.0 python3-gi python3-gi-cairo \
    python3-gst-1.0 xdotool cmake \
    gir1.2-gtk-3.0 gir1.2-wnck-3.0 gstreamer1.0-pulseaudio \
    gstreamer1.0-plugins-good gstreamer1.0-plugins-ugly gstreamer1.0-plugins-bad \
    gstreamer1.0-libav gstreamer1.0-tools python3-venv python3-pip \
    python3-distutils-extra intltool \
    xvfb dbus-x11 x11-apps imagemagick xterm openbox \
    pulseaudio pulseaudio-utils ffmpeg procps > /out/apt-install.log 2>&1
apt-get install -y -qq gir1.2-appindicator3-0.1 >> /out/apt-install.log 2>&1 || true
apt-get install -y -qq gir1.2-ayatanaappindicator3-0.1 >> /out/apt-install.log 2>&1 || true

python3 --version > /out/versions.txt

if [ "$INSTALL_MODE" = "deb" ]; then
    apt-get install -y /debs/kazam_*.deb > /out/pip.log 2>&1
    echo "apt exit: $?" >> /out/pip.log
    KAZAM_BIN=/usr/bin/kazam
else
    python3 -m venv --system-site-packages /venv
    if [ "$INSTALL_MODE" = "pypi" ]; then
        /venv/bin/pip install kazam > /out/pip.log 2>&1
    else
        cp -r /src /build
        rm -rf /build/repro /build/docs /build/packaging
        /venv/bin/pip install /build > /out/pip.log 2>&1
    fi
    echo "pip exit: $?" >> /out/pip.log
    KAZAM_BIN=/venv/bin/kazam
fi
[ -x "$KAZAM_BIN" ] || { echo "FATAL: no $KAZAM_BIN" >> /out/pip.log; chown -R 1000:1000 /out; exit 1; }

# --- X server, session bus, pulse with null sink + 440 Hz test tone ---
export XDG_RUNTIME_DIR=/tmp/xdg && mkdir -p $XDG_RUNTIME_DIR && chmod 700 $XDG_RUNTIME_DIR
Xvfb :99 -screen 0 1920x1080x24 &
export DISPLAY=:99
sleep 2
eval "$(dbus-launch --sh-syntax)"
openbox &
pulseaudio --start --exit-idle-time=-1 --disallow-exit \
    --load="module-null-sink sink_name=nullsink" > /out/pulse.log 2>&1
pactl load-module module-sine sink=nullsink frequency=440 >> /out/pulse.log 2>&1
pactl list short sources > /out/pactl-sources.log 2>&1

# --- Synthetic motion on screen: bouncing-ball test video ---
gst-launch-1.0 videotestsrc pattern=ball ! video/x-raw,width=640,height=480 ! \
    videoconvert ! ximagesink > /out/motion.log 2>&1 &
MOTION_PID=$!

# --- Pre-seed kazam config: H264, speakers on, autosave, 1s countdown ---
mkdir -p /root/.config/kazam /root/Videos /root/Pictures
cat > /root/.config/kazam/kazam.conf <<'EOF'
[main]
audio_source = 0
audio2_source = 0
codec = 2
counter = 1
framerate = 15
capture_cursor = True
capture_speakers = True
capture_microphone = False
countdown_splash = True
autosave_video = True
autosave_video_dir = /root/Videos
autosave_video_file = Kazam_screencast
autosave_picture = True
autosave_picture_dir = /root/Pictures
autosave_picture_file = Kazam_screenshot
shutter_sound = False
first_run = False
webcam_source = 0
shutter_type = 0
last_x = 1200
last_y = 60
webcam_show_preview = False
webcam_preview_pos = 1
webcam_preview_x_offset = 0
webcam_preview_y_offset = 0
webcam_resolution = 0
capture_keys = False
capture_keys_b = False
capture_cursor_pic = False
capture_borders_pic = False
yt_stream =
yt_server =
tw_stream =
tw_server = rtmp://live.twitch.tv/app/
broadcast_dst = 1
EOF

# --- Launch kazam and record via hotkeys ---
"$KAZAM_BIN" --debug > /out/kazam.log 2>&1 &
KPID=$!
sleep 10
import -window root /out/screen-1-idle.png
xdotool key --clearmodifiers super+ctrl+r   # start recording (1s countdown)
sleep 4
import -window root /out/screen-2-recording.png
sleep 6
xdotool key --clearmodifiers super+ctrl+p   # pause
sleep 3
xdotool key --clearmodifiers super+ctrl+p   # unpause
sleep 3
xdotool key --clearmodifiers super+ctrl+f   # finish
sleep 8
import -window root /out/screen-3-after.png
kill $KPID 2>/dev/null; wait $KPID || true

# --- Screenshot function test (instant fullscreen, autosaves) ---
timeout 30 "$KAZAM_BIN" --debug -f > /out/kazam-screenshot.log 2>&1 || true

kill $MOTION_PID 2>/dev/null || true

# --- Verify outputs ---
ls -la /root/Videos /root/Pictures > /out/artifacts.txt 2>&1
VID=$(ls -t /root/Videos/Kazam_screencast* 2>/dev/null | head -1)
if [ -n "$VID" ]; then
    cp "$VID" /out/
    ffprobe -v error -show_format -show_streams "$VID" > /out/ffprobe.txt 2>&1
    # Motion check: average inter-frame luma difference (YDIF > ~1 means motion)
    ffmpeg -v info -i "$VID" -vf signalstats,metadata=print:key=lavfi.signalstats.YDIF \
        -f null - 2>&1 | grep -o "YDIF=[0-9.]*" | head -300 > /out/ydif.txt
    # Audio non-silence check
    ffmpeg -v info -i "$VID" -map a -af astats -f null - > /out/astats.txt 2>&1
else
    echo "NO VIDEO PRODUCED" > /out/ffprobe.txt
fi
PIC=$(ls -t /root/Pictures/Kazam_screenshot* 2>/dev/null | head -1)
if [ -n "$PIC" ]; then
    cp "$PIC" /out/
    python3 - "$PIC" > /out/screenshot-check.txt 2>&1 <<'PYEOF'
import sys, subprocess
out = subprocess.run(["identify", "-format", "%w %h %[fx:standard_deviation]", sys.argv[1]],
                     capture_output=True, text=True)
print("identify:", out.stdout, out.stderr)
PYEOF
else
    echo "NO SCREENSHOT PRODUCED" > /out/screenshot-check.txt
fi

chown -R 1000:1000 /out
