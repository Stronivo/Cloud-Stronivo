# STEAL A PAPA FRITA — Visual Development Package

Date: 16 Dec 2026. Scope: visual quality only. Gameplay, data, remotes and mechanics stay as they are.
Method: the live game was inspected in Roblox Studio through MCP (Play mode, screenshots of every area,
scene statistics) and every builder script was read. Screenshots are in `docs/visual-audit/`.

Materials actually available for this analysis:
- The running game (map, bases, characters, UI) and the full source code (Rojo project).
- Two reference images from the owner: the long-road map concept and the "Collection 25 Papa Fritas"
  character sheet (source of truth for the characters).
- **Not available:** gameplay recordings, external screenshots of other games. Anything about other
  games below is about general genre conventions, not their specific designs.
- **Concept art:** image generation was attempted but the connected image service has no credits left
  (53 of 190 needed). No mockups were produced; each target is described in words instead.

---

## 1. Visual analysis of the current game

### Scene facts (measured in Play mode)
| Metric | Value | What it means |
|---|---|---|
| Parts in the map | 6,518 | fine for PC, heavy-ish for low-end mobile |
| Plain blocks / wedges / cylinders / balls | 4,533 / 56 / 921 / 915 | **70% boxes** → "prototype" look |
| MeshParts | 93 (only the Papa characters) | no mesh environment art at all |
| Terrain cells | 0 | no terrain: ground, hills, water are flat parts |
| Top materials | SmoothPlastic 1,739 · Neon 1,037 · Metal 730 · Grass 675 · Wood 489 | 16% of all parts glow |
| Point lights | 302 (0 with shadows) | expensive on mobile, mostly invisible in daylight |
| Distinct colour buckets | 149 | palette is not controlled |
| Client FPS (PC, Studio) | 60 | performance is fine today on PC |

### What already looks good (keep)
- **The Papa Frita characters** (`04-wild-family-city.jpg`, `12-mythic-pedestal.jpg`): 22 mesh models match
  the character sheet closely (egg body, three sprouts, big eyes, rosy cheeks, blue belly band, white gloves,
  green shoes). This is the strongest asset in the game.
- **The giant mascot on the plaza** (`05-plaza-mascot.jpg`): a clear focal point and an instant identity.
- **The long-road structure** with an arch per zone: readable navigation and a strong progression fantasy.
- **The new UI system** (`13-ui-manage.jpg`, `14-ui-collection.jpg`): dark-glass HUD, light cards, section colours.
- **Fry City** (`07-fry-city.jpg`): neon signage, crossroads and cars give the best "place" feeling.
- **Prestige level 4 base** (`11-base-prestige4.jpg`): the tower, crown and spotlights read well.

### What looks unfinished / too basic
1. **Flat world.** Ground is one flat slab per zone, cliffs are stepped grey boxes with a flat green lid
   (`01-home-overview.jpg`). No hills, no slopes, no water surface, no grass detail. This is the #1 reason
   the game reads as a prototype.
2. **Empty space.** Large bare grass areas between the bases and the cliffs, and in every zone outside the props.
3. **Box architecture.** Houses, shops, towers and factories are single boxes with flat planes for windows
   and wedge roofs. No overhangs, frames, trims, bevels or depth.
4. **The shop belt dominates Home** (`03-shop-belt.jpg`): a 21-stud-wide black slab with yellow rails
   down the middle of the road, while the Papas on it are tiny (Baby scale 0.55). The product is smaller
   than the machine that sells it.
5. **Papas on pedestals are too small** to read as "collectible stars" from the path (`02-base.jpg`).
   The pedestals (grey marble cylinders with a yellow neon ring) look generic.
6. **Neon everywhere.** Window strips, rings, trims, lamps and signs all use Neon; with Bloom this flattens
   the hierarchy (nothing is special when everything glows).
7. **Legacy Sparkles** on golden Papas: big old-style stars that cover the character (`04-wild-family-city.jpg`).
8. **Default sky and no clouds**; the horizon is flat haze.
9. **Repetition.** Same fence, same lamp, same voxel tree everywhere; same 300-stud straight segment per zone.
10. **Signs** are dark boards with text; no shaped signage, icons or 3D lettering.

