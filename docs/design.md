# Agreed design and acceptance criteria

Target: Civilization V with Brave New World. Two separately installable mods.

## Preserve and Relocate

- Only a human-controlled worker (a land civilian with positive work rate and a mine build in the final game database) on an owned tile can initiate packing/salvage, and only on a Great Person improvement over a strategic resource or an antiquity site that the worker's team has already revealed. Hidden resources must not cause an action button to appear, including in its disabled state. Read the resource through the acting team's reveal-aware query; never query the unrevealed resource ID.
- Packing takes the same base worker work as a mine and must respect game speed and worker modifiers, including Advancing Worker. Recheck eligibility on completion. No AI-initiated packing.
- Academy, Customs House and Manufactory pack into dedicated undefended civilian units with two movement points, using the game's spaceship booster model by reference and the approved packed-building icon concept. Packing consumes the worker; unpacking consumes the transport, places the corresponding improvement and creates a worker. Preserve the worker's original civilization, including city-states, across those transformations so the base game's return-captured-unit option still makes sense.
- Preserve the exact eligible worker unit type during ordinary transport, using its stable database type name in native unit script data. Do not overwrite another mod's script data. If captured, legacy, missing or invalid metadata, return the receiving civilization's default worker (including a unique worker replacement), rather than track captures manually. Preserve original civilization in all cases.
- Ordinary enemy capture transfers the packed transport. Barbarian capture converts it to a worker and loses the improvement. Do not provide a copy of the improvement or extra workers.
- Holy Site salvage grants 500 faith at Standard speed; scale with game speed. Citadel salvage grants 100 gold and does not change tile ownership or allow Citadel transport. These salvage actions remove the improvement but leave the worker. Use the same restriction on revealed underlying resource/site.
- An AI can use captured packed units. Prefer legal, owned, unimproved tiles in one of its cities' workable radius; if unavailable, prefer legal improved owned workable tiles without strategic or luxury resources. Do not overwrite another Great Person improvement or landmark. Within a priority, prefer shorter safe reachable routes. No AI packing. The implemented AI adapter uses a revealed-hex shortest-step search, filters visible enemy units and validates native moves. Future enemy movement and full DLL pathfinding are not simulated.
- Keep the existing game's graphics. Test stacking before implementing any special handling. Use the approved original packed icon design (flask, coins, cog over crate); no game art files should be redistributed.

### Required game tests

| ID | Scenario | Expected |
| --- | --- | --- |
| PR-01 | Each of three packable improvements on each revealed qualifying resource/site | Action visible; correct transport created on completion |
| PR-02 | Same tiles before resource-revealing tech, including hidden antiquity | No action, even disabled; becomes available after reveal |
| PR-03 | Nonqualifying resource, resource-free tile, unowned tile, AI worker | No action |
| PR-04 | Ordinary mine vs packing, across speeds and Advancing Worker | Same base work, normal modifiers |
| PR-05 | Deploy each packed type | Corresponding improvement, one worker returned, transport gone |
| PR-06 | Worker already captured from another civilization or city-state | Original owner retained after packing and unpacking |
| PR-07 | Capture by another civilization or city-state | Packed type retained; no duplication; valid return behavior |
| PR-08 | Capture by barbarians | Standard worker, packed improvement lost |
| PR-09 | AI captures packed type, with both candidate priority classes available | Reaches and uses priority 1; priority 2 if no valid reachable priority 1 |
| PR-10 | No eligible AI targets or no safe route | No illegal deployment, no loss or duplication |
| PR-11 | Holy Site and Citadel salvage | Correct payout, worker remains, no territory change; cannot repeat |
| PR-12 | Save/load during construction, in transport and after deployment | State preserved; no duplicates or lost ownership |
| PR-13 | Unit art, icons, stack rules, and compatibility with Advancing Worker | Display and native civilian rules work as intended |
| PR-14 | Mod-added eligible worker class, including save/load during transport | Exact worker type returned after deployment; normal work modifiers respected |
| PR-15 | Mod-added worker transport captured by another civilization or city-state | Captor's ordinary worker or unique worker replacement returned; original owner retained |
| PR-16 | Combat units, ships, or non-mine-building civilians | No pack/salvage control |

## Less Destructive Archaeology

- Excavating an antiquity or hidden antiquity site does not clear forest, jungle or marsh, following the Trading Post precedent. Keep work time and prerequisite techs, and eliminate the production bonus from clearing forest because the forest stays.
- Artifact recovery and a culture reward must preserve the previous improvement; only constructing a landmark intentionally replaces it. Resource removal and native archaeological rewards/diplomacy should still happen once.
- Preserve vegetation in all outcomes, including a landmark. Reference existing models without art alterations unless actual rendering shows a problem.
- The archaeology completion and choice paths both need to be accounted for. AI resolution may happen synchronously before Lua BuildFinished. Do not rely solely on that event to snapshot the old improvement.

### Required game tests

| ID | Scenario | Expected |
| --- | --- | --- |
| LA-01 | Dig on forest, jungle, marsh, flat or hilly terrain | Terrain and features remain, no clearing production |
| LA-02 | Artifact chosen on Academy, Customs House, Manufactory, ordinary improvements | Original improvement remains, site consumed, reward granted once |
| LA-03 | Landmark chosen on existing improvement | Replaced by landmark; features remain |
| LA-04 | Culture reward from hidden antiquity | Existing improvement and features remain; culture granted once |
| LA-05 | Human and AI archaeologists, own/foreign/neutral tiles where allowed | Same preservation behavior; original diplomacy and rewards |
| LA-06 | Save/load before choice and after completion | No duplicated artifacts, missing improvements or stale dig |
| LA-07 | Landmark and dig on forest, jungle and marsh | Native art visible; no unacceptable clipping |
| LA-08 | Both mods enabled, each enabled separately, Advancing Worker active | Independent installation and expected behavior |

## Automated testing scope

The tests verify feature-preservation SQL and transport definitions on minimal in-memory SQLite fixtures, manifest hashes and archive contents, pure Lua decision and persistence logic, and the actual Lua add-in adapters with mocked Civ V callbacks. They do not execute Firaxis's game engine, its DLL, pathfinding or animation code. All game acceptance cases remain **not run** until a compatible installation is used. See each mod README for implementation limitations.
