# KILNBORN

Original open-world adventure for Roblox. Ceramic people, mended with gold, in a
world whose Great Kiln is going out. Own setting, characters, creatures and story;
do not add names, designs or assets from existing films or games.

## Status

Done and tested (`lune run tests/shared`):
- `src/shared`: config, world height field and regions, creature and prop shape
  specs, items, recipes, skills, creature balance, 18 quests in 5 chapters plus
  side and daily quests, dialogue, choices, progression/combat/economy rules.

Not written yet:
- `src/server`: networking, saving (session lock), terrain and settlements,
  avatars and vitals, inventory, creature AI, combat, mounts, quests, events.
- `src/client`: menus, HUD, dialogue, map, camera, flight, lighting, audio.
- `blender/`: meshes built from `src/shared/Models.luau`.

Nothing has been run in Roblox Studio yet.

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

    rojo build -o kilnborn.rbxl    # or: rojo serve
