#!/bin/bash
# Reproduce the henrywoo/kazam fork as shipped (PyPI 2.0.0 per README, plus
# local git master) on Ubuntu 22.04/24.04 under Xvfb.
#   docker run --rm -v <repo>:/src:ro -v <outdir>:/out ubuntu:XX.04 bash /src/repro/fork.sh
set -ux
export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8

apt-get update -qq
# Dependencies exactly as the fork README instructs, plus GI/GStreamer runtime
# bits pip cannot provide, plus test harness tools.
apt-get install -y -qq build-essential libpython3-dev \
    libdbus-1-dev libcairo2-dev libgirepository1.0-dev \
    gir1.2-gudev-1.0 gir1.2-keybinder-3.0 python3-gi python3-gi-cairo \
    python3-gst-1.0 xdotool cmake \
    gir1.2-gtk-3.0 gir1.2-wnck-3.0 gstreamer1.0-pulseaudio \
    gstreamer1.0-plugins-good gstreamer1.0-plugins-ugly gstreamer1.0-plugins-bad \
    gstreamer1.0-libav python3-venv python3-pip \
    xvfb dbus-x11 x11-apps imagemagick xterm \
    pulseaudio pulseaudio-utils procps > /out/apt-install.log 2>&1
# appindicator differs across releases; try both, tolerate failure
apt-get install -y -qq gir1.2-appindicator3-0.1 >> /out/apt-install.log 2>&1
apt-get install -y -qq gir1.2-ayatanaappindicator3-0.1 >> /out/apt-install.log 2>&1

python3 --version > /out/versions.txt
dpkg -l | grep -E 'gir1.2-(gtk-3|wnck|keybinder|appindicator|ayatana)' >> /out/versions.txt

# --- Install path A: PyPI, as README says ("pip install -U kazam") ---
python3 -m venv --system-site-packages /venv-pypi
/venv-pypi/bin/pip install -U kazam > /out/pip-pypi.log 2>&1
echo "pip (PyPI) exit: $?" >> /out/pip-pypi.log
/venv-pypi/bin/pip show kazam >> /out/pip-pypi.log 2>&1

# --- Install path B: local git master (copied from :ro mount) ---
cp -r /src /build
python3 -m venv --system-site-packages /venv-git
/venv-git/bin/pip install /build > /out/pip-git.log 2>&1
echo "pip (git) exit: $?" >> /out/pip-git.log

# X + session bus + pulseaudio with null sink
export XDG_RUNTIME_DIR=/tmp/xdg && mkdir -p $XDG_RUNTIME_DIR && chmod 700 $XDG_RUNTIME_DIR
Xvfb :99 -screen 0 1920x1080x24 &
export DISPLAY=:99
sleep 2
eval "$(dbus-launch --sh-syntax)"
pulseaudio --start --exit-idle-time=-1 --disallow-exit \
    --load="module-null-sink sink_name=nullsink" > /out/pulse.log 2>&1
pactl list short sinks sources > /out/pactl.log 2>&1 || pactl list short > /out/pactl.log 2>&1

run_kazam () {  # $1 = venv dir, $2 = tag
    local BIN="$1/bin/kazam"
    [ -x "$BIN" ] || { echo "no $BIN" > /out/kazam-$2.log; return; }
    timeout -s TERM 35 "$BIN" --debug > /out/kazam-$2.log 2>&1 &
    local KPID=$!
    sleep 14
    import -window root /out/screen-$2-initial.png 2>> /out/kazam-$2.log
    # Record button has focus on startup; activate it, wait through the
    # 5s countdown plus a few seconds of recording, then screenshot again.
    xdotool key --clearmodifiers Return
    sleep 12
    import -window root /out/screen-$2-recording.png 2>> /out/kazam-$2.log
    sleep 4
    kill $KPID 2>/dev/null
    wait $KPID
    echo "kazam exit status: $?" >> /out/kazam-$2.log
    find /tmp /root -maxdepth 2 -name 'kazam*' -o -name '*.mp4' -o -name '*.webm' -o -name '*.movie' 2>/dev/null >> /out/kazam-$2.log
}

run_kazam /venv-pypi pypi
run_kazam /venv-git git

chown -R 1000:1000 /out
