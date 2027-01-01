# Preserve and Relocate (v1 alpha)

When a human worker stands on an owned Academy, Customs House, Manufactory, Holy Site or Citadel over a **revealed** strategic resource or antiquity site, a separate packing/salvage control appears near the unit panel. No action is shown for an unrevealed site or resource.

1. Select the eligible worker and click **Pack improvement** (or the salvage reward). The worker spends normal mine-equivalent work each turn; the old improvement remains until completion. The action can be cancelled, and moving, losing the worker or losing eligibility cancels progress.
2. An Academy, Customs House or Manufactory becomes a two-move civilian transport. The original worker is consumed.
3. Move the transport to a legal tile and use the native improvement construction action. It consumes the transport, places the improvement and returns the same worker unit type, carrying the original civilization-of-origin value, when the transport stays with the packing player.
4. Instead of producing transports, Holy Site salvage grants 500 faith at Standard speed (scaled by faith percentage), and Citadel salvage grants 100 gold without changing territory. The worker stays.

AI civilizations never originate packing jobs. Captured packed units are directed toward legal, owned tiles within three hexes of one of their cities, preferring unimproved tiles to ordinary improvements with neither luxury nor strategic resource. The path search chooses the nearest in hex steps among reachable candidates, avoids visible hostile units and checks native move legality. It does not predict future enemy movement. Barbarians convert captured transports to ordinary workers after the native capture has finished; the packed improvement is lost.

## Advancing Worker

Designed to work alongside [Advancing Worker](https://steamcommunity.com/sharedfiles/filedetails/?id=498947394) by CRaal: no files copied, no worker definitions or promotions replaced, no required dependency. Packing uses `Plot:GetBuildTime(BUILD_MINE, playerID)` and the selected unit's live `WorkRate(false)`. Worker-speed bonuses, build-time modifiers and movement advances are therefore retained by the existing game calculation. Actual combined play remains to be verified.

## Other worker mods

Workers are recognized from the final game database: land units with no melee or ranged combat strength, positive worker work rate and permission to perform `BUILD_MINE`. This includes eligible unique replacements and new worker classes without needing a compatibility list. Mine work is still calculated by the game for the actual unit and tile.

Packing saves the worker's database type name in the transport's persistent unit script data. Deployment restores that type if the packing player still owns the transport and the type remains eligible. Native capture recreates the transport without script data, so captured transports return the captor's normal civilization-specific worker instead; original civilization of origin is retained. The same fallback applies to older transports, invalid/missing worker types, or if another mod occupies the transport's script-data field (which we do not overwrite). Barbarian capture still produces a standard worker. No custom capture tracking or dependency on other worker mods is needed.

## Implementation and limits

- A small independent InGameUIAddin provides the pack/salvage command. It avoids replacing the standard UnitPanel, and automatically spends available work on subsequent player turns. It is not a native worker build animation.
- Packed transports use the existing spaceship booster model and native improvement portraits by reference, plus the original approved packed flags. Actual portrait-atlas coverage, flag readability and UI placement require in-game checks.
- Native capture, return-civilian, building and consumption logic is preserved. The returned worker is spawned in the BuildFinished callback before the native transport disappears. Temporary civilian stacking and exact return prompts must be tested in-game. If the engine cannot spawn the worker, the native improvement will still have been constructed; the Lua log reports the failure.
- Barbarian conversion is deliberately deferred until the next safe update or player-turn callback so the native capture has assigned the original owner. Immediate recapture within the same engine command sequence is an edge case requiring a live test.
- The optional UI extension uses local save data. Network multiplayer and hotseat are not supported. New test games recommended. No claim of compatibility with mods that replace the archaeology or unit mission DLL logic.
