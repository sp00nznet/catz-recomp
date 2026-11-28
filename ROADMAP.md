# Roadmap

What a player would notice first. The evidence for each item, and what has been
ruled out, is in [docs/roadmap.md](docs/roadmap.md).

- [x] CATZDLL.DLL and CATZ.WAD lifted into one tree and linked clean
- [x] The playpen renders: wallpaper, toy shelf, the pet drawn by the engine's
      ball rasterizer at the ~18 fps it was written for
- [x] The pet's whole state machine, the mouse in its hole
- [x] Toys, Clean Up Toys, adoption from the five portraits, naming
- [x] The shelf panel: caption bar, system menu, Options and Help menus
- [x] Saving: settings and your cat, between runs
- [x] Sound: the engine's effects through `sndPlaySound`
- [x] The toolchain and the Win16 runtime moved into pcrecomp (`tools/ne/`,
      `runtime/win16/`)
- [ ] The four Options entries that open dialogs (General Options, CatNapz
      Options, Choose Another Kitten, Create Adoption Kit)
- [ ] `SOSLIB03`'s stereo and mixing (37 ordinals, stubbed), if audible
- [ ] Desktop mode, the camera, CatNapz (the screensaver)
- [ ] The reported black patches, if they reproduce
- [ ] The nine Win16 imports still stubbed, as the engine reaches them

## Out of scope

- Shipping Catz's files or anything generated from them (lifted C, code maps,
  the memory image): you build from your own copy.
- A serial number, or any way around asking for one: the game's own
  registration stays as it is.
- Dogz and Oddballz: the same engine family, in their own repositories.
