# System UI

Całe UI budowane z kodu: `src/client/UI/Theme.luau` (paleta, fonty, czasy animacji),
`Components.luau` (przyciski, karty, tekst, obrysy, rogi), `Windows.luau` (okna modalne, jedno
naraz, animacja pop-in). Skalowanie: rozmiary w `Scale` + `UIAspectRatioConstraint`, pod telefony.

- Fonty: Fredoka One (nagłówki), Builder Sans (tekst).
- Kolory: kremowe tło okien, brązowy tekst i obrysy, akcenty Gold / Ketchup / Blue / Green / Purple.
- HUD: górny pasek (monety, Speed, $/s, timer eventu), menu po lewej (SHOP, COLLECTION, UPGRADES,
  ZONES, REBIRTH, DAILY), toasty na dole, timery kłódki i ochrony w prawym dolnym rogu.
- Okna: Shop, Collection (karty 3D w ViewportFrame, sylwetki nieodkrytych), Upgrades, Zones,
  Rebirth, Daily.

Etap „nowy UI” z briefu (ikony, hover, filtrowanie kolekcji, karty daily) — zob. `KNOWN_ISSUES.md`.
