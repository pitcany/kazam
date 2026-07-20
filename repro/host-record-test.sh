#!/bin/bash
# Host (real X11, :1) record + screenshot test for the fixed tree.
# Fully sandboxed: private XDG_CONFIG_HOME and output dir, venv install,
# temporary sine module unloaded afterwards. No sudo, nothing system-wide.
set -ux
SRC="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${1:?usage: host-record-test.sh <workdir>}"
mkdir -p "$WORK"/{config/kazam,videos,pictures,out}

export DISPLAY=:1
export DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
export XDG_CONFIG_HOME="$WORK/config"

# XDG user dirs so kazam saves into the sandbox
cat > "$WORK/config/user-dirs.dirs" <<EOF
XDG_VIDEOS_DIR="$WORK/videos"
XDG_PICTURES_DIR="$WORK/pictures"
XDG_DOCUMENTS_DIR="$WORK/videos"
EOF

cat > "$WORK/config/kazam/kazam.conf" <<EOF
[main]
audio_source = 0
audio2_source = 0
codec = 2
counter = 1
framerate = 15
capture_cursor = True
capture_speakers = True
capture_microphone = False
countdown_splash = False
autosave_video = True
autosave_video_dir = $WORK/videos
autosave_video_file = Kazam_screencast
autosave_picture = True
autosave_picture_dir = $WORK/pictures
autosave_picture_file = Kazam_screenshot
shutter_sound = False
first_run = False
webcam_source = 0
shutter_type = 0
last_x = 100
last_y = 100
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

# venv from the fixed tree (system GI via system-site-packages)
/usr/bin/python3 -m venv --system-site-packages "$WORK/venv"
"$WORK/venv/bin/pip" install --no-deps "$SRC" > "$WORK/out/pip.log" 2>&1
echo "pip exit: $?" >> "$WORK/out/pip.log"

# 440 Hz tone into the default sink; its monitor is what kazam records
SINE_ID=$(pactl load-module module-sine frequency=440 || echo "")

"$WORK/venv/bin/kazam" --debug > "$WORK/out/kazam.log" 2>&1 &
KPID=$!
sleep 10
xdotool key --clearmodifiers super+ctrl+r
sleep 8
xdotool key --clearmodifiers super+ctrl+f
sleep 8
kill $KPID 2>/dev/null; wait $KPID

# Screenshot function test
timeout 25 "$WORK/venv/bin/kazam" --debug -f > "$WORK/out/kazam-screenshot.log" 2>&1

[ -n "$SINE_ID" ] && pactl unload-module "$SINE_ID"

VID=$(ls -t "$WORK/videos"/Kazam_screencast* 2>/dev/null | head -1)
if [ -n "$VID" ]; then
    ffprobe -v error -show_format -show_streams "$VID" > "$WORK/out/ffprobe.txt" 2>&1
    ffmpeg -v info -i "$VID" -vf signalstats,metadata=print:key=lavfi.signalstats.YDIF \
        -f null - 2>&1 | grep -o "YDIF=[0-9.]*" | head -300 > "$WORK/out/ydif.txt"
    ffmpeg -v info -i "$VID" -map a -af astats -f null - > "$WORK/out/astats.txt" 2>&1
else
    echo "NO VIDEO PRODUCED" > "$WORK/out/ffprobe.txt"
fi
PIC=$(ls -t "$WORK/pictures"/Kazam_screenshot* 2>/dev/null | head -1)
if [ -n "$PIC" ]; then
    identify -format "%w %h stddev=%[fx:standard_deviation]\n" "$PIC" > "$WORK/out/screenshot-check.txt" 2>&1 || \
        python3 -c "from PIL import Image; import sys,statistics; im=Image.open('$PIC').convert('L'); px=list(im.getdata()); print(im.size, 'stddev=', statistics.pstdev(px))" > "$WORK/out/screenshot-check.txt" 2>&1
else
    echo "NO SCREENSHOT PRODUCED" > "$WORK/out/screenshot-check.txt"
fi
echo DONE
