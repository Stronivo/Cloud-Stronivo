# Changelog

## 16.12.2026 — fix: "NEW PAPA!" / "CAUGHT!" stayed on screen

- `EffectsController.pop` faded only the text fill; the thick dark outline (UIStroke) stayed fully
  visible, so the word remained on screen. Now the outline fades too, the label is hidden after the
  fade, and a newer pop cancels an older fade (token instead of comparing the text).
- Tested in Studio: wild baby delivered → "NEW PAPA!" visible, 2.5 s later hidden (text and outline
  transparency 1). Output clean.

## 16.12.2026 — P0 / Phase 2: template cleanup and golden storage cap

- **Task 3:** `MapBuilder.init` now removes what the Baseplate template ships next to the map: the
  `Workspace.SpawnLocation` at the origin (on the entrance road) and the template `Bloom`, `SunRays` and
  `DepthOfField` (they doubled the map's bloom and glare). Kept: `Sky`, `Atmosphere` and the map's own
  `Map...` effects; `ZoneTint` / `EventTint` are created later by the client. Done in code at startup so it
  also works on every fresh Baseplate the project is synced into.
- **Task 4:** slot storage cap moved to `Economy.slotStorageCap` and now includes the golden multiplier:
  golden Papas store 4 h like everyone else (was about 2 h). Event multipliers still do not raise the cap.
- Tested in Studio: Lighting = Atmosphere, Sky, MapBloom, MapSunRays, MapColorCorrection, ZoneTint,
  EventTint; one spawn (HubSpawn), player placed in their base; visuals unchanged except no doubled glare.
  Cap formula = 4.00 h for normal and golden Papas at every growth stage and with rebirths; live accrual
  golden +12K/s vs normal +6K/s. Output clean.

## 16.12.2026 — P0 / Phase 1 task 2: carry timeouts and disconnect safety

- **Wild baby timeout** (300 s without reaching the base): the baby now runs back to its parent's spot
  (same path as being caught) instead of being delivered. Toast: "Too slow! The baby got tired…".
- **Stolen Papa timeout**: `Economy.STOLEN_CARRY_TIMEOUT = 75` s; then the Papa returns to its owner
  (existing return branch of `StealService.finishSteal`), thief gets "Too slow!".
- **No free/duplicated Papas on leave, crash or autosave**: a caught wild baby is flagged
  `unconfirmed` until delivered; `DataService.save` leaves such Papas out of the saved copy
  (in-memory data untouched). Bought Papas (already paid) and stolen Papas (owner data changes only on
  delivery) were already safe and are unchanged.
- Tested in Studio: death while carrying a wild baby → baby back at its spawn, nothing in base;
  full 300 s timeout (chase ended at 150 s) → baby back at its spawn, nothing in base, toast shown;
  normal delivery still works (Papa in base, Manage prompt enabled). Output clean.

## 16.12.2026 — P0 / Phase 1 task 1: Papa management in the base

- Owner-only **Manage** prompt on every Papa in your base opens the Manage window: 3D preview,
  rarity, growth stage, income, stored cash, **SELL**, **RELEASE** and a 20-slot grid to **move/swap**.
- Sell price (`Economy.sellValue`, shared by server and UI): 30% of the shop price (at least 30 s of
  income) × 1 / 1.5 / 2 for Baby / Teen / Adult × 2 if golden, plus the slot's stored cash.
  Release: free, stored cash still paid out. Both ask for confirmation (`UI/Confirm`).
- Server (`PlotService.onManage`, remote `ManagePapa`): rate-limited; integer slot checks; only your own
  Papa; refuses while the slot is pending (being carried home) or hidden (being stolen); move only into
  unlocked slots; swap re-renders both pedestals. Collection (index) keeps sold/released Papas.
- Tested in Studio: swap 1↔2, move to an empty slot, sell (+$606K = price + live stored cash), cancel,
  release, refusal while carrying a freshly caught baby, refusal for locked slot, bad inputs ignored.

## 16.12.2026 — etap 7: muzyka i dźwięki stref

- Muzyka w każdej strefie (`Config/Sounds.Music`): Home „Little Toys”, Fry Valley „Snappy Clappy”, Fry City
  „Funk Song Groove City Nights”, Desert „Way Out West”, Candy „Xylocomic”, Frozen „Brittle Winter Air”,
  Mushroom „Whispering Winds”, Jungle „Zikhulindele”, Lava Empire „War Drums Of The North”, event Viernes
  „Showtime”. Darmowe nagrania z Creator Store (APM Music, DistroKid), licencjonowane do gier Roblox.
- Dźwięki otoczenia pod muzyką (`Config/Sounds.Ambient`, Pro Sound Effects): ptaki w bazach i Dolinie,
  ruch uliczny w mieście, nocne owady w grzybach, ptaki dżungli, bulgotanie lawy. Pustynia, cukierki i lód bez tła.
- `SoundController`: dwie warstwy (muzyka 0,32, tło 0,22) z płynnym przejściem 1,6 s przy zmianie strefy.
- Test w Studio: wszystkie 15 ID ładuje się (36–290 s); start w bazie gra Hub + ptaki; przejście do miasta:
  oba tory się przenikają, potem tylko City; Lava Empire + `/event Viernes`: muzyka eventu, tło lawy zostaje.

## 16.12.2026 — etapy 4–5: bazy i postacie

- **Prestiż bazy** (`Base.applyPrestige`, `PlotService.refreshPrestige`): poziom 0–4 z sumy poziomów ulepszeń
  (progi 2 / 6 / 12 / 18). 1: flaga w kolorze bazy i latarenki przy ścieżce; 2: wieża z blankami i świecącym
  pierścieniem; 3: złota brama z gwiazdami; 4: wielka korona na dachu i dwa reflektory w niebo. Odświeżane
  przy kupnie ulepszenia, zmianie koloru, przejęciu i zwolnieniu bazy; komunikat „Your base got an upgrade look!”.
- **Stanowiska:** nad każdą Papą w bazie co ok. 3 s wylatuje złota moneta; nad własnymi z kwotą („+$18”).
  Cokół świeci w kolorze rzadkości (było).
- **Efekty rzadkości** (`PapaModels`): Common bez efektu, Uncommon kilka błysków, Rare iskry + światło,
  Epic aura pod stopami + unoszące się drobinki, Legendary złote promienie + złota aura, Mythic aura + słup
  światła, Secret tęczowy słup + brokat. `PlotService.setHidden` chowa też słupy światła.
- **Karta „NEW DISCOVERY!”** (`ShowcaseController`): przy pierwszym zdobyciu postaci karta z obracającym się
  modelem 3D, promieniami w kolorze rzadkości, nazwą, rzadkością i dochodem; kolejka, gdy jest kilka naraz.
- Bloom osłabiony (0,22 / próg 2,2), szyny taśmy sklepu metalowe zamiast neonu: mniej oślepiających żółtych poświat.
- Test w Studio: `/papa CosmicPotato` → karta Mythic, moneta „+$5M”, aura i słup nad cokołem; kupno 22 ulepszeń
  przez remote `BuyUpgrade` → prestiż 4 z wieżą, złotą bramą, koroną i reflektorami.

## 16.12.2026 — etap 6: nowy interfejs

- Nowy system stylu (`Theme`, `Components`, `Windows`, nowy `Sections`): ciemne szkło w HUD, jasne karty
  w oknach, Builder Sans, gradientowe przyciski z cienką obwódką, ikony na krążkach.
- HUD: pigułki walut, menu z kafelkami-ikonami i czerwoną kropką (nagroda czeka), na telefonie menu 3×2
  w lewym górnym rogu.
- Okna: przyciemnione tło, nagłówek z ikoną, X; sklep, ulepszenia i strefy jako karty; Rebirth z kartami
  i paskami postępu; Daily z kartami dni, paskiem serii i pulsującym CLAIM; kolekcja z filtrami i paskiem odkryć.
- Toasty przeniesione w prawy górny róg (nie zasłaniają przycisków okien).
- Test w Studio: kliknięcia myszą przez MCP (Daily: odbiór +$500 działa, kropka gaśnie; przełączanie
  okien z menu; Collection, Rebirth, Shop, Zones), symulacja iPhone 17 Pro (menu, okno stref mieści się na ekranie).

## 16.12.2026 — przebudowa wizualna, etap 1–3 (mapa, biomy, oświetlenie)

- **Dokumentacja:** PROJECT_OVERVIEW, GAME_ARCHITECTURE, GAMEPLAY_SYSTEMS, MAP_DESIGN,
  UI_DESIGN_SYSTEM, CHARACTER_DESIGN, SCRIPT_INDEX, DEPENDENCIES, CHANGELOG, KNOWN_ISSUES.
- **8 stref:** Fry Valley (dawna Farma), **nowe Fry City**, Golden Desert, Candy Land, Frozen Fries,
  Glow Mushrooms, Wild Jungle, Lava Empire (dawny Volcano). Prędkości rodziców 13/16/20/25/30/37/44/51,
  wymagany Speed 0/120/600/2,7K/12K/85K/600K/4,5M. AngryPapa i NinjaPapa przeszli do Fry City.
- **Hub:** plac z fontanną na rondzie i **ogromną animowaną maskotką Papa Frita** (38 studs, kołysze
  się, rozgląda, macha; `MascotController`), kwietniki, bruk.
- **Droga:** przerywana linia środkowa w każdej strefie (żółta w mieście), drewniane drogowskazy
  „BASE” / nazwa strefy przed każdym łukiem.
- **Fry Valley:** wioska (domki z okiennicami, skrzynkami z kwiatami i kominami), budki z frytkami
  pod pasiastą markizą z wielkim rożkiem frytek, strumień przez dolinę z mostkami, kwietniki;
  łopaty wiatraka się obracają.
- **Fry City:** chodniki, wieżowce z oknami, neonowymi szyldami (FRY KING, SPUD BANK, KETCHUP CO.…),
  markizami i frytkami/wieżami ciśnień na dachach, skrzyżowanie z pasami i sygnalizacją, auta,
  billboardy, PAPA FRITA DINER z gigantycznym pudełkiem frytek.
- **Lava Empire:** fabryki (dachy szedowe, okna pieców, kominy z dymem, obracające się zębatki, rury
  z lawą), trzy wielkie posągi Papa (złote i obsydianowe), rzeka lawy pod mostem drogi.
- **Przejścia:** brama-kanion z czerwonych skał na wejściu do pustyni, lodowy tunel z kryształami
  i soplami na wejściu do lodu, mieszanie podłoża na granicy stref (pas przejściowy + łaty podłoża
  następnej strefy).
- **Oświetlenie:** Bloom, SunRays, ColorCorrection, EnvironmentDiffuse/Specular; każda strefa ma
  własny odcień (`tint` w `Config/Worlds`, tweenowany przez `ZoneController`). Grzyby i lawa
  rozjaśnione, żeby droga była widoczna.
- **Animacje świata:** `WorldAnimator` (klient) obraca modele z tagiem `Spin` i „oddycha” neonami
  z tagiem `Pulse`, tylko w promieniu 400 studs od kamery.

## Wcześniej (16.12.2026)

- Bazy jako domki z ogrodzonym podwórkiem (commit 8880ade).
- Mapa „długa droga” z 7 strefami i pościgiem rodziców (commit f9c9a66).
