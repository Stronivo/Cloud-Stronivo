# STEAL A PAPA FRITA — stan budowy

Status: **kod wszystkich etapów 1–10 napisany**. Testy statyczne przechodzą (StyLua, Selene, luau-lsp `--!strict`, `rojo build`).
**Nie było jeszcze testu w Roblox Studio.** Pierwsze uruchomienie może pokazać błędy w Output. Do naprawy w następnej sesji z MCP.

## Jak uruchomić

1. W Studio otwórz **nowe, puste miejsce** (Baseplate). Nie używaj swojego istniejącego projektu: projekt Rojo ustawia `Lighting`, `Workspace` i `StarterPlayer`.
2. W terminalu, w folderze `steal-a-papa-frita`:
   ```powershell
   rojo serve
   ```
3. W Studio: zakładka **Plugins → Rojo → Connect**.
4. **Play**. Mapa buduje się z kodu przy starcie serwera (folder `Workspace.PapaMap`).
5. Alternatywa bez synchronizacji: `rojo build -o build/StealAPapaFrita.rbxl`, potem otwórz plik w Studio.

Zapis danych (DataStore) działa po pierwszej publikacji i po włączeniu *Game Settings → Security → Enable Studio Access to API Services*. Bez tego gra działa na danych tymczasowych i wypisuje ostrzeżenie.

## Komendy testowe (tylko w Studio, czat)

| Komenda | Działanie |
|---|---|
| `/monedas 1000000` | dodaje monety |
| `/velocidad 5000000` | dodaje Speed (odblokowuje światy) |
| `/evento Viernes` (`Invasion`, `GoldenRain`, `SpeedRush`, `SecretFry`) | odpala event od razu |
| `/papa Rey dorada` | dodaje postać do bazy (id z `Config/Papas.luau`) |
| `/mundo Space` | teleport do świata |
| `/renacer`, `/reset` | rebirth +1 / reset postępu |

## Checklista testów w Studio

- [ ] Output bez czerwonych błędów po Play; widać `[Server] Steal a Papa Frita listo`.
- [ ] Spawn w swojej bazie, tabliczka „Base de …”, 10 jasnych slotów + 10 przyciemnionych.
- [ ] Taśmociąg w hubie: papas jadą, billboard z ceną i $/s, prompt „Comprar”.
- [ ] Zakup za `/monedas`: papa nad głową, zielona wiązka do bazy, po wejściu do bazy pojawia się na slocie.
- [ ] Monety rosną na slocie; płytka COBRAR przenosi je do licznika.
- [ ] Bieżnia T1: bieg na niej daje +Speed/s; WalkSpeed rośnie; wyższe bieżnie w Tienda.
- [ ] Speed track: kolejne bramki podświetlają się na zielono, okrążenie daje Speed.
- [ ] Orby w hubie dają Speed.
- [ ] Portale: zablokowany pokazuje próg; po `/velocidad 5000000` teleport działa; zmienia się światło.
- [ ] Okna: Tienda, Colección (podglądy 3D), Mejoras, Mundos, Renacer, Premios.
- [ ] **2 graczy** (*Test → Clients and Servers → 2 Players*): kradzież (przytrzymaj E), alert „¡TE ROBAN!” + wiązka, dotknięcie złodzieja zwraca papę, dostarczenie przenosi papę.
- [ ] Candado: lasery zabijają obcych, timer w prawym dolnym rogu, cooldown 60 s.
- [ ] Ochrona nowego gracza (5 min) blokuje kradzież.
- [ ] Każdy event przez `/evento …`: banner, timer, deszcz frytek / złote kule / niebieski filtr, Taco na taśmie, dzikie papas, Rey w sekretnym miejscu.
- [ ] Sekrety: przycisk za wodospadem (PAPOI!), luźna cegła w piramidzie → pokój z Fantasmą, krater wulkanu.
- [ ] Telefon: *Test → Device* (np. iPhone SE), UI się mieści.

## Placeholdery (do podmiany przed publikacją)

| Co | Gdzie | Stan |
|---|---|---|
| **Wszystkie dźwięki i muzyka** | `src/shared/Config/Sounds.luau` | ID = 0 (cisza), każde oznaczone `PLACEHOLDER` |
| **Modele 3D postaci** | `src/shared/PapaModels.luau` | modele z Partów (styl blokowy), do zastąpienia MeshPartami z Blendera |
| **Ikony UI** | HUD/menu | znaki tekstowe (`$`, `»`, `+`) zamiast grafik PNG |
| **Tekstura bieżni** | `MapBuilder.buildTreadmills` | wbudowana tekstura Roblox `rbxasset://textures/ui/Scroll/...` |
| **Tekstura cząsteczek (nuty, promienie)** | `PapaModels`, `StealController` | wbudowane `sparkles_main.dds` |
| **Taniec na evencie** | — | brak (planowane: własna animacja) |
| **Logo / miniatura gry** | strona gry | brak |
| **Gamepass Speed** | — | nie zrobiony (opcjonalny w planie) |

## Odstępstwa od planu

- `RateLimiter` jest w `src/server/Util/` (nie w `Systems/`), obok `Live`, `Notify`, `Character`.
- Okna UI są zgrupowane w `MenuController` i `IndexController` zamiast w osobnym kontrolerze na każde okno.
- Pasek postępu kradzieży to wbudowany pierścień ProximityPrompt (hold 2.5 s), nie własny pasek.
- Testy logiki w Lune: jeszcze nie napisane.
