# VIERNES DE PAPAS FRITAS (Steal a Papa Frita) — przegląd projektu

Gra Roblox w uniwersum Papa Frita: zbierasz żywe frytki-ziemniaki (25 postaci, 7 rzadkości),
trzymasz je w swojej bazie (zarabiają monety i dorastają), łapiesz dzikie maluchy wzdłuż długiej
drogi i uciekasz przed ich rodzicami, kradniesz Baby innym graczom.

- **Silnik:** cała gra (mapa, postacie, UI, efekty) jest budowana z kodu Luau. Projekt Rojo w
  `steal-a-papa-frita/`, synchronizowany do Studio przez `rojo serve` (wersja 7.7.1).
- **Uruchomienie i komendy testowe:** `docs/STATUS.md`.
- **Pętla gry:** bieżnia w bazie → Speed (szybsze chodzenie) → złap malucha w dalszej strefie i
  ucieknij rodzicowi do bazy → maluch dorasta i zarabia → monety na ulepszenia i droższe Papy z
  taśmy sklepu → Rebirth za stały mnożnik. Kradzież Baby z cudzych baz, kłódka chroni bazę.

## Dokumentacja

| Plik | Co opisuje |
|---|---|
| `GAME_ARCHITECTURE.md` | warstwy kodu, bootstrap, przepływ danych |
| `GAMEPLAY_SYSTEMS.md` | każdy system rozgrywki i jego reguły |
| `MAP_DESIGN.md` | układ mapy, strefy, biomy, przejścia |
| `UI_DESIGN_SYSTEM.md` | kolory, typografia, komponenty UI |
| `CHARACTER_DESIGN.md` | styl postaci, rzadkości, efekty |
| `SCRIPT_INDEX.md` | lista wszystkich skryptów |
| `DEPENDENCIES.md` | zależności między systemami i elementami mapy |
| `CHANGELOG.md` | historia zmian |
| `KNOWN_ISSUES.md` | znane problemy i rzeczy nieprzetestowane |
| `STATUS.md` | stan budowy, jak uruchomić, checklista testów |
| `PLAN.md`, `NEXT-MAP.md` | historyczne plany (v1 i mapa „długa droga”) |
