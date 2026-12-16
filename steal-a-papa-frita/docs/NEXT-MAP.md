# Mapa „długa droga” (plan od użytkownika, 16.12.2026) — ZROBIONE, opis w STATUS.md

Zostało z planu: baza jako mniejszy **domek z ogrodzonym podwórkiem** (teraz bazy to dotychczasowe budynki,
postawione wzdłuż drogi) i sklep z gigantycznym pudełkiem frytek / tunel w skale.

Grafika referencyjna od użytkownika: widok z góry na długą, prostą drogę biegnącą w głąb mapy.
Obecny układ (okrągły hub z portalami do osobnych wysp) **ma zniknąć**.

## Jak ma wyglądać

1. **Strefa startowa (przód mapy):** szeroka główna droga z kamiennej kostki, po obu stronach
   bazy graczy jako **domki z ogrodzonym podwórkiem** (płotki, latarnie, cokoły ze świecącymi Papa).
   Przy wejściu duże drewniane tablice „PAPA FRITA” z koroną, brama „PAPA FRITA” z dwiema dużymi
   figurami Papa po bokach. Na środku drogi rząd Papa na świecących krążkach.
2. **Dalej droga prowadzi przez kolejne strefy (poziomy), bez portali, jedna za drugą:**
   farma (czerwona stodoła, pola, wiatrak) → pustynia (kaniony, kaktusy) → strefa cukierkowa/różowa →
   lodowa (lodowe łuki) → grzybowa/fioletowa (świecące grzyby) → zielone łuki → wulkan na końcu.
   Każda strefa ma bramę/łuk nad drogą. Boki mapy: wysokie skalne klify z drzewami, wodospady,
   duże „kamienne ziemniaki”. Po prawej sklep z gigantycznym pudełkiem frytek, kramy z markizami,
   tunel w skale.
3. **Rozgrywka:** w każdej strefie pasą się małe Papa obok swojego rodzica w stylu strefy
   (np. lodowy Papa w strefie lodowej). Ukradniesz malucha → rodzic cię goni. Im dalej, tym rodzic
   szybszy, więc trzeba trenować Speed (bieżnia w bazie, żetony), żeby uciec do bazy na początku drogi.
   Zamiast „odblokowania świata” liczy się to, czy jesteś dość szybki, żeby wrócić z malucha.

## Co już jest w kodzie (do wykorzystania)

- `WildService` (rodziny, pościg z prędkością zależną od rzadkości) → przypisać rodziny do stref
  wzdłuż drogi zamiast do wysp; prędkość rodzica rośnie z numerem strefy.
- `Config/Papas.luau` (25 postaci z modelami 3D, pole `world`) → zamienić `world` na strefę.
- `Config/Growth.luau`, bieżnia w bazie, żetony, efekty, dźwięki: bez zmian.
- `Map/Kit`, `Map/Landmarks` (bramy, palmy, drzewa, lampy, płotki, klomby, `worldProp`) → reużyć.
- `Map/Base.luau` (budynek bazy) → przerobić na mniejszy domek z ogrodzonym podwórkiem
  (zachować kontrakt `PlotRefs`: sloty, collect, lock, bieżnia, drzwi).
- Do usunięcia/zastąpienia: okrągły hub i tor (`buildHub`, `buildTrack`), wyspy światów
  (`buildWorlds`), portale, `WorldService` teleporty (zostawić tylko ewentualny powrót do bazy).

## Zasady pracy (jak dotąd)

Po każdej zmianie `scripts/check.ps1` → test w Studio przez MCP (Play, zrzuty) → commit.
Studio: nowy Baseplate, `rojo serve` w `steal-a-papa-frita`, plugin Rojo → Connect.
Teksty w grze po angielsku, raporty dla użytkownika po polsku. Nie pytać o drobne decyzje.
