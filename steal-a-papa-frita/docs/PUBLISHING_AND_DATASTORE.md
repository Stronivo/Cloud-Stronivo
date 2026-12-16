# Prywatna publikacja i test DataStore

Status: **czeka na zgodę właściciela**. Nic nie zostało opublikowane ani zmienione w ustawieniach.

## Dlaczego to jest potrzebne

Zapis postępu (`DataService`) i globalne rankingi (`LeaderboardService`) używają DataStore Robloxa.
DataStore działa tylko dla gry **opublikowanej** na koncie albo w grupie (dziś `PlaceId = 0`,
więc serwer pisze „DataStore unavailable” i gra działa na danych tymczasowych). Bez publikacji nie da się
sprawdzić zapisu, wczytania, blokady sesji, autozapisu ani rankingów.

Co gra zapisuje (z kodu):

| Magazyn | Typ | Klucz | Zawartość |
|---|---|---|---|
| `PapaFritaData_v1` | DataStore | `u_<UserId>` | dane gracza (`PlayerData`) + blokada sesji `{ jobId, time }` |
| `PapaFritaLB_Speed`, `PapaFritaLB_Coins`, `PapaFritaLB_Rebirths` | OrderedDataStore | `UserId` | wartości do rankingów |

Gra nie używa HTTP do zewnętrznych stron, teleportów, MessagingService, MemoryStore ani sklepu Robloxa,
więc tych ustawień nie trzeba włączać.

## Ustawienia do włączenia (wymagają Twojej zgody)

| # | Ustawienie | Gdzie | Po co |
|---|---|---|---|
| 1 | **File → Publish to Roblox As…** → *Create new experience*, na Twoim koncie (albo w grupie, jeśli wolisz) | Studio | Nadaje grze `PlaceId` i `UniverseId`, bez których DataStore nie działa. Publikujemy obecne miejsce zsynchronizowane z Rojo. |
| 2 | Dostępność **Private** (tylko Ty) | Game Settings → Permissions (dla nowej gry to ustawienie domyślne) | Gra nie będzie widoczna ani dostępna dla innych. Nie przełączamy na Public. |
| 3 | **Enable Studio Access to API Services** = ON | Game Settings → Security | Pozwala testom w Studio czytać i zapisywać DataStore tej gry. Uwaga: testy w Studio zapisują do prawdziwych danych tej gry (to dane testowe, gra jest prywatna). |
| 4 | **Max players = 8** | Creator Dashboard → gra → Places → miejsce → ustawienia serwera (Server Size) | Mapa ma 8 baz. 9. gracz nie dostałby bazy. |

Nie zmieniamy: właściciela gry, przełącznika Public, monetyzacji, ustawień czatu, wieku ani niczego,
co nie jest w tabeli. Wszystko z tabeli robisz Ty w Studio albo na stronie Creator Dashboard
(albo ja przez MCP, ale tylko po Twojej wyraźnej zgodzie na konkretny punkt).

## Test DataStore (po włączeniu ustawień)

Każdy krok sprawdzam w Studio przez MCP (stan serwera, Output) i odczytem klucza `u_<UserId>`
z magazynu `PapaFritaData_v1`.

| # | Test | Kroki | Oczekiwane |
|---|---|---|---|
| D1 | Pierwsze wejście | Play | W Output brak ostrzeżenia „DataStore unavailable”; tworzy się nowy rekord z blokadą `lock.jobId`. |
| D2 | Zapis i wczytanie | `/cash 12345`, `/papa KingPotato`, sprzedaż jednej Papy, zakup ulepszenia → Stop → Play | Gotówka, Papy (sloty, wzrost, złote), ulepszenia, kolekcja i daily są takie jak przed wyjściem. |
| D3 | Zwolnienie blokady | Po Stop odczyt rekordu | `lock = nil` (zapis przy wyjściu przez `BindToClose` / `PlayerRemoving`). |
| D4 | Autozapis | Zmiana danych, odczekanie > 60 s bez wychodzenia, odczyt rekordu | Rekord ma nowe wartości i świeży `lock.time`. |
| D5 | Blokada sesji | Gra otwarta w Studio + wejście na to samo konto z aplikacji Roblox (drugi serwer) | Drugi serwer czeka (5 × 3 s), a potem wyrzuca z komunikatem „We couldn't load your data…”; dane nie są nadpisane. |
| D6 | Niedoniesiony dziki maluch (poprawka P0) | Złap malucha, wyjdź z gry w trakcie niesienia, wejdź ponownie | Maluch **nie** jest w bazie; reszta danych zapisana. |
| D7 | Rankingi | Odczekaj ok. 2 min (`LEADERBOARD_REFRESH = 120 s`) | Tablice TOP SPEED / CASH / REBIRTHS na placu pokazują Twój wynik z magazynów `PapaFritaLB_*`. |
| D8 | Offline earnings | Kup Night Fryer, wyjdź na > 1 min, wejdź | Toast „Your night fryer earned …”. |

D5 wymaga wejścia do opublikowanej (prywatnej) gry z aplikacji Roblox na Twoim koncie, więc zrobisz go Ty.
Pozostałe mogę przeprowadzić przez MCP.
