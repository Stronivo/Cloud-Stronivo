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
- `World`: terrain, sites, wild props, six townspeople.
- `Avatar`: ceramic body, saved look, respawn at the nearest known haven.
- `Vitals`: health, stamina, sprint, air, lava, world edge.

Stage 2, run in a Studio playtest:
- `Creatures`: 78 wild creatures counted by day, with idle, wander, search, chase, attack, flee
  and return states, pack alerts, drops and xp. Clients draw and animate them.
- `Combat`: melee, bow, dodge, block. Reach, cooldown, stamina, ammunition and
  damage are decided on the server.
  Against a burrhog, a block cut each hit from 8 to 3 and four timed dodges
  avoided four hits.
- Bosses draw a warning ring before every hit. The Slag Matron was fought in a
  playtest but not to the end; the Warden and both second phases are untested.
- Controls: left click strike, R bow, Q dodge, F block, Shift sprint.
  Gamepad keys are bound but untested; touch is covered below.

Stage 3, run in a Studio playtest:
- Taming: walk up holding the right treat and the animal settles and waits.
  Three treats (E) win it over. Kilnram, Vellwing and Brinewick were tamed; the
  Goldwing, which appears only at night, was not.
- Riding (H calls and dismounts, G picks another mount, Shift goes faster):
  Kilnram 24 / 40 studs/s, Vellwing in the air 38 / 61, Brinewick up to 47 under
  water. Space climbs, C descends. A tired flier can only glide down.
- The server owns bonds, mount stamina and speed limits. Anyone moving too fast
  for three seconds in a row is put back; shorter bursts are not caught.
- Two players riding together, touch and gamepad riding are untested.

Stage 4, run in a Studio playtest:
- `Journey` (server) with `Util/Journal` (rules): 18 quests, tracking, rewards,
  reputation, dailies that return each UTC day. `Talk`: conversations, offers,
  hand-ins and the two story choices. `Satchel`: gathering, crafting, trade,
  equipment, food and mending.
- Played with real keys and clicks: "Still Warm" (gather, walk, reward), crafting
  arrows, "A Letter for Nobody", the council choice, the final door with one
  answer locked by trust, buying, selling, wearing a charm, healing.
  Kills, one visit and earlier chapters were filled in by a test hook, so the
  campaign has not been walked from start to finish in Studio. The tests run it
  as plain data, all 16 story and side quests.
- Keys: E talk and gather, B pack, J journal, X or B on a pad closes a panel.
- Gathering: reeds, slag, salt fans, glass and pots rest 90 s per player.
- Gamepad use of the panels is untested.

Map rework, run in a Studio playtest:
- `WorldDef` holds the layout: volcano with four lava rivers, green tablelands cut
  by rivers, 20 sea islets, 15 floating isles, four rope bridges, a raft village
  by Hullhaven and a grove of light trees. `Scenery` builds what a height field
  cannot: isles, falls, bridges, rafts, mist and the plume.
- The jungle has giant trees with hanging vines, ferns, broad leaves and
  terrain grass. Leaves never block movement.
- All four bridges, the rafts and both shore links were walked end to end, and
  all 15 isles are solid ground. Nobody has flown a mount to an isle yet.
- 35,000 instances, built in about 6 s, 60 fps on the development PC. Phones and
  weaker machines have not been measured.
- `lune run tools/topmap out.csv` samples the layout for a preview without Studio.

Blender models, run in a Studio playtest:
- All plants, trees, rocks, crystals and the 14 creatures are meshes made by the
  scripts in `blender/`: 45 models at that stage. Bridges are still built from
  parts.
- The mesh data is packed into `src/meshes` and travels inside the place file.
  `Meshes` (server) unpacks it when the server starts, so nothing is uploaded to
  a Roblox account. If a model cannot be read, the plain shapes are used.
- Before publishing, the experience needs "Allow Mesh / Image APIs" switched on
  in Experience Settings > Security. This has not been tried in a published place.
- Trunks and rocks are solid and follow the visible shape; leaves, ferns and
  reeds never block movement. Leaves carry colours only, no textures.
- Checked in play: walking into trunks, gathering reeds, all four bridges, hitting
  the Slag Matron, taming and flying a Vellwing.
- The World folder went from 35,000 to 12,200 instances. A server is ready about
  8 s after it starts. 60 fps on the development PC in five places, but
  the first 8 s or so after joining stutter (13 to 50 fps), which the loading screen
  now covers. About 3.2 GB of memory in Studio. Phones and weaker machines have
  not been measured and will probably need lighter models.

Look and front door, run in a Studio playtest:
- `blender/textures.py` paints every surface; clients unpack them on arrival
  (`Surfaces`), again without uploads. `blender/buildings.py` makes the towns,
  `blender/arms.py` the weapons. People are white porcelain painted in one colour,
  with a vase lip at the neck, lidded shoulders and gold where they were mended.
  62 models in all.
- `Falls` runs the waterfalls down the cliffs. Fires are particles (`Scenery.fire`).
- `Menu`: painted loading screen, then a live view of the island. It opens once
  the view has stopped changing, about 27 s after pressing Play in Studio, 25 s
  at most after the world is ready. `Creator` shapes the clay and saves the look.
  The character spawns only when the client sends "Enter".
- Begin, Continue, Shape your clay, Surprise me and Back were all clicked. The
  creator has not been tried on a gamepad.
- `Pads` draws the touch buttons. In Studio's iPhone 13 simulator strike, block,
  sprint, the satchel and "Begin" were tapped; the creator and a conversation were
  only opened to see that they fit. Bow, dodge and the riding buttons were not tapped. No real phone has run the game, so its speed
  and memory there are unknown.
