# Installing Kazam 2.0.0~git (modernized)

Prebuilt artifacts live in `packaging/out/22.04/` (jammy) and
`packaging/out/24.04/` (noble); verify against `SHA256SUMS` first:

```bash
cd packaging/out/24.04        # or 22.04
sha256sum -c SHA256SUMS
```

## A. apt install (recommended; replaces the distro 1.4.5 package)

```bash
# Ubuntu 24.04 / noble-based:
sudo apt install ./kazam_2.0.0~git20260719-1~ubuntu24.04.1_all.deb

# Ubuntu 22.04 / jammy-based (incl. Zorin 17):
sudo apt install ./kazam_2.0.0~git20260719-1~ubuntu22.04.1_all.deb
```

`apt` resolves all dependencies (GTK/GStreamer/PyGObject stack, x264 encoder
via `gstreamer1.0-plugins-ugly`, `gstreamer1.0-pulseaudio`, `xdotool`,
canberra). The version `2.0.0~git… > 1.4.5-*` upgrades cleanly over the
distro package; a later official 2.0.0-1 would upgrade over it in turn.

### Uninstall / revert to distro package

```bash
sudo apt remove kazam            # remove entirely
# or go back to the (ancient) archive version:
sudo apt install kazam=1.4.5-5   # jammy (1.4.5-6 on noble)
```

User settings live in `~/.config/kazam/kazam.conf`; remove that file to
purge preferences.

## B. No-root fallback (pip in a venv)

Runtime GI dependencies come from the distro (no root? they are almost
certainly already installed on any GNOME system): `python3-gi`,
`python3-gi-cairo`, `gir1.2-gtk-3.0`, `gir1.2-wnck-3.0`,
`gir1.2-keybinder-3.0`, `gstreamer1.0-plugins-good/-ugly`,
`gstreamer1.0-pulseaudio`, `python3-dbus`, `python3-cairo`, `python3-xdg`.

```bash
python3 -m venv --system-site-packages ~/.local/share/kazam-venv
~/.local/share/kazam-venv/bin/pip install /path/to/this/tree
ln -s ~/.local/share/kazam-venv/bin/kazam ~/.local/bin/kazam
# desktop entry (optional):
cp data/kazam.desktop ~/.local/share/applications/
sed -i "s|^Exec=kazam|Exec=$HOME/.local/bin/kazam|" ~/.local/share/applications/kazam.desktop
```

Uninstall: `rm -rf ~/.local/share/kazam-venv ~/.local/bin/kazam
~/.local/share/applications/kazam.desktop`.

Note: unlike fork master, this tree's `pip install .` needs **no** cmake,
build-essential or DistUtilsExtra.

## C. Rebuilding the .debs yourself

See BUILDING.md (`packaging/build-deb.sh`, containerized, no host root).
