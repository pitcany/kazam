#!/bin/bash
# Build the kazam .deb inside a pristine Ubuntu container.
#   docker run --rm -e SERIES=jammy -v <repo>:/src:ro -v <outdir>:/out \
#       ubuntu:22.04 bash /src/packaging/build-deb.sh
# SERIES: jammy | noble (must match the container image).
set -eux
export DEBIAN_FRONTEND=noninteractive
SERIES="${SERIES:?set SERIES=jammy|noble}"
case "$SERIES" in
    jammy) SUFFIX="~ubuntu22.04.1" ;;
    noble) SUFFIX="~ubuntu24.04.1" ;;
    *) echo "unknown series"; exit 1 ;;
esac
SNAP_DATE="20260719"
UPSTREAM_VER="2.0.0~git${SNAP_DATE}"
DEB_VER="${UPSTREAM_VER}-1${SUFFIX}"

apt-get update -qq
apt-get install -y -qq devscripts debhelper dh-python lintian \
    python3-all python3-setuptools python3-distutils-extra \
    gettext intltool > /tmp/apt.log 2>&1

# Copy the source tree (mounted read-only) and strip non-source dirs.
BUILDROOT=/build
mkdir -p "$BUILDROOT"
SRCDIR="$BUILDROOT/kazam-${UPSTREAM_VER}"
cp -r /src "$SRCDIR"
rm -rf "$SRCDIR"/.git "$SRCDIR"/repro "$SRCDIR"/packaging \
       "$SRCDIR"/patches "$SRCDIR"/docs "$SRCDIR"/kazam/__pycache__ \
       "$SRCDIR"/kazam/*/__pycache__ "$SRCDIR"/snapcraft.yaml

# Orig tarball, then debian/.
tar -C "$BUILDROOT" -czf "$BUILDROOT/kazam_${UPSTREAM_VER}.orig.tar.gz" \
    "kazam-${UPSTREAM_VER}"
cp -r /src/packaging/debian "$SRCDIR/debian"

cat > "$SRCDIR/debian/changelog" <<EOF
kazam (${DEB_VER}) ${SERIES}; urgency=medium

  * New maintainer snapshot of the community Kazam 2.x line
    (henrywoo fork, git ${SNAP_DATE}); supersedes the unmaintained
    1.4.5 packages shipped since 2014.
  * Fix source installability: setuptools build, optional DistUtilsExtra,
    prune bogus runtime dependencies (hiq-python, cmake).
  * Fix crashes when xdotool or canberra-gtk-play are missing.
  * Fix NameError in area-selection arrow-key handling.
  * Prefer Ayatana AppIndicator3 with fallback to legacy AppIndicator3.
  * Drop deprecated GObject.threads_init(); version the Gst import.
  * License metadata corrected to GPL-3+ (source headers were never
    relicensed).

 -- Yannik Pitcan <pitcany@gmail.com>  Sun, 19 Jul 2026 12:00:00 -0700
EOF

cd "$SRCDIR"
dpkg-buildpackage -us -uc -sa 2>&1 | tee /tmp/build.log

cd "$BUILDROOT"
mkdir -p /out
cp -v kazam_* /out/ || true
lintian --info kazam_*.changes > /out/lintian.txt 2>&1 || true
cp /tmp/build.log /out/
( cd /out && sha256sum kazam_* > SHA256SUMS )
chown -R 1000:1000 /out
