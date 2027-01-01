# Manual installation (without Steam Workshop)

Both mods are independent: install **Preserve and Relocate**, **Less Destructive Archaeology**, or both. You do not need a Workshop subscription, the Civ V SDK, or another mod.

## 1. Requirements

- Civilization V with the **Brave New World** expansion enabled.
- Single-player mode. Multiplayer and hotseat are not supported.
- Version 1 is an **alpha test build**. Automated checks pass, but the mods have not yet been verified in a running game. Back up your saves and start a fresh test game.

## 2. Get the files

**Recommended: prebuilt packages**

1. Open the repository's [Actions page](https://github.com/Zachris-dev/CIV5mods/actions/workflows/tests.yml).
2. Select a successful **Tests** run on the `main` branch.
3. In the run summary, download the **CIV5mods-packages** artifact. You must be signed into GitHub to download Actions artifacts.
4. Extract that outer ZIP into a temporary folder. Inside it are the individual mod packages:
   - `Preserve and Relocate (v 1).zip`
   - `Less Destructive Archaeology (v 1).zip`
5. Use the individual ZIP(s) for manual installation. The equally named `.civ5mod` files are alternative 7-Zip archives for Civ V and Workshop packaging; you do not need them when installing the ZIPs.

**Alternative: source download (no GitHub account or build tools needed)**

If the Actions artifact has expired or you cannot download it, open the [repository](https://github.com/Zachris-dev/CIV5mods), make sure the `main` branch is selected, and choose **Code → Download ZIP**. Extract the repository ZIP somewhere temporary. In its `mods/` directory, copy the complete `preserve-and-relocate` and/or `less-destructive-archaeology` folder into your game's MODS folder. The required manifests and runtime files are already included. Do not copy the repository root or the outer `mods/` directory itself.

To generate the same individual manual-install ZIPs locally instead, run `python3 scripts/package_mods.py --check --build --zip-only` from the extracted repository root with Python 3 installed. The ZIPs appear in `dist/`.

## 3. Install

Close Civilization V first. The MODS directory is in your game's **user-data** folder, not the Steam game installation folder. On Windows, open File Explorer, go to your Documents folder (including a redirected or OneDrive Documents folder if applicable), and navigate to:

```text
Documents\My Games\Sid Meier's Civilization 5\MODS
```

If the directory is missing, launch Civ V once and exit, then check again. Create the `MODS` folder inside the existing Civ V user-data directory if needed.

Extract each individual mod ZIP **directly into MODS**, preserving its contained folder structure. With both v1 ZIPs installed, the resulting layout should be:

```text
MODS/
  Preserve and Relocate (v 1)/
    Preserve and Relocate (v 1).modinfo
    Art/
    Database/
    Lua/
    UI/
  Less Destructive Archaeology (v 1)/
    Less Destructive Archaeology (v 1).modinfo
    Database/
    Lua/
```

If you used the source download, the outer folder names will differ, but each must directly contain its own `.modinfo` file and runtime subdirectories. Avoid extracting into an extra nested folder, leaving files inside a ZIP, or mixing the contents of the two mods into a single directory.

### Other operating systems

The equivalent user-data paths for some common installations are:

| Platform | MODS directory |
| --- | --- |
| macOS (Steam native) | `~/Documents/Aspyr/Sid Meier's Civilization 5/MODS` |
| macOS (Mac App Store Campaign Edition) | `~/Library/Containers/com.aspyr.civ5campaign/Data/Library/Application Support/Civilization V Campaign Edition/MODS` |
| Linux (Steam native) | `~/.local/share/Aspyr/Sid Meier's Civilization V/MODS` |

For Steam Proton, use the Windows directory layout inside the game's Proton prefix (Steam library `steamapps/compatdata/8930/pfx/drive_c/users/steamuser/`). Paths can vary by edition and installation. Locate the existing Civ V user-data directory containing your saves before creating a MODS folder.

These mods contain no replacement DLL, but their behavior on macOS and Linux has not been tested. Some older Mac builds hide the Mods menu; the [community Mac installation guide](https://steamcommunity.com/sharedfiles/filedetails/?id=359469616) explains the platform-specific setup. See also [Aspyr's Linux FAQ](https://support.aspyr.com/hc/en-us/articles/360020549611-Civilization-V-Linux-FAQ) for the native user-data location.

## 4. Enable and play

1. Launch Civilization V, with Brave New World enabled.
2. Select **Mods** on the main menu and accept the warning.
3. Tick **Preserve and Relocate** and/or **Less Destructive Archaeology**.
4. Select **Next**, then **Single Player**. Start a game or load a compatible modded save from this menu, not the ordinary Single Player menu.
5. You can enable Advancing Worker separately if you use it; the mods are designed to coexist independently, although in-game compatibility testing is still pending.

## 5. Updating, uninstalling and troubleshooting

- To update, close the game and move the old manual-install folder out of MODS before extracting the new version. Do not keep Workshop and manual copies of the same mod enabled at once. If switching from Workshop to manual installation, unsubscribe from the corresponding Workshop item first.
- To uninstall, disable the mod and remove its folder from MODS while the game is closed. Keep a backup of the old version and your saves outside MODS. Do not assume saves that used a mod will work after removing or updating it.
- If the mod is missing from the list, confirm the ZIP is extracted, that its `.modinfo` file is directly in the mod folder, that you used the correct user-data directory, and that Brave New World is enabled. Restart the game.
- If a mod appears but has no effect, make sure you ticked it and continued via **Next** instead of returning to the main menu. Try a new game with only the affected mod enabled to isolate conflicts.

For bug reports, use [GitHub Issues](https://github.com/Zachris-dev/CIV5mods/issues). Include the mod name and version, game expansion/version, operating system, other enabled mods, and the steps to reproduce the problem.

See [the design and in-game acceptance criteria](design.md) for what still needs testing.
