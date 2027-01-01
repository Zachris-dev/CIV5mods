# Less Destructive Archaeology (v1 alpha)

For existing or newly discovered antiquity sites, excavating does not remove forest, jungle or marsh and does not award forest-clearing production. Work and feature data follow the existing Trading Post precedent without changing excavation work or using new terrain art.

When an archaeologist digs on an existing improvement, the original type, pillage state, age and upgrade progress are recorded before construction. The stock game clears the improvement at dig initiation; the add-in restores it as soon as the start is observed, then retains the native completed-dig marker while a human chooses the outcome. Artifact and culture outcomes restore the old improvement, and a landmark outcome keeps the new landmark. The stock resource removal, artifact/culture award and diplomacy still run exactly once and are never recreated by this mod.

The state machine handles the AI's synchronous choice before BuildFinished, pending human choices, and saved snapshots. Its state is separate from other mods. Preserve and Relocate explicitly invalidates any stale snapshot if it intentionally packs or salvages a building.

## Limits

- The stock DLL temporarily uses the dig marker while a choice is pending, so the previous improvement is not visible during that short interval. No replacement archaeology popup or game DLL is included.
- Improvement type, pillaged state, age and upgrade progress are restored through stock Lua methods. Vanilla Lua does not expose the original improvement builder/gift ownership metadata. Rare special foreign improvements (for example a gifted Feitoria) can therefore lose builder-specific effects when reconstructed. Standard Great Person improvements are the primary use case.
- A dig already in progress before installation, with no prior improvement record, cannot be reconstructed. If a third-party mod destroys or replaces an improvement during a dig without a corresponding native event, interaction may require a compatibility patch. The add-in deliberately avoids restoring an unrelated replacement.
- Actual game choices, visual coexistence of Landmark and vegetation, and save/load behavior require in-game validation. No DLL, game art, or existing UI is replaced.
