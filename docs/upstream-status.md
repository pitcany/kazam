# Upstream Status

Date: 2026-07-19.

## Original upstream — dead
- Project: https://launchpad.net/kazam (David Klasinc, bzr).
- Last release: 1.4.5 (2014); no maintainer activity for >10 years; bug list
  untriaged (e.g. LP #1980699, Wayland black screen, open since 2022).
- Hosting is Bazaar-only; there is no git mirror on Launchpad or GitHub, so
  this repository cannot carry the original as a git remote. Provenance is
  preserved via source copyright headers (© 2010–2012 Klasinc/Higginson),
  NEWS, and this document.
- Ubuntu still ships 1.4.5 (jammy `1.4.5-5`, noble `1.4.5-6`) with Debian
  patches; Debian/Ubuntu maintainers are effectively the only "upstream"
  that snapshot has.

## Adopted upstream — henrywoo/kazam ("Kazam 2.x")
- https://github.com/henrywoo/kazam — ~380 stars, PyPI `kazam` 2.0.0,
  snap packaging added Jan 2025, last commit Feb 2025 (`aff1ea4`, our base).
- Single-maintainer (Henry Fuheng Wu); responsive historically, cadence low.
- Git history starts at a squashed 2019 import of the original code
  ("first commit", HenryFuhengWu) — original bzr history is not preserved
  upstream either.
- 29 open issues; relevant ones:
  - #51 "Recording start, push, and finished is not active … Ubuntu 24.04"
    — closed without fix; not reproducible with a complete install (see
    docs/original-failure-analysis.md §2.3); the concrete failure modes we
    could reproduce for git installs are fixed on this branch.
  - #14 Wayland unsupported — architectural, out of scope here.

## This branch
- `modernize/ubuntu-current`, based on fork master `aff1ea4`.
- Code fixes are intentionally small, typed commits so they can be offered
  upstream as-is; `patches/` contains `git format-patch` output vs fork
  master, and `docs/upstream-pr-draft.md` is a ready PR description
  (NOT submitted — per project rules, no remote pushes).
- Packaging (`packaging/`) and process docs (`docs/`, `repro/`) are
  downstream-only material; they are excluded from the upstream patch set.

## Recommended long-term posture
1. Offer the fix commits upstream to henrywoo/kazam (draft ready).
2. Keep the deb packaging downstream (or a PPA); Debian reintroduction of a
   2.x would require the fork maintainer to cut a real release with the
   corrected license metadata.
3. Wayland support remains the genuinely unsolved gap for everyone; treat
   any future portal/PipeWire backend as a separate project-sized effort.
