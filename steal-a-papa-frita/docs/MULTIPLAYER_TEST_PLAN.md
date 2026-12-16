# Ręczny test dla 2 graczy (kradzież, obrona, kłódka, ochrona, rozłączenia)

Status: **NIEWYKONANY**. Multiplayer nie jest zweryfikowany, dopóki ten plan nie zostanie w całości
przetestowany na dwóch klientach. MCP nie umie sterować dwoma klientami, więc test robi człowiek.

Wartości w planie pochodzą z kodu (stan z 16.12.2026):

| Co | Wartość | Gdzie w kodzie |
|---|---|---|
| Ochrona nowego gracza | 5 min od wejścia | `Economy.NEW_PLAYER_PROTECTION` |
| Przytrzymanie E przy kradzieży | 2,5 s | `Economy.STEAL_HOLD_SECONDS` |
| Przerwa między kradzieżami | 30 s | `Economy.STEAL_COOLDOWN` |
| Limit niesienia skradzionej Papy | 75 s | `Economy.STOLEN_CARRY_TIMEOUT` |
| Odległość „złapania” złodzieja przez właściciela | 6 studs | `StealService.TAG_DISTANCE` |
| Kłódka | 60 s (+12 s za poziom), potem 60 s przerwy | `Upgrades.lockSeconds`, `Economy.LOCK_COOLDOWN` |
| Kraść można tylko Baby | pierwsze 180 s wzrostu | `Growth.stealable` |

## Przygotowanie

1. Studio z projektem zsynchronizowanym przez Rojo (jak zwykle).
2. Zakładka **Test → Clients and Servers**: wybierz **Local Server** i **2 Players**, kliknij **Start**.
   Otworzą się 3 okna: Server, Player1, Player2. Każdy gracz dostaje własną bazę.
3. W tym planie: **P1 = złodziej**, **P2 = właściciel (ofiara)**.
4. Komendy testowe działają w Studio z czatu każdego gracza (`/papa`, `/grow`, `/cash`, `/speed`).
5. Papa dodana `/papa` jest Baby przez 180 s. Jeśli test się przeciągnie, dodaj nową tuż przed krokiem.
6. Przez pierwsze 5 min obaj gracze są chronieni. Zacznij od testu T1, potem odczekaj do końca ochrony
   (licznik „Protected” w prawym dolnym rogu P2).

Przy każdym teście zapisz wynik w tabeli na końcu i sprawdź okno **Output** serwera (czerwone błędy).

## Testy

### T1. Ochrona nowego gracza
1. P2 (w pierwszych 5 min): `/papa PapaClassic`.
2. P1 wchodzi na podwórko P2 i trzyma E na Papie.
- **Oczekiwane:** P1 dostaje „This base is protected (new player).”, nic nie jest kradzione.
  P2 widzi licznik „Protected: m:ss”. Po jego końcu kradzież jest możliwa (T2).

### T2. Kradzież i dostarczenie
1. Po końcu ochrony P2: `/papa PapaClassic` (świeży Baby).
2. P1 wchodzi na podwórko P2 (przez bramę albo płot), trzyma E 2,5 s.
- **Oczekiwane w trakcie:** P1 niesie Papę nad głową, ma czerwoną poświatę i napis „THIEF!”.
  P2 dostaje alarm „YOU'RE BEING ROBBED!” z linią do złodzieja. Papa znika z cokołu P2.
3. P1 biegnie do swojej bazy i wchodzi na podwórko.
- **Oczekiwane:** P1: „You stole Papa Classic!”, Papa stoi na cokole P1. P2: „… stole your Papa Classic.”
  Papa nie wraca do P2. Nic się nie duplikuje (policz Papy u obu).
4. P1 od razu próbuje ukraść następną.
- **Oczekiwane:** „Wait Ns before stealing again.” (30 s).

### T3. Właściciel łapie złodzieja
1. P2: `/papa PapaClassic`. P1 kradnie (jak w T2).
2. P2 dobiega do P1 na odległość ok. 6 studs (dotyk).
- **Oczekiwane:** P2: „You caught the thief!”, Papa wraca na cokół P2. P1: „The Papa went back to its owner!”.
  P1 nic nie dostaje.