### What looks outdated compared with successful Roblox games of 2026
- SmoothPlastic boxes without bevels or material detail.
- Floating text billboards with heavy strokes over every Papa (many overlapping tags along the belt).
- Emoji used as UI icons (render differently per platform).
- Default ProximityPrompt look.

### What must remain unchanged
- Character identity (shape, colours, face, sprouts, belly band, gloves, shoes; chubby proportions).
- Gameplay layout: straight road width (44), flat meadow |x| < 62 where chases happen, base footprint
  (96×72) and all functional parts (`PlotRefs`: slots, collect, lock, lasers, treadmill, doors, NameSign).
- Script-referenced names (see `docs/DEPENDENCIES.md`): `PapaMap`, `Papas`, `Plots/PlotN`, `TrainingRoom`,
  `NameSign`, `Accent`, `Laser`, `Door`, attributes `OpenUI`, `TeleportTo`, tags `Spin`/`Pulse`.

### Biggest visual wins (ordered by impact per effort)
1. Lighting + clouds + atmosphere preset (1 file, huge mood change).
2. Terrain ground with grass decoration, sculpted hills and rock cliffs, real water (removes the prototype look).
3. Bigger, premium Papa display (stands + display scale) and a slimmer, nicer shop belt.
4. Neon/light budget (fewer glowing parts, fewer lights) → clearer hierarchy and better mobile performance.
5. Mesh-based architecture kit for bases and zone landmarks.

---

## 2. Complete visual improvement plan (pillars)

| Pillar | Goal | Measurable target |
|---|---|---|
| World form | Sculpted terrain, depth layers, no flat voids | Terrain under 100% of walkable ground, 0 grey box cliffs |
| Architecture | Every building has a silhouette, trims, frames, a roof with overhang | ≥ 50% of environment volume from MeshParts / beveled kits |
| Palette | One controlled palette per zone + shared neutrals | ≤ 40 colour buckets in the scene |
| Light hierarchy | Glow only for interaction and focal points | Neon parts ≤ 250, PointLights ≤ 60 |
| Character showcase | Papas are the brightest, largest-read objects in a base | Papa on pedestal ≥ 4 studs tall at Baby stage |
| UI | Custom icon set, custom prompts, consistent components | 0 emoji icons, custom ProximityPrompt style |
| Feedback | Every action has motion + sound | spawn, catch, steal, collect, upgrade all have VFX |
| Performance | Mobile-safe | ≤ 7,000 parts, 45+ FPS on a mid phone in the Device Simulator |

---

## 3. New map design direction

Keep the long straight road and zone order; change **form, depth and identity** around it.

**Layers (from road outwards), applied to every zone:**
1. Road (44 studs, unchanged), curbs, centre line.
2. Meadow (|x| 22–62, flat, chase area): terrain surface at y = 0, short grass, small flowers only.
3. Mid-ground (|x| 62–150): zone props, buildings, landmark, terrain gently rising 0 → 12 studs.
4. Back-ground (|x| 150–230): terrain hills/cliffs rising to 40–80 studs, trees on top, waterfalls.
5. Skyline: cloud layer, distant SLIM-rendered silhouettes (volcano, city towers) visible from Home.

**Hero landmark per zone** (one memorable silhouette, visible from the previous zone):
| Zone | Hero landmark | Palette (base / accent) |
|---|---|---|
| Home | giant mascot fountain + PAPA FRITA gate | warm cream / gold |
| Fry Valley | big red barn with a windmill on a hill, stream with stone bridge | fresh green / barn red |
| Fry City | "Fry Tower" skyscraper with a rotating giant fry box on top | slate blue / neon gold |
| Golden Desert | carved potato-head mesa + pyramid | sand / terracotta |
| Candy Land | giant swirl lollipop arch over the road | pink / mint |
| Frozen Fries | ice castle silhouette behind the tunnel | ice blue / white |
| Glow Mushrooms | one giant 60-stud mushroom tree | violet / cyan glow |
| Wild Jungle | stone temple ruin with vines | deep green / mossy stone |
| Lava Empire | the volcano + one huge golden Papa statue | basalt / lava orange |

**Transitions** stay as now (blend strip, tunnel, canyon) but get terrain shaping: hills close in around
each arch to frame it like a gate.

---

