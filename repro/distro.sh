#!/bin/bash
# Reproduce distro kazam 1.4.5 behaviour on Ubuntu 22.04/24.04 under Xvfb.
# Run inside a plain ubuntu:22.04 / ubuntu:24.04 container:
#   docker run --rm -v <repo>:/src:ro -v <outdir>:/out ubuntu:XX.04 bash /src/repro/distro.sh
set -ux
export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8

apt-get update -qq
apt-get install -y -qq kazam xvfb dbus-x11 x11-apps imagemagick xterm xdotool \
    pulseaudio pulseaudio-utils procps > /out/apt-install.log 2>&1
RC_INSTALL=$?
dpkg -s kazam | grep -E '^(Package|Version)' > /out/kazam-version.txt 2>&1
python3 --version >> /out/kazam-version.txt

# Fetch the distro packaging as reference for our own .deb work (jammy only).
if grep -q 22.04 /etc/os-release; then
    sed -i 's/^# deb-src/deb-src/' /etc/apt/sources.list
    apt-get update -qq
    apt-get install -y -qq dpkg-dev >> /out/apt-install.log 2>&1
    mkdir -p /out/apt-source && cd /out/apt-source
    apt-get source kazam > /out/apt-source.log 2>&1
    cd /
fi

# X + session bus + pulseaudio (null sink so audio sources exist)
export XDG_RUNTIME_DIR=/tmp/xdg && mkdir -p $XDG_RUNTIME_DIR && chmod 700 $XDG_RUNTIME_DIR
Xvfb :99 -screen 0 1920x1080x24 &
export DISPLAY=:99
sleep 2
eval "$(dbus-launch --sh-syntax)"
pulseaudio --start --exit-idle-time=-1 --disallow-exit \
    --load="module-null-sink sink_name=nullsink" > /out/pulse.log 2>&1

# Launch kazam with debug logging; give it time to paint, then screenshot.
timeout -s TERM 30 kazam --debug > /out/kazam-debug.log 2>&1 &
KPID=$!
sleep 12
import -window root /out/screen-initial.png 2>> /out/kazam-debug.log
# Try pressing the Record button (it has default focus) via keyboard.
xdotool key --clearmodifiers Return
sleep 8
import -window root /out/screen-after-record.png 2>> /out/kazam-debug.log
sleep 5
kill $KPID 2>/dev/null
wait $KPID
echo "kazam exit status: $?" >> /out/kazam-debug.log
ls -la ~/ /tmp >> /out/kazam-debug.log 2>&1

chown -R 1000:1000 /out
