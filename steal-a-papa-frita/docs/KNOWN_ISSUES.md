# Znane problemy i rzeczy do zrobienia

## Nieprzetestowane
- Tryb 2 graczy (kradzież przez płot, lasery na obcych, alarm, ochrona nowego gracza): MCP nie
  uruchamia testu wielu graczy, trzeba ręcznie (*Test → Clients and Servers → 2 Players*).
- Zapis danych (DataStore) wymaga opublikowania miejsca i włączenia API Services.
- Tablet i konsola: nie sprawdzone w symulatorze urządzeń (telefon: tak, iPhone 17 Pro).
- Wydajność na słabych urządzeniach: mapa ma ok. 6500 części (z bazami); StreamingEnabled jest włączone.

## Etapy briefu jeszcze niezrobione
- **Etapy 4–5:** zrobione. Prestiż liczy tylko ulepszenia (nie Rebirth ani bieżnie). Efekty rzadkości
  oglądane z bliska tylko dla Mythic; pozostałe tiery sprawdzone w kodzie, nie na zrzutach.
- **Etap 6 (UI):** zrobiony. Zostało: okno kolekcji na telefonie nie było oglądane (tylko strefy), tablet
  i konsola nie były testowane, ikony to emoji (wyglądają różnie na różnych systemach), brak dźwięku
  otwierania okna.
- **Etap 7:** zrobiony. Utwory dobrane po tytułach i opisach z Creator Store, nie przesłuchane (MCP nie odtwarza dźwięku): warto posłuchać w Studio i ewentualnie podmienić ID w `Config/Sounds.luau`. Brak tła dla pustyni, cukierków i lodu (nie znalazłem pasującego wiatru od licencjonowanego dostawcy). `Sfx.Error` nadal 0.
- Koło losowania: nie ma go w grze, więc nie było czego przebudowywać.

## Drobne
- Przy bramie PAPA FRITA stoją filary i posągi: przez bramę trzeba biec środkiem.
- Fontanna z maskotką stoi na środku drogi; obok jest po ok. 9 studs przejścia z każdej strony.
- Billboardy w mieście częściowo zasłaniają szyldy wieżowców z niektórych kątów.
- Niesiona Papa wisi wysoko nad głową (duże modele).

## Papa management (16.12.2026)
- Blocking sell/release during a **steal in progress** uses the same `hidden` flag that was tested with a
  carried baby, but a real steal needs 2 players: not yet tested.
- The confirmation shows stored cash from when the window opened; the server pays the current
  (slightly higher) amount.
- Pre-existing (not P0): `PlotService.setHidden(false)` re-enables the Steal prompt on Teen/Adult Papas,
  so thieves see a prompt the server then refuses ("Only baby Papas can be stolen!").

## Carry timeouts (16.12.2026)
- Stolen-carry timeout (75 s) needs 2 players: not yet tested live (it uses the same CarryService timeout
  that was tested with a wild baby, and the existing return-to-owner branch).
- The save filter for unconfirmed wild babies runs only when DataStores work (place unpublished):
  verify in Phase 3 (leave mid-carry, rejoin, the baby must not be in the base).
- Leaving the game mid-carry cannot be simulated with one Studio client (stopping Play ends the server).
- Pre-existing: the Collection marks a Papa as discovered when it is caught, before it reaches the base.