## 4. Building and base designs

### Base v2 (keeps the same footprint, functional parts and names)
- **Ground:** terrain Grass inside the fence, cobblestone path (terrain `Pavement` slot or parts with
  `Cobblestone`), stepping stones to the treadmill and collect pad.
- **Fence:** beveled wooden posts (MeshPart or 3-part post with cap), white pickets in two layers,
  lanterns on every 3rd post instead of glowing cubes.
- **House:** cottage mesh kit — walls with timber frame trim, window frames with sills and shutters,
  a roof with 1.5-stud overhang and ridge cap, chimney with smoke, porch with steps and a bench.
  Wall colour from the existing per-plot palette; trims in the owner's base colour (`Accent` role).
- **Display terrace:** replace the two flat rows of cylinders with a curved, two-step stone terrace:
  - pedestal = 3-part stand (stone base, brass ring, marble top), rarity ring as a thin neon rim only;
  - small rarity banner on a pole behind each occupied stand (colour of the rarity, icon);
  - Papa display scale: visual multiplier ×1.8 on pedestals so a Baby reads at ~4 studs (see §9.4).
- **Gate arch:** carved wooden arch with a signboard shaped like a fry box, owner name in 3D-looking text
  (SurfaceGui with gradient + stroke), crown on top as now.
- **Prestige:** keep the 4 levels; give each a short reveal (particles + light sweep, §8).

### Home buildings
- **Shop:** fry-stand storefront with a giant fry box on the roof, striped awning, counter with menu board.
- **Rebirth temple:** keep the purple identity; add columns with capitals, steps, a glowing portal ring.
- **Collection (Papas City):** museum facade with framed posters of Papas (Decals from the character sheet).
- **Leaderboards:** podium (gold/silver/bronze blocks) with the three boards on a curved wall.
- **Shop belt v2:** see §9.5 (narrower, rollers, glass guards, overhead gantry).

---

## 5. Character presentation improvements (identity preserved)

Never change the mesh, colours or face. Improve only how the Papas are shown:
1. **Size on display:** ×1.8 visual scale on pedestals and the shop belt (Baby ≈ 4 studs, Adult ≈ 7 studs).
2. **Materials:** keep mesh textures. Add a rim outline (`Highlight`, `FillTransparency 1`,
   `OutlineTransparency 0.6`, rarity colour) only on the **one Papa the player is looking at / nearest**
   (client-side). Roblox renders at most 31 Highlights at once, so never one per Papa.
3. **Rarity language** (already started): Common none, Uncommon twinkles, Rare sparkle + light,
   Epic aura, Legendary gold rays, Mythic light pillar, Secret rainbow pillar. Replace the legacy
   `Sparkles` object on golden Papas with a gold `ParticleEmitter` (§9.6).
4. **Tags:** one compact billboard per Papa (name + rarity pill + income), shown within 25 studs,
   `AlwaysOnTop = false`; stored cash only on your own Papas.
5. **Collection:** keep the 3D cards; add a slow turntable rotation on hover and a "NEW" ribbon.

---

## 6. UI/UX redesign plan (keeps every action)

| Element | Now | Target |
|---|---|---|
| Icons | emoji | uploaded 128×128 PNG icon set (flat, 2-tone, white outline), one per section + currencies |
| HUD pills | good | add icon images, small "+N" fly-up on change |
| Side menu | good | icon images; selected state; badge counts |
| ProximityPrompts | default Roblox | custom style: dark-glass pill, key cap, radial hold ring in section colour |
| Notifications | good | icon per kind, slide-in from right |
| Rarity indicator | text/colour | shared `RarityPill` component (colour + icon gem) used in cards, tags, toasts |
| Inventory | Manage window per Papa | add "My Papas" list tab (sort by income / rarity, quick sell) |
| Progress | bars in Rebirth/Daily | add zone progress (caught X/Y per zone) in the Zones window |

---

## 7. Lighting and material recommendations (exact values)

