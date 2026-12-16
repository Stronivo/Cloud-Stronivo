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
- **Etap 7:** muzyka i dźwięki otoczenia stref (wszystkie ID muzyki to 0, placeholder).
- Koło losowania: nie ma go w grze, więc nie było czego przebudowywać.

## Drobne
- Przy bramie PAPA FRITA stoją filary i posągi: przez bramę trzeba biec środkiem.
- Fontanna z maskotką stoi na środku drogi; obok jest po ok. 9 studs przejścia z każdej strony.
- Billboardy w mieście częściowo zasłaniają szyldy wieżowców z niektórych kątów.
- Niesiona Papa wisi wysoko nad głową (duże modele).