- 59 to 60 fps in five places on the development PC, 1.5 to 1.75 million triangles
  in view.

Sky, sound, map and settings, run in a Studio playtest:
- `Util/Sky` is a pure clock: hour, weather and eruptions follow from the server's
  start time, so every client agrees without traffic. A day lasts 16 minutes.
- `Skies` (server) drops cinders near players within 620 studs of the crater
  during an eruption, never inside a settlement. `Heavens`, `Weather` and
  `Volcano` (client) draw it: light by the hour, rain, mist, lightning, fireflies,
  lava bombs, ash.
- `Sound` and `Sounds`: ambient beds, fires and falls, footsteps, fights, music by
  hour. The clips are public Creator Store audio, listed with ids in `Sound.luau`.
  In a playtest the world and music buses both carried a signal; the balance has
  not been judged by ear.
- `Chart` (M): the map is rendered in Blender from the game's own height field
  (`tools/chart.luau`, `blender/chart.py`), so markers sit where things are.
  Regions are named once visited. Drag, wheel or "Closer" to look nearer.
- `Options` (K, main menu, map): music, sounds, camera shake. The server checks
  and keeps them; out-of-range and wrongly typed values were refused in play.
- 57 to 60 fps in four of five places during a storm, 59 next to an erupting
  volcano. Hearthloom measured 48 right after joining, while things still loaded.
- In the iPhone 13 simulator the new buttons fit and the map opened by tapping.
  Settings were not tried there, and no gamepad has been.

Not written yet: full HUD. The plan for the whole game is in
`docs/GAME-DESIGN.md`.

The Waiting Yard and groups of up to four, run in a Studio playtest:
- One place, two jobs (`Place`): a public server is the Waiting Yard, a reserved
  server is one group's island. `Lobby` builds the yard and runs its four squares;
  the rules are in `Util/Waiting`: 30 s from the first person in, 3 s once four
  stand there, whoever steps out loses the seat.
- A group travels with one `TeleportAsync` and a `ReservedServerId`. Profiles are
  saved and released first. **Teleporting itself has not been run**: it needs a
  published place. In Studio the group moves to the island on the same server.
- Two real clients were run together: joining, leaving and rejoining a square,
  travelling, and sharing a kill. Four and five people were only run as rules.
- `workspace.StartOnIsland = true` in Studio skips the yard.

The campaign was played from start to finish by a script through the game's own
remotes (talking, gathering, crafting, taming, fighting; only long walks were
jumps): 12 of 12 main quests, level 10, both bosses beaten in a fight.
That was before chapter 4 joined the main line. Skills (L), the field book (N) and
bonds are pages of the satchel. Spending a skill point has not been tried in play.

Flight and Osier's Line, run in a Studio playtest:
- The rules are in `Util/Riding` (momentum, turn rate, bonds) and `WorldDef.Drafts`;
  the rider's client steers, the server owns stamina, trust, rolls and limits.
- A script flew all eight rings with real controls in 18.7 s (gold is 25 s). A dive
  went from 62 to 84 studs/s. Landing, a draft, and being caught in a fall at bond 5
  were each tried. The roll was pressed, but not against an attack.
- `tools/course` looks for clear air when the rings are moved.

Chapter 4, "The Small One", run in a Studio playtest:
- `Company` walks Nib home, `Util/Warmth` holds the numbers, `Hearth` the evenings
  at the Cooling Bed (`shared/Evenings`, nine of them; one was heard in play).
- A script walked it from Pell's words to the fire at home, in two sessions: the
  wrong snailhouses, the ambush, freezing and starting again, carrying, the talk.
- The rainy night belongs to whoever is on the walk; others keep the shared sky.
- Nib's voice and crying were not judged by ear.
- `tools/trail` finds ground for the fires.

59 to 60 fps in five places and in flight on the development PC, about 4.1 GB in
Studio.

Light models for phones, run in Studio's iPhone 13 simulator (not on a real phone):
- `blender/lite.py` makes a twin of every model with about a fifth of the triangles
  in the same box (`src/lite`). `lune run tools/weights` lists the full ones.
- `Quality` decides: light on touch screens, and on a machine that stays under 28 fps
  for 20 s once loading is over. Settings > Picture sets Automatic, Full or Light.
- `Detail` swaps the meshes; on a strong machine only those far away. Light textures
  are half size and colour only, with no shadows, less rain and a shorter reach for
  wild plants.
- Triangles at four places, full then light: 1671k/722k, 1263k/434k, 1325k/379k,
  2668k/947k. On the PC the frame rate stayed the same as before (50 and 46 fps with
  two more Roblox windows open), and a server takes about 6 s longer to get ready.
- A mesh never drawn before leaves a hole for a moment, so the light ones are shown
  tiny first; in the simulator that took 20 to 27 s after the island was ready.
- Scripts may not switch terrain grass off, so it stays.

## Architecture

- One server Script and one LocalScript; everything else is a ModuleScript with
  `init` (wiring) and `start` (loops).
- Server owns all state. Remotes are listed in `src/shared/Remotes.luau`; every
  handler is rate limited and checks its arguments.
- Creatures: the server moves one invisible root per creature; clients build and
  animate the visible model from `Models.luau`.
- Meshes appear at `ReplicatedStorage.Assets.<model>.<part>` and replace the plain
  part of the same name. `Models.luau` still sets hinges and movement, so a
  creature's pieces must keep their names; `tests/shared` checks this.
- After changing `blender/*.py`, rebuild the models by name (no names: all):
  `blender -b --factory-startup -P blender/build.py -- mossoak_1 --look out.jpg`

## Run

    rokit install                  # rojo, lune, selene, stylua
    rojo build -o kilnborn.rbxl    # or: rojo serve