`MapBuilder.init` (server) — global preset:
```lua
Lighting.Technology = Enum.Technology.Future            -- already set by default.project.json
Lighting.Brightness = 2.4
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
Lighting.ExposureCompensation = 0.15
Lighting.GeographicLatitude = 35
Lighting.ShadowSoftness = 0.2
-- Atmosphere
atmosphere.Density = 0.3; atmosphere.Offset = 0.25; atmosphere.Haze = 1.4; atmosphere.Glare = 0.35
atmosphere.Color = Color3.fromRGB(199, 215, 235); atmosphere.Decay = Color3.fromRGB(106, 112, 125)
-- Post
MapBloomEffect: Intensity 0.25, Size 18, Threshold 2.0
MapColorCorrectionEffect: Saturation 0.12, Contrast 0.08, Brightness 0
MapSunRaysEffect: Intensity 0.04, Spread 0.5
-- Clouds (no asset needed)
local clouds = Instance.new("Clouds"); clouds.Cover = 0.55; clouds.Density = 0.65
clouds.Color = Color3.fromRGB(255, 250, 245); clouds.Parent = workspace.Terrain
```
Per zone (`Config/Worlds` already has ambient/fog/tint): keep, and add `clockTime` between 13 and 17 for
every daylight zone so shadows stay long and warm; never below 16 for Mushroom/Lava (readability).

**Materials:**
- Terrain: `Grass` (with `Terrain.Decoration = true` for animated grass blades), `Rock`, `Sandstone`,
  `Snow`, `Glacier`, `Basalt`, `Ground`, `Mud`, `Water`. Per-zone tints with `Terrain:SetMaterialSlot`
  (e.g. candy grass = pink tint, mushroom grass = violet tint) instead of new parts.
- Parts: replace `SmoothPlastic` on buildings with `Plaster`, `Brick`, `WoodPlanks`, `Slate`, `Concrete`;
  keep `SmoothPlastic` only for candy/toy props.
- Neon: only for interaction (collect pad, rarity rims, gate lights, signs). Windows → `Glass` with a dim
  warm colour and one `SurfaceLight` per building, not per window.
- Light budget: lamps keep a `PointLight` only in Home and at zone arches (every second lamp elsewhere has
  a Neon head only); mushrooms: lights only on the 5 large ones; papa rarity lights only Epic+.

---

## 8. Animation and visual effect recommendations

| Moment | Effect (client-side) | Cost |
|---|---|---|
| Papa spawns on the belt | white poof (12 particles) + scale 0 → 1 tween over 0.25 s | tiny |
| Catch a wild baby | lasso-like swirl ring at the baby + camera FOV kick 70 → 74 → 70 | tiny |
| Parent starts chasing | red "!" pop (exists), dust trail emitter on the parent while running | small |
| Steal start / alarm | red pulse on the owner's fence lasers path + siren sound (exists) | small |
| Collect cash | coins fly from each slot to the pad (8 coin parts, 0.5 s Bezier) + "+$X" | small |
| Upgrade / prestige | light sweep over the base, 30 confetti particles, new parts scale 0 → 1 | small |
| Rarity celebration | NEW DISCOVERY card (exists); add screen-edge shimmer for Legendary+ | tiny |
| Papa idle | keep procedural idle; add squash & stretch (scale 1.0 ↔ 1.04/0.97 Y) on bob | tiny |
| Ambient | falling leaves (Valley), steam (City vents), snow (Frozen), embers (Lava), spores (Mushroom): one emitter per zone attached to the camera's area, Rate ≤ 15 | small |

Avoid: full-screen particles, more than 1 Smoke per factory, any effect on every Papa below Rare.

---

## 9. Roblox Studio implementation instructions

The game is built from code (`steal-a-papa-frita/src`, synced with Rojo). Every change below is made in
those Luau files, never by hand in Studio (hand edits are lost when the map rebuilds).

### 9.1 Lighting preset + clouds
- **What/why:** global look; currently flat sky, doubled glare removed in P0.
- **Where:** `src/server/Systems/MapBuilder.luau`, end of `MapBuilder.init`.
- **Objects:** existing `MapBloomEffect`, `MapSunRaysEffect`, `MapColorCorrectionEffect`, `Atmosphere`;
  new `Clouds` under `workspace.Terrain`.
- **Properties:** §7.
- **Test:** Play → screenshot Home, City, Lava; Output clean; FPS unchanged (Clouds are GPU-cheap).

