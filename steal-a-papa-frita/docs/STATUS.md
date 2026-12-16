# STEAL A PAPA FRITA — stan budowy

Status: **nowa mapa „długa droga” (16.12.2026)** według grafik koncepcyjnych i mechanik z prośby użytkownika. Przetestowane w Studio przez MCP, jeden gracz.

## Przebudowa wizualna (16.12.2026)

Szczegóły w `CHANGELOG.md`, plan i braki w `KNOWN_ISSUES.md`. 8 stref (doszło Fry City), hub z wielką animowaną maskotką na fontannie, wioska w Dolinie, miasto, fabryki Lawowego Imperium, tunel lodowy, brama-kanion, oświetlenie stref. Test w Studio (MCP): Play bez błędów, zrzuty każdego nowego biomu, maskotka się animuje, pościg w Dolinie dalej działa (ucieczka, rodzic odpuszcza przy bramie).

## Nowa mapa: długa droga (16.12.2026, według NEXT-MAP.md)

- **Okrągły hub, tor i portale usunięte.** Cała mapa to jedna prosta droga (`Shared/Layout.luau`, oś −Z, `s` = odległość od wejścia):
  wejście (strumień z mostkiem, dwie tablice „PAPA FRITA” z koroną) → **Home**: 8 baz po obu stronach drogi, taśma sklepu przez środek (świecące krążki, sprzedaje wszystkie Papy według rzadkości), Shop i Rebirth przy wejściu, Papas City i Leaderboards na placu → **brama PAPA FRITA** z dwoma wielkimi Papa → 7 stref po 300 studs, każda z własnym łukiem: **Farm** (stodoła, wiatrak, pola, siano), **Desert** (piramida z sekretem), **Candy** (lizaki, laski, żelki, drzewa z waty), **Frozen** (lodowe łuki, bałwany), **Mushroom** (świecące grzyby), **Jungle** (drzewa z lianami, zielone łuki), **Volcano** (lawa, a na końcu drogi wulkan ze schodami do krateru).
  Po bokach wysokie klify z tarasami (rosną w głąb mapy), wodospady, „kamienne ziemniaki”. Kod: `Map/Road.luau` (teren, łuki, dekoracje stref), `Systems/MapBuilder.luau` (układ).
- **Pościg zamiast odblokowywania światów.** W każdej strefie 4 rodziny na łące przy drodze (28 rodzin). Rodzic goni złodzieja aż do bramy PAPA FRITA (albo 150 s). Prędkość rodzica zależy od strefy (`Config/Worlds.luau`): 13 / 18 / 24 / 30 / 37 / 44 / 51. Gracz z maluchem biegnie z 90% swojej prędkości, więc dalsze strefy wymagają treningu (Speed ok. 0 / 300 / 2K / 12K / 85K / 600K / 4,5M).
- **Papy przypisane do stref** (`world` w `Config/Papas.luau`): Farm = Common, Desert = Uncommon, Candy = Rare, Frozen = Epic, Mushroom/Jungle = Legendary, Volcano = Mythic.
- **Menu ZONES** (dawniej WORLDS): lista stref z prędkością rodziców i wymaganym Speed („FAST ENOUGH” / „TOO SLOW”) + przycisk **GO HOME** (teleport do własnej bazy, zablokowany przy niesieniu Papy). Teleportów do stref nie ma: tam się biegnie.
- Żetony Speed: 18 na drodze w Home + 8 w każdej strefie. Inwazja pojawia się na drodze w Home.
- Sekrety przeniesione: pokój za wodospadem (lewy klif farmy), piramida z luźną cegłą (pustynia), krater wulkanu (koniec drogi).

- **Bazy jako domki z ogrodzonym podwórkiem** (`Map/Base.luau`, kontrakt `PlotRefs` bez zmian): cała działka to podwórko z płotem, z tyłu domek (każda baza w innym kolorze, okna, ganek, komin, świecące krawędzie dachu w kolorze bazy), na środku 2 rzędy po 10 cokołów ze świecącym ringiem, z przodu bieżnia pod markizą, pad COLLECT i kiosk UPGRADES, nad bramą łuk z nazwą bazy i koroną. Kłódka zamyka skrzydła bramki i włącza czerwoną laserową ścianę (16 studs) dookoła całego płotu. Sprawdzone w Studio: Papa staje na cokole, kłódka (lasery + bramka), bieżnia nalicza Speed.

