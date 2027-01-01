# Civilization V mods

Two independent quality-of-life mods for Civilization V: Brave New World.

| Project | Status |
| --- | --- |
| [Preserve and Relocate](mods/preserve-and-relocate/) | In development; decision logic only |
| [Less Destructive Archaeology](mods/less-destructive-archaeology/) | In development; vegetation SQL only |

Neither project is a playable release yet. They will be separately installable and should work together. Existing game art will be referenced at runtime rather than distributed.

## Development

- See the [design and in-game acceptance criteria](docs/design.md).
- Run the automated suite from the repository root before every commit: `python3 -m unittest discover -s tests -v` and `lua5.1 tests/test_relocation.lua`.
- GitHub Actions runs the suite on pushes and pull requests. The required check for merging into `main` is `tests`.
- Add regression tests for behavior changes; do not merge failing or pending checks.
- Automated tests are deliberately limited to database behavior and isolated decision logic. Do not mark the game integration or release as tested until the documented in-game checks pass with Brave New World, both with and without Advancing Worker where applicable.

No game DLLs, models or other redistributed game assets are included.