### 9.2 Terrain ground, hills and water
- **What/why:** replaces flat slabs and box cliffs — the single biggest visual upgrade.
- **Where:** new module `src/server/Map/Landscape.luau`, called from `MapBuilder.buildZones/buildHome`
  instead of `Road.ground` (ground slab) and `Road.cliffs`.
- **Rules:** walkable surface stays exactly at y = 0 for |x| ≤ 62 (chase AI uses a fixed Y); road and curbs
  stay Parts on top. Terrain only for meadow, mid-ground, hills, water.
- **Code (starting point; shapes are tuned in Studio after the first pass):**
```lua
--!strict
-- Landscape: terrain ground, rolling hills and water for one zone (s0..s1).
local Layout = require(game:GetService("ReplicatedStorage").Shared.Layout)
local Landscape = {}
local terrain = workspace.Terrain

function Landscape.zone(s0: number, s1: number, ground: Enum.Material, hill: Enum.Material, seed: number)
	local length = s1 - s0
	local midZ = -(s0 + s1) / 2
	-- flat walkable ground, top at y = 0 (4 studs thick)
	terrain:FillBlock(CFrame.new(0, -2, midZ), Vector3.new(Layout.HALF_WIDTH * 2, 4, length), ground)
	-- rolling hills on both sides, rising towards the map edge
	local random = Random.new(seed)
	for side = -1, 1, 2 do
		local s = s0
		while s < s1 do
			local x = side * random:NextNumber(150, 200)
			local r = random:NextNumber(28, 48)
			terrain:FillBall(Vector3.new(x, r * 0.35, -s), r, hill)
			s += random:NextNumber(30, 50)
		end
		-- back wall of the valley
		terrain:FillWedge(
			CFrame.new(side * (Layout.HALF_WIDTH + 30), 25, midZ) * CFrame.Angles(0, side > 0 and math.pi or 0, 0),
			Vector3.new(length, 50, 60),
			Enum.Material.Rock
		)
		task.wait() -- terrain writes are heavy: yield between chunks
	end
end

function Landscape.water(center: Vector3, size: Vector3)
	terrain:FillBlock(CFrame.new(center), size, Enum.Material.Water)
end

return Landscape
```
  Then `workspace.Terrain.Decoration = true` (animated grass). Per-zone tint: `Terrain:SetMaterialSlot`
  (one slot per zone, see best-practices note in §7).
- **Test:** Play, walk the road and the meadow edge in every zone; run the chase test (Valley escape /
  Desert catch) to confirm the meadow is flat; Output clean; client FPS in the Device Simulator.

### 9.3 Light and neon budget
- **Where:** `Landmarks.lamp` (light only when a new `withLight` argument is true), `Road.lampRow`
  (pass `withLight = (i % 2 == 0)` outside Home), `Road.mushroom` (light only when `scale > 1.5`),
  `Biomes.tower` window bands → `Glass` + one `SurfaceLight`, `PapaModels.addRarityEffects` (light only Epic+).
- **Target:** PointLights ≤ 60, Neon ≤ 250 (measure with the stats script used in the audit).

### 9.4 Papa display scale
- **Where:** `PlotService.slotCFrame/renderSlot` and `ConveyorService.spawn`: multiply the build scale by a
  new `Config/Growth.DISPLAY_SCALE = 1.8` (visual only; Growth stage ratios and gameplay unchanged).
  Wild babies/parents keep their current scale (chase distances depend on it).
- **Test:** pedestals and belt in Play; Manage window and stealing prompts still reach (prompt distance 10).

### 9.5 Shop belt v2
- **Where:** `MapBuilder.buildConveyor`.
- **Change:** belt width 9 → 6, lanes ±6 → ±4.5, dark `Rubber` belt with a scrolling `Texture`
  (client: `OffsetStudsV += dt * Economy.CONVEYOR_SPEED`), side frames `Metal` grey with small round
  roller cylinders every 4 studs, rails `Metal` gold (not Neon), glass guards 1.2 studs high,
  an overhead gantry every 80 studs with a "FRESH PAPAS" screen. `ConveyorService` points stay the same.