**Test w Studio (MCP, 16.12.2026):** Play bez błędów z kodu gry; mapa ~4900 części. Farm przy Speed 0: ucieczka, rodzic odpuścił przy bramie, maluch dostarczony („NEW PAPA!”). Desert przy Speed 0: złapany po 5 s. Desert przy Speed 1000 (WalkSpeed 22,8 z maluchem): rodzic 73 studs z tyłu, ucieczka i dostarczenie. Uwaga: przy bramie stoją filary i posągi, więc przez bramę trzeba biec środkiem drogi.

## Wcześniej (16.12.2026)

- **25 postaci z planszy** (`Config/Papas.luau`). 22 mają wygenerowane modele 3D (Roblox, `assetId`, wczytywane przez `MeshService`); El Papador, The Forgotten Papa i Ultimate Papa są proceduralne (ich poświata na planszy psuła generator).
- **Dorastanie** (`Config/Growth.luau`): Baby → Teen (3 min) → Adult (10 min). Postać rośnie, dochód ×1 / ×2,5 / ×5. **Ukraść można tylko Baby.**
- **Dzikie rodziny** (`WildService`): w hubie 4, w każdym świecie 3. Złap malucha (przytrzymaj E), rodzic przez 1,5 s się złości, potem goni (szybciej przy rzadszych). Dogoni → maluch wraca; ucieczka do bazy → maluch Twój. Ostrzeżenie „RUN!” i czerwona ramka ekranu.
- **Żetony biegania**: świecące monety » w hubie (18) i światach (8 każdy), obracają się; zebranie = wybuch + „+N SPEED”.
- **Hub jak na grafice mapy**: plac z posągiem, 8 landmarków (bramy światów, Papas City, Shop, Rebirth, Leaderboards), ścieżki, latarnie, drzewa, klomby, wodospady. **Baza jak „MY BASE”**: świecące listwy, korona, tablice. **Bieżnia w bazie** (auto-bieg). **Efekty dźwiękowe** z Creator Store.
Testy statyczne przechodzą (StyLua, Selene, luau-lsp `--!strict`, `rojo build`). Po Play w Output nie ma błędów z kodu gry.

## Jak uruchomić

1. W Studio otwórz **nowe, puste miejsce** (Baseplate). Nie używaj swojego istniejącego projektu: projekt Rojo ustawia `Lighting`, `Workspace` i `StarterPlayer`.
2. W terminalu, w folderze `steal-a-papa-frita`:
   ```powershell
   rojo serve
   ```
   Wersja Rojo w `rokit.toml` to **7.7.1**. Musi się zgadzać z pluginem w Studio, bo 7.4.4 nie łączy się z pluginem 7.7.1.
3. W Studio: zakładka **Plugins → Rojo → Connect**, potem **Accept**.
   Za pierwszym razem pluginowi Rojo trzeba nadać uprawnienie **Script Injection** (*Plugins → Manage Plugins*).
4. **Play**. Mapa buduje się z kodu przy starcie serwera (folder `Workspace.PapaMap`).
5. Alternatywa bez synchronizacji: `rojo build -o build/StealAPapaFrita.rbxl`, potem otwórz plik w Studio.

Zapis danych (DataStore) działa po pierwszej publikacji i po włączeniu *Game Settings → Security → Enable Studio Access to API Services*. Bez tego gra działa na danych tymczasowych i wypisuje ostrzeżenie.

## Komendy testowe (tylko w Studio, czat)

| Komenda | Działanie |
|---|---|
| `/cash 1000000` | dodaje monety |
| `/speed 5000000` | dodaje Speed |
| `/event Viernes` (`Invasion`, `GoldenRain`, `SpeedRush`, `SecretFry`) | odpala event od razu (nic nie robi, gdy inny event trwa) |
| `/papa KingPotato golden` | dodaje postać do bazy (id z `Config/Papas.luau`) |
| `/world Volcano` | teleport na początek strefy (`Farm`, `Desert`, `Candy`, `Frozen`, `Mushroom`, `Jungle`, `Volcano`, `Home`), tylko do testów |
| `/rebirth`, `/reset` | rebirth +1 / reset postępu |
| `/grow 200` | przyspiesza dorastanie wszystkich postaci w bazie o 200 s |

## Checklista testów w Studio

Wynik testu z 15.12.2026 (MCP, 1 gracz). [x] działa, [ ] nieprzetestowane.

