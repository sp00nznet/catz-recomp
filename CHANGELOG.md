# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[SemVer](https://semver.org/).

## [Unreleased]

### Added
- Catz (PF.Magic, 1996) recompiled: CATZDLL.DLL and CATZ.WAD lifted to C into
  one tree on pcrecomp's NE toolchain, running on a Win16 API layer over
  Win32 and GDI. The playpen, the pet's behavior, toys, adoption, the shelf
  panel and its menus, saving and sound work (README, Status).
- `docs/`: the architecture, the Win16 layer, diagnostics, the lifter defects
  found on the way, investigations and the detailed roadmap.
- ROADMAP.md and CONTRIBUTING.md.

### Changed
- The NE toolchain and the Win16 runtime moved into pcrecomp (`tools/ne/`,
  `runtime/win16/`); this repository keeps only what is Catz's own
  (`runtime/game.c`, `tools/relift.py`, the entry seeds).
