# Przekazanie do nowej rozmowy (16.12.2026)

Gałąź: `claude/beautiful-cori-cq8shb`. Gra: Rojo w `steal-a-papa-frita/`, cała mapa i UI z kodu.
Opublikowana prywatnie jako **"Steal the Papa Frita"** (place 70984942799294, universe 10788816303).

## Gotowe i przetestowane w Studio
- Mapa: długa droga, 8 stref, bazy-domki z prestiżem, nowe UI, muzyka (zob. `CHANGELOG.md`).
- P0: zarządzanie Papą (sell/release/move), limity niesienia (dziki maluch wraca, kradzież 75 s,
  niedoniesiony maluch nie trafia do zapisu), sprzątanie szablonu Baseplate, limit złotych Pap 4 h,
  fix napisu NEW PAPA!.
- Pakiet wizualny: `docs/VISUAL_DEVELOPMENT_PACKAGE.md` (+ zrzuty w `docs/visual-audit/`).

## W toku: V1 (kod gotowy, testy statyczne OK, NIE testowany w Studio)
Preset oświetlenia + chmury (`MapBuilder.init`), budżet świateł (latarnie `Landmarks.lamp(…, lit)`,
`Road.lampRow(…, litEvery)`, duże grzyby, bez światła na żetonach i Rare), mniej neonu (pierścienie
cokołów i skirty bieżni Metal, okna Glass, kropki grzybów, krążki taśmy), złoty shimmer zamiast Sparkles.
Przed zmianą: 302 światła, 1037 neonu. Cel: ok. 60 świateł.

**Następny krok:** otworzyć w Studio "Steal the Papa Frita", `rojo serve` + Rojo Connect, Play:
zmierzyć światła/neon, zrzuty tych samych widoków co w audycie (Home, baza, City, Mushroom, złota Papa),
sprawdzić kolor bazy, efekty rzadkości, pościg, Output. Potem commit „V1 przetestowane”.

## Czeka na użytkownika
- Testy DataStore D1–D8 (`docs/PUBLISHING_AND_DATASTORE.md`): wymagają włączonego
  Game Settings → Security → Enable Studio Access to API Services oraz Max players = 8.
- Test 2 graczy (`docs/MULTIPLAYER_TEST_PLAN.md`), robi użytkownik.
- Dalej roadmapa V2–V7 z pakietu wizualnego (V2 = terrain).