- [x] Output bez czerwonych błędów po Play; widać `[Server] Steal a Papa Frita listo`. (Jedyny komunikat `rbxassetid://203785492 … Asset type does not match` pochodzi z awatara gracza, nie z kodu gry.)
- [x] Spawn w swojej bazie, tabliczka „Base de …”, 10 jasnych slotów + 10 przyciemnionych.
- [x] Taśmociąg w hubie: papas jadą, billboard z rzadkością, ceną i $/s, prompt „Comprar”.
- [x] Zakup za `/monedas`: papa nad głową, komunikat, po wejściu do bazy papa stoi na slocie.
- [x] Monety rosną na slocie; płytka COBRAR przenosi je do licznika.
- [x] Bieżnia **w bazie** (faza 3): wejście na taśmę uruchamia automatyczny bieg w miejscu (animacja biegu, przewijana taśma, panel „TRAINING +N Speed/s”, ekran na konsoli). Speed nalicza serwer co 0,25 s na podstawie pozycji, tylko we własnej bazie. Zejście: ruch w bok lub do tyłu; skok to podskok i bieg dalej. Poziom z TREADMILL SHOP przyspiesza trening (sprawdzone: T1 +1/s, T2 +5/s). Rząd bieżni w hubie usunięty.
- [x] Speed track: bramki 1→8→1 liczą się po kolei, okrążenie daje Speed.
- [x] Orby w hubie dają Speed.
- [x] Portale: zablokowany pokazuje próg; po `/velocidad 5000000` teleport do Golden Desert działa, niesiona papa leci razem z graczem.
- [x] Okna: Tienda, Colección (podglądy 3D, sylwetki nieodkrytych), Mejoras (zakup Más Espacio: 10→12 slotów), Mundos, Renacer (rebirth działa: reset Speed, papas zostają), Premios (odbiór dnia 1: +$500).
- [ ] **2 graczy** (*Test → Clients and Servers → 2 Players*): kradzież, alert „¡TE ROBAN!”, odbicie, dostarczenie. **MCP nie uruchamia testu wielu graczy, do sprawdzenia ręcznie.**
- [x] Candado: przycisk włącza lasery, timer „Candado: 0:58” w prawym dolnym rogu, cooldown 60 s. Zabijanie obcych wymaga 2 graczy (nieprzetestowane).
- [ ] Ochrona nowego gracza (5 min) blokuje kradzież: timer „Protegido” działa, blokada kradzieży wymaga 2 graczy.
- [x] Eventy przez `/evento …`: banner i timer dla wszystkich 5; Viernes (Taco na taśmie, deszcz frytek), GoldenRain (złote papas, deszcz), SpeedRush (niebieski filtr), Invasion (20 dzikich papas, złapanie daje monety), SecretFry (Rey w sekretnym miejscu, zakup działa).
- [x] Sekrety: przycisk za wodospadem (PAPOI! +$5K), luźna cegła w piramidzie → pokój z Fantasmą (złapanie i wyjście działają). Krater wulkanu: tylko jako miejsce Reya, nie trafił się w losowaniu.
- [~] Telefon (Galaxy A06, 705×338): wszystko mieści się na ekranie, czat nie zasłania menu. Przyciski menu mają tylko ~63×23 px (zalecane ≥ 44 px dla dotyku). Okien na telefonie nie udało się otworzyć przez MCP.

## Poprawki po teście w Studio

- Rojo 7.4.4 → 7.7.1 (`rokit.toml`), bo stary serwer nie łączył się z pluginem.
- Billboardy: `string.upper` psuł akcenty („COMúN”, „MíTICA”). Nowa funkcja `Format.upper`.
- Bieżnia pchała z prędkością 22 studs/s przy WalkSpeed 16, więc nowy gracz spadał z taśmy. Teraz pcha z prędkością 12.
- Menu boczne było zasłonięte przez okno czatu Robloxa i TIENDA nie dało się kliknąć. Menu przesunięte niżej.
- Rey (SecretFry) pod piramidą pojawiał się obok Fantasmy, której prompt (też na E) wygrywał, więc nie dało się kupić Reya. Przeniesiony do przeciwnego rogu pokoju.

## Do sprawdzenia / znane uwagi

- Test 2 graczy (kradzież, lasery, ochrona) tylko ręcznie.
- Przyciski menu na małych telefonach są niskie (~23 px).
- Toast z powiadomieniem nachodzi na dolny przycisk otwartego okna (np. RECLAMAR). Kosmetyka.
- Niesiona papa wisi wysoko nad głową (szczególnie duże modele, np. Rey).
- W czasie testu raz pojawił się zakup bez wyraźnego naciśnięcia E. Najpewniej był to efekt syntetycznego wejścia z MCP (klawisze z nieudanego wpisu na czacie), ale warto obserwować przy ręcznym teście.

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
