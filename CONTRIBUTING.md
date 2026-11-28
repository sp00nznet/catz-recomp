# Contributing

Issues and pull requests are welcome.

## The one rule

**Nothing from the game goes in the repository.** No game files, no lifted C or
generated headers (`work/`), no code maps, no memory image, nothing generated
from CATZDLL.DLL or CATZ.WAD, and no serial number, yours or anyone's. The tool
ships; its output is made on each person's machine from their own copy.
`.gitignore` covers the usual paths; check `git status` before you commit
anyway. Screenshots of the game running are fine.

## Where your code comes from

Write it yourself, from the engine's own behavior, Microsoft's Windows 3.1 SDK
documentation and pcrecomp. Don't bring in code from GPL or LGPL projects, and
above all not from Wine or ReactOS, whose Win16 layers cover the same API this
runtime does; don't write code with them open either. Running a program as a
black box to compare its output is fine. Permissively licensed code is fine with
its notice kept: say where it came from in the pull request.

## Before a pull request

1. Lift and build from scratch: `python tools/relift.py`, then the CMake build
   in the README (MinGW gcc, `-O2`).
2. Run it: the playpen comes up, the pet moves, a toy dragged off the shelf is
   played with, and Clean Up Toys puts it back. A change to drawing comes with
   a before-and-after capture (`RECOMP_DUMP_WIN`, [docs/diagnostics.md](docs/diagnostics.md)).
3. A new entry seed (`tools/entry_seeds.json`) says which run found it.

## Where a fix belongs

- A bug in the NE lifter, the code map or the Win16 runtime belongs in
  [pcrecomp](https://github.com/sp00nznet/pcrecomp) (`tools/ne/`,
  `runtime/win16/`), not here: Dogz and Oddballz run on the same code.
- What is only about Catz goes in `runtime/game.c`, with a comment that says
  what it is and why.
