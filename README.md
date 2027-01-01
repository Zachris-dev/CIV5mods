# Civilization V mods

Two independent quality-of-life mods for Civilization V: Brave New World. Both can be installed together, or either one can be installed by itself.

| Project | What it does |
| --- | --- |
| [Preserve and Relocate](mods/preserve-and-relocate/) | Pack Academy, Customs House and Manufactory improvements away from revealed strategic resources and antiquity sites; dismantle Holy Sites and Citadels for a one-time reward. |
| [Less Destructive Archaeology](mods/less-destructive-archaeology/) | Preserve vegetation at a dig site and retain the old improvement if the archaeologist recovers an artifact or receives culture. A landmark intentionally replaces it. |

**Version 1 is an alpha intended for in-game testing, not yet a verified public release.** Automated tests validate SQL, decisions, persistence, and game-adapter logic with simulated API callbacks. The original game engine, model rendering and actual AI behavior have not been tested in a running Civ V installation. See [design and in-game acceptance criteria](docs/design.md).

## Installation and Workshop packages

**Installing without Steam Workshop?** See the [step-by-step manual installation guide](docs/manual-installation.md), including a no-account source download option.

Download the `CIV5mods-packages` artifact from a successful GitHub Actions run. Each mod has its own `.civ5mod` (7-Zip, root manifest) for Workshop upload and a manual-install ZIP. Extract a manual-install ZIP into:

```
Documents\My Games\Sid Meier's Civilization 5\MODS
```

It creates a separate mod folder. Alternatively, place the `.civ5mod` archive in MODS for Civ V to extract. In Civ V select **Mods**, enable the desired mod(s), then start the game from the Mods menu. Brave New World is required; single player is supported by design. Start a new test game or work with a backup save rather than adding/removing mods mid-campaign.

The packages contain only original Lua, SQL, XML and the original packed-unit flag texture. Game-supplied meshes and improvement portraits are referenced by their database identifiers, not redistributed. The two mods have distinct stable mod IDs; no DLL, existing UI replacement, other Workshop mod source code or additional DLC content is bundled. See [Workshop publishing notes](docs/workshop.md).

## Development

- Regenerate manifests following any content changes: `python3 scripts/package_mods.py --write-manifests`.
- Before each commit: `python3 -m unittest discover -s tests -v`, `python3 scripts/package_mods.py --check`, and `for test in tests/test_*.lua; do lua5.1 "$test" || exit; done`.
- Build packages: `python3 scripts/package_mods.py --check --build` (requires 7-Zip); use `--zip-only` for manual-install ZIPs without 7-Zip.
- The active GitHub ruleset requires pull requests and the passing `tests` CI check on `main`. CI verifies Lua 5.1 syntax, SQL and adapter assertions, builds both packages, verifies extracted Workshop package contents, and uploads them.
- No feature is considered in-game tested until the corresponding acceptance case in the design is verified on a real Civ V BNW installation.
