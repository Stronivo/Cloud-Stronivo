# KILNBORN

Original open-world adventure for Roblox. Ceramic people, mended with gold, in a
world whose Great Kiln is going out. Own setting, characters, creatures and story;
do not add names, designs or assets from existing films or games.

## Status

Shared data and rules, tested with `lune run tests/shared`:
- `src/shared`: config, world height field, shape specs, items, recipes, skills,
  creature balance, 18 quests, dialogue, choices, progression rules, profile
  repair and session lock (`Util/ProfileData`), ceramic body (`Figure`),
  settlement layout (`Settlements`).

Stage 1, run in a Studio playtest:
- `Net`: remotes from one list, rate limits and argument checks.
- `Profiles`: load, autosave, release and session lock. Checked in Studio only
  with the in-memory store; real DataStores need a published place with API
  access switched on.
- `World`: terrain, eleven sites, wild props, six townspeople (about 4 s).
- `Avatar`: ceramic body, saved look, respawn at the nearest known haven.
- `Vitals`: health, stamina, sprint, air, lava, world edge.

Not written yet: creature AI and combat, taming and mounts, quests, inventory,
crafting and trade, menus and full HUD, weather and audio, Blender meshes.

## Architecture

- One server Script and one LocalScript; everything else is a ModuleScript with
  `init` (wiring) and `start` (loops).
- Server owns all state. Remotes are listed in `src/shared/Remotes.luau`; every
  handler is rate limited and checks its arguments.
- Creatures: the server moves one invisible root per creature; clients build and
  animate the visible model from `Models.luau`.
- Meshes placed at `ReplicatedStorage.Assets.<model>.<part>` replace the plain
  part of the same name.

## Run

    rokit install                  # rojo, lune, selene, stylua
    rojo build -o kilnborn.rbxl    # or: rojo serve
