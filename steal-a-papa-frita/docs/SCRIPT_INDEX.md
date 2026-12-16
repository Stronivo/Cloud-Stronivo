# Indeks skryptów

Opis = pierwszy komentarz pliku. Wygenerowane z kodu.

## `src/server`

| Plik | Opis |
|---|---|
| init.server.luau | Server bootstrap: requires every ModuleScript in Systems, calls init() on all, then start() on all. Systems may depend on each other only after init().  |

## `src/server/Systems`

| Plik | Opis |
|---|---|
| CarryService.luau | Carrying a papa above the head. One carry per player. The carried model is welded to the character; the carry ends when the player reaches their own base  |
| ConveyorService.luau | Conveyors: papas spawn at the start of the belt loop, ride one lap and disappear. Buying (ProximityPrompt) is fully validated on the server; the bought  |
| DailyService.luau | Daily rewards: 7-day cycle. Missing more than DAILY_WINDOW resets the streak.   |
| DataService.luau | Player data persistence: session locking, retry with backoff, UpdateAsync only, staggered autosave, PlayerRemoving + BindToClose flush, schema migrations.  |
| DebugService.luau | STUDIO-ONLY test commands (never active in a published server). Type in chat: /cash 1000000        /speed 5000000        /rebirth  |
| EventService.luau | Random server events every 8-12 min, announced 30 s ahead. Client-side visuals (rain, sky, banner) react to the EventAnnounce remote.  |
| IncomeService.luau | Passive income: every second each delivered papa adds coins to its slot's storage. Offline earnings are granted once on join.  |
| IndexService.luau | Index (collection): completing every papa of a rarity unlocks a one-time reward.   |
| LeaderboardService.luau | Global leaderboards (OrderedDataStore), refreshed every LEADERBOARD_REFRESH seconds and drawn on the three hub boards. Falls back to current-server players when  |
| MapBuilder.luau | Builds the whole map from code into Workspace.PapaMap: one long road (see Shared/Layout). Home at the front (entrance, 8 bases, the shop belt down the  |
| MeshService.luau | Loads the generated 3D character models (Config/Papas assetId) once at server start and stores them, normalised, in ReplicatedStorage.PapaMeshes so that  |
| PlotService.luau | Bases: plot assignment, papa models on slots, Collect pad, laser Lock, base upgrades and colour. Owns the mapping data.papas <-> slot models.  |
| RebirthService.luau | Rebirth: resets coins, Speed, worlds and treadmills for a permanent multiplier. Papas in the base are kept.  |
| SecretService.luau | Secrets: The Forgotten Papa floats in the hidden room under the desert pyramid (free to catch, once per 30 min per player) and the PAPOI! easter-egg button  |
| SpeedService.luau | Speed stat: the treadmill in your own base (server tick, position based), the speed track (gates in order + minimum lap time), speed orbs, WalkSpeed from Speed,  |
| StateService.luau | Pushes ClientState snapshots to the owning client (throttled) and keeps leaderstats in sync. Systems call StateService.markDirty(player) after mutating data.  |
| StealService.luau | Stealing, fully server-side. The owner's data only changes when the thief reaches their own base, so a crash mid-steal can never duplicate or lose a papa.  |
| WildService.luau | Wild Papa families. In every zone along the road a big parent Papa guards its baby. Hold E on the baby to catch it: the parent chases you down the road. Get  |
| WorldService.luau | Zones along the road. There are no portals: you run down the road. This service tells players when they become fast enough to outrun the parents of a zone  |

## `src/server/Map`

| Plik | Opis |
|---|---|
| Base.luau | A player base: a little house with a fenced yard beside the road.   |
| Kit.luau | Architecture kit: palette, materials and small builders shared by every map module, so all buildings speak the same visual language (stone plinth, dark  |
| Landmarks.luau | Hub landmarks in the style of the map concept art: themed world gates (Golden Desert, Volcano Papas, Space Fries, Frozen Fries, Papas City), the Shop, the  |
| Road.luau | The long road: ground, road surface, side cliffs, a themed arch at the start of every zone and the scenery of each zone (farm, desert, candy, ice, mushrooms,  |

## `src/server/Util`

| Plik | Opis |
|---|---|
| Character.luau | Small helpers for reading a player's live character safely.   |
| Live.luau | Live server-wide modifiers (no dependencies, so any system can read them): the active event and per-player temporary boosts.  |
| Notify.luau | Toast messages to clients. kind: "info" \| "good" \| "bad" \| "money" \| "rare"   |
| RateLimiter.luau | Per-player token bucket. Use one limiter per remote: local limiter = RateLimiter.new(5, 1) -- burst 5, refill 1/s  |

## `src/shared`

| Plik | Opis |
|---|---|
| Format.luau | Number formatting: 1.2K / 3.4M / 5.6B / 7.8T, times as m:ss.   |
| Layout.luau | World-space layout shared by the server (MapBuilder) and the client (zone lighting). The map is one long straight road. "s" is the distance along the road: the  |
| PapaModels.luau | Builds a Papa Frita character in the style of the official character sheet: an egg-shaped potato with three green sprouts, big eyes, rosy cheeks, a light-blue  |
| Rarity.luau | Rarity tiers: order, display names, colours and conveyor spawn weights.   |
| Remotes.luau | Single registry of remotes. The server creates them (Remotes.setup()), clients wait for them. Every client->server remote MUST be validated + rate limited on the server.  |
| Signal.luau | Minimal typed signal for in-process events between systems.   |
| Types.luau | Shared data shapes. PlayerData is what DataService persists (JSON-safe only).   |

## `src/shared/Config`

| Plik | Opis |
|---|---|
| Economy.luau | Global tuning numbers and pure formulas (shared so the UI can preview them; the server is the only one that applies them).  |
| Events.luau | Random server events. One runs every MIN..MAX seconds, announced ANNOUNCE seconds ahead.   |
| Growth.luau | Papas grow up in your base. Every Papa arrives as a Baby; the older it gets, the bigger it is and the more cash it makes. Only Babies can be stolen.  |
| Papas.luau | The 25 Papa Frita characters, from the official character sheet ("Collection 25 Papa Fritas"). Visual fields drive PapaModels; economy fields (price, income) are  |
| Sounds.luau | Sound effects are free Creator Store audio. Music is still PLACEHOLDER (0 = silent): add licensed tracks before release. SoundController skips ids of 0.  |
| Treadmills.luau | Treadmill tiers: the treadmill in your base runs at your highest owned tier. speedPerTick is the Speed gained per second while training (server-checked).  |
| Upgrades.luau | Base upgrades. Each upgrade has levels 0..maxLevel; cost(level) is the price to go from `level` to `level + 1`.  |
| Worlds.luau | The zones along the road (Layout.ZONE_ORDER), plus Home (the base area). Wild Papa parents in a zone run at parentSpeed when they chase a thief, so the  |

## `src/client`

| Plik | Opis |
|---|---|
| State.luau | Latest ClientState from the server plus a Changed signal. UI renders from this; it never computes rewards or prices on its own authority.  |
| init.client.luau | Client bootstrap: requires every ModuleScript in Controllers, calls init() then start().   |

## `src/client/Controllers`

| Plik | Opis |
|---|---|
| EffectsController.luau | Client-side juice: spinning speed tokens, pickup bursts with floating text, "NEW PAPA!" / "CAUGHT!" pops, grow-up sparkles and the red chase warning.  |
| EventController.luau | Event visuals: announcement banner, countdown in the HUD, fries rain and a golden sky for VIERNES, sparkle rain for GOLDEN RAIN, blue tint for SPEED RUSH.  |
| HudController.luau | Top bar (coins, speed, $/s, event timer) and the left menu buttons.   |
| IndexController.luau | Index window: 25 cards with 3D previews (ViewportFrame), undiscovered papas shown as dark silhouettes, plus a claim button per completed rarity.  |
| MenuController.luau | Shop (treadmills + base colour), Upgrades, Zones, Rebirth and Daily windows. Every button only sends a request; the server validates and answers via State.  |
| NotifyController.luau | Toasts (bottom centre) and the full-screen PAPOI! easter egg.   |
| PapaAnimator.luau | Procedural idle animations for papas sitting in bases (client-only, so it costs no network). Only papas near the camera animate.  |
| PromptController.luau | World prompts on the client: kiosks with an OpenUI attribute open their window, and "Steal" prompts on your own papas are hidden (the server rejects them anyway).  |
| SoundController.luau | Sound effects and per-zone music. Ids come from Config/Sounds (all PLACEHOLDER = 0 for now); an id of 0 is silently skipped, so the game runs fine without audio.  |
| SpeedFX.luau | Speed feel: wider FOV and a trail as WalkSpeed grows; highlights the next gate on the speed track.  |
| StealController.luau | Stealing UI: "YOU'RE BEING ROBBED!" alert with a beam to the thief, a guide beam to your own base while carrying, and lock / protection timers for your base.  |
| TreadmillController.luau | Treadmill in your own base. Step onto the belt and you start running in place on your own: the character is held on the belt facing forward, the run animation  |
| ZoneController.luau | Per-zone atmosphere: tweens Lighting and switches music when you walk from one zone of the road into the next.  |

## `src/client/UI`

| Plik | Opis |
|---|---|
| Components.luau | Reusable UI building blocks (all code-built, scale-based, phone-friendly).   |
| Theme.luau | Visual vocabulary for every client UI: palette, fonts and animation timings.   |
| Windows.luau | Modal windows: one open at a time, pop-in animation, close button.   |