### T4. Limit 75 s dla skradzionej Papy (nowa poprawka P0)
1. P1 kradnie i ucieka, ale nie wchodzi do swojej bazy przez ponad 75 s.
- **Oczekiwane:** po 75 s P1: „Too slow! The stolen Papa ran back to its owner.”, Papa wraca na cokół P2,
  P1 nie ma jej w bazie.

### T5. Śmierć złodzieja
1. P1 kradnie, potem resetuje postać (Esc → Reset Character).
- **Oczekiwane:** Papa wraca do P2, P1 nic nie ma.

### T6. Rozłączenie złodzieja
1. P1 kradnie, potem zamknij okno P1 (albo w oknie Server: Players → P1 → Kick).
- **Oczekiwane:** Papa wraca na cokół P2, P2: „… is back in your base!”. Brak błędów w Output.

### T7. Rozłączenie właściciela w trakcie kradzieży
1. P1 kradnie, potem zamknij okno P2.
- **Oczekiwane:** niesienie P1 kończy się, P1 nie dostaje Papy, baza P2 pokazuje „AVAILABLE”. Brak błędów.
  (Po ponownym wejściu P2 w opublikowanej grze Papa powinna nadal być u P2, patrz test DataStore.)

### T8. Kłódka i lasery
1. P2 stoi na swoim podwórku i naciska przycisk LOCK (przy bramie, od środka).
- **Oczekiwane:** skrzydła bramy się zamykają, wokół płotu pojawia się czerwona ściana laserów,
  licznik „Lock: 0:59”.
2. P1 próbuje wejść przez lasery (także skokiem).
- **Oczekiwane:** P1 ginie, komunikat „Zap! The security field got you.”.
3. P1 stoi już w środku, gdy P2 włącza kłódkę, i próbuje kraść.
- **Oczekiwane:** „This base is locked!”.
4. P2 przechodzi przez własne lasery.
- **Oczekiwane:** P2 nic się nie dzieje.
5. Po wyłączeniu kłódki P2 od razu naciska LOCK.
- **Oczekiwane:** „Lock ready in Ns” (60 s przerwy).

### T9. Tylko Baby da się ukraść
1. P2: `/papa PapaClassic`, potem `/grow 200` (Papa staje się Teen).
2. P1 trzyma E.
- **Oczekiwane:** „Only baby Papas can be stolen!”, nic nie jest kradzione.
  (Znany drobny błąd: prompt kradzieży może się mimo to wyświetlać.)

### T10. Pełna baza złodzieja
1. P1 zapełnia bazę (10 × `/papa PapaClassic`), P2 dodaje Baby.
2. P1 próbuje kraść.
- **Oczekiwane:** „Your base is full.”.

### T11. Zarządzanie a kradzież (nowa poprawka P0)
1. P1 podchodzi do Papy P2.
- **Oczekiwane:** P1 widzi tylko „Steal”, nigdy „Manage”.
2. P1 kradnie. P2 podchodzi do pustego cokołu.
- **Oczekiwane:** P2 nie może sprzedać ani przenieść Papy, która jest w trakcie kradzieży
  (brak promptu; gdyby jednak doszło żądanie, serwer odpowie „That Papa is busy right now.”).

### T12. Dwóch graczy przy jednej dzikiej rodzinie
1. P1 i P2 stoją przy tym samym maluchu w Fry Valley. P1 łapie go.
- **Oczekiwane:** P2 nie może złapać tego samego malucha (zniknął), rodzic goni tylko P1.

## Wyniki

| Test | Wynik (OK / BŁĄD) | Uwagi / błędy w Output |
|---|---|---|
| T1 Ochrona | | |
| T2 Kradzież i dostarczenie | | |
| T3 Właściciel łapie złodzieja | | |
| T4 Limit 75 s | | |
| T5 Śmierć złodzieja | | |
| T6 Rozłączenie złodzieja | | |
| T7 Rozłączenie właściciela | | |
| T8 Kłódka i lasery | | |
| T9 Tylko Baby | | |
| T10 Pełna baza | | |
| T11 Zarządzanie a kradzież | | |
| T12 Wspólna dzika rodzina | | |
