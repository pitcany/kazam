# Building Kazam

## Python package (development)

```bash
python3 -m venv --system-site-packages .venv
.venv/bin/pip install .          # plain setuptools path
.venv/bin/kazam --debug
```

With `python3-distutils-extra` installed, `setup.py build` additionally
builds translations (`po/`), merged desktop file and icons — that path is
used by the deb build. Without it, a pre-generated `data/kazam.desktop` is
installed instead and translations are skipped.

## Debian packages (jammy + noble)

Containerized; nothing touches the host system:

```bash
docker run --rm -e SERIES=jammy -v "$PWD":/src:ro \
    -v "$PWD/packaging/out/22.04":/out ubuntu:22.04 \
    bash /src/packaging/build-deb.sh

docker run --rm -e SERIES=noble -v "$PWD":/src:ro \
    -v "$PWD/packaging/out/24.04":/out ubuntu:24.04 \
    bash /src/packaging/build-deb.sh
```

The script copies the read-only source, strips non-source dirs, creates the
orig tarball, adds `packaging/debian/`, runs `dpkg-buildpackage -us -uc`,
runs lintian (`lintian.txt`) and writes `SHA256SUMS`.

Versioning: `2.0.0~git<YYYYMMDD>-1~ubuntu<XX.YY>.1` — sorts above the distro
`1.4.5-*` and below a future `2.0.0-1`.

## Test harnesses

- `repro/distro.sh` — archive kazam 1.4.5 behaviour under Xvfb.
- `repro/fork.sh` — fork-as-shipped (PyPI + git) install/launch matrix.
- `repro/record-test.sh` — full GUI-driven record/pause/finish + screenshot
  with ffprobe/astats/YDIF verification. `INSTALL_MODE=pypi|local|deb`
  (deb mode: also mount the built packages at `/debs`).
- `repro/host-record-test.sh` — sandboxed host test on the real X server.

Example (deb verification on noble):

```bash
docker run --rm -e INSTALL_MODE=deb -v "$PWD":/src:ro \
    -v "$PWD/packaging/out/24.04":/debs:ro \
    -v "$PWD/repro/out/noble-record-deb":/out \
    ubuntu:24.04 bash /src/repro/record-test.sh
```