### 9.6 Replace legacy Sparkles on golden Papas
- **Where:** `src/shared/PapaModels.luau`, end of `PapaModels.build`.
```lua
if golden then
	local shimmer = Instance.new("ParticleEmitter")
	shimmer.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	shimmer.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90))
	shimmer.LightEmission = 1
	shimmer.Size = NumberSequence.new(0.35 * ctx.s, 0)
	shimmer.Lifetime = NumberRange.new(0.6, 1)
	shimmer.Rate = 5
	shimmer.Speed = NumberRange.new(0.5, 1)
	shimmer.SpreadAngle = Vector2.new(180, 180)
	shimmer.Parent = ctx.root
end
```
  (Remove the `Sparkles` instance; `PlotService.setHidden` already toggles ParticleEmitters.)

### 9.7 Custom ProximityPrompt style
- **Where:** new `src/client/Controllers/PromptStyleController.luau`; set `prompt.Style = Enum.ProximityPromptStyle.Custom`
  on the server where prompts are created, and draw the UI on `ProximityPromptService.PromptShown`
  (dark-glass pill, key cap, `PromptButtonHoldBegan` → radial ring tween). Keeps every prompt's action.
- **Test:** buy on the belt, catch, steal (2 players), Manage, kiosks, lock — on keyboard and touch.

### 9.8 Icon set
- Upload a consistent PNG icon set (Studio Asset Manager or the MCP `upload_image` tool) and store the ids
  in `src/client/UI/Icons.luau`; `Components.icon` switches from a TextLabel glyph to an `ImageLabel`.

### 9.9 Mesh architecture kit
- Source: Creator Store kits (search with MCP `search_asset`, verified creators, free), or custom Blender
  meshes imported via the `rbx-import-asset` skill, or `generate_mesh` for small props (barrels, crates,
  fry boxes). Store them in `ServerStorage/Kit` (Rojo `.rbxm`) and clone in the builders.
- Group static props in Models and set `LevelOfDetail = SLIM` once the place is published with Team Create
  (beta) so distant zones stay visible cheaply.

---

## 10. Optimized scripts and code
Ready-to-use code is in §9.2 (Landscape), §9.6 (golden shimmer) and §7 (lighting/clouds). Other changes
are parameter edits in existing builders (listed per item). All of them keep script-visible names,
attributes and tags unchanged.

---

## 11. Before → after (most important changes)

| Area | Before (now) | After |
|---|---|---|
| Ground | one flat green slab per zone, grey box cliffs | sculpted terrain, animated grass, hills rising to rocky cliffs, real water |
| Sky | default, flat haze | dynamic clouds, warm low sun, soft long shadows |
| Home road | 21-stud black belt dominates, tiny Papas | slim belt with rollers and gantries, Papas ×1.8 and clearly the stars |
| Bases | box house, cylinder pedestals with yellow rings | cottage with trims/overhangs, curved display terrace, rarity banners, lanterns |
| Glow | 1,037 neon parts, 302 lights | ≤ 250 neon (interaction only), ≤ 60 lights: clear hierarchy |
| Golden Papas | legacy Sparkles covering the face | fine gold shimmer, face visible |
| Prompts / icons | default prompt, emoji icons | custom glass prompts, consistent icon set |
| Zones | props on a flat plane | one hero landmark per zone, framed by terrain at each arch |

---

## 12. Prioritized development roadmap

| # | Phase | Contents | Effort | Risk |
|---|---|---|---|---|
| V1 | Mood + hierarchy | §7 lighting/clouds, §9.3 light/neon budget, §9.6 golden shimmer | 0.5 day | low |
| V2 | Terrain world | §9.2 terrain ground/hills/water for Home + all zones; keep meadow flat | 2 days | medium (verify chase) |
| V3 | Stars of the show | §9.4 display scale, pedestal terrace, §9.5 belt v2 | 1 day | low |
| V4 | Architecture | §9.9 mesh kit for base houses, Home buildings, zone hero landmarks | 3–5 days | medium (asset sourcing) |
| V5 | UI polish | §9.7 custom prompts, §9.8 icon set, rarity pill, My Papas tab | 2 days | low |
| V6 | Feedback & ambience | §8 effects, ambient emitters per zone | 1–2 days | low |
| V7 | Performance & devices | SLIM (after publishing + Team Create), Device Simulator pass on phone/tablet | 1 day | low |

Prerequisite still open from P0: private publishing (needed for SLIM, DataStore and leaderboards).
