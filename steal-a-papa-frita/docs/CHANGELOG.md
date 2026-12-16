# Changelog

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
