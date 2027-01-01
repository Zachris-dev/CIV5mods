# Workshop publishing notes

Each mod is an independent item for game App ID 8930 (Civilization V). Version 1 is a test build, not a released Workshop item.

## Package checklist

- A successful `tests` CI run has the `CIV5mods-packages` artifact; unpack that outer artifact ZIP.
- Choose the appropriate **.civ5mod** file for each item. It is a standard 7-Zip archive with exactly one root-level .modinfo, file hashes, SQL activation, Lua entrypoint and only its own runtime files. There is also a manual-install ZIP for convenience.
- Run the acceptance cases in [design.md](design.md) with Brave New World before making the Workshop listing public. Test each mod on its own and both together, with Advancing Worker enabled and disabled.
- Use the Civilization V SDK/ModBuddy Workshop tools or a compatible Civ V uploader with the owner's logged-in Steam account. Give the two items separate names and retain the original UUID and Workshop item ID for later updates. Increment the integer manifest version for updates.
- Provide separate original preview artwork or screenshots from actual tested play, choose relevant tags, set the desired visibility, and enter a description. No download of third-party Workshop mods and no redistribution of Firaxis models, atlases, or DLLs is required. Steam account acceptance of any publishing terms and final visibility remain the owner's decision.
- Check the published item, subscribe to it on a clean game installation, and verify that the downloaded content loads. This repository does not automatically publish to Steam.

## Listing copy: Preserve and Relocate

Great People improvements do not have to permanently compete with a strategic resource or antiquity site you discover later. Use a worker to carefully dismantle an Academy, Customs House or Manufactory and transport it to a new legal location. Packing uses mine-equivalent work and the worker is restored after deployment. Holy Sites may be salvaged for faith and Citadels for a small gold payment instead of moving them. Captured packed improvements can be redeployed by AI civilizations, or lost to barbarian capture.

Requires Brave New World. Designed for single player and to work alongside Advancing Worker. This mod does not need Less Destructive Archaeology; they may be used separately or together.

Suggested tags: Units, Improvements, Other.

## Listing copy: Less Destructive Archaeology

Excavate antiquity sites without unnecessarily destroying forests, jungles, marshes or existing tile improvements. Recovering an artifact or culture preserves the original improvement; creating a landmark intentionally replaces it. Native archaeology rewards and diplomacy are retained. Uses the existing Landmark and archaeological dig graphics.

Requires Brave New World. Designed for single player. This mod does not need Preserve and Relocate; they may be used separately or together.

Suggested tags: Improvements, Other.

The public descriptions should only claim tested compatibility after completing the in-game acceptance cases.
