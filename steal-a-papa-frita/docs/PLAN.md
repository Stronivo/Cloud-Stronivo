# STEAL A PAPA FRITA — plan implementacji (v1)

Status: **do akceptacji**. Nic w grze nie jest jeszcze zbudowane.

## 0. Jak to będzie budowane (ważne)

- Roblox Studio MCP działa tylko na komputerze z Windows, gdzie jest Studio. Ta sesja chodzi w chmurze, bez podłączonego komputera, więc **nie mogę edytować Studio na żywo**.
- Dlatego cała gra powstaje jako **kod Luau w projekcie Rojo** (ten folder). Mapa, postacie, UI i efekty są budowane z kodu: z Partów, MeshPartów, ParticleEmitterów i GUI tworzonych przez skrypty.
- Rezultat: plik **`StealAPapaFrita.rbxl`**. Otwierasz go w Studio, sprawdzasz i robisz *File → Publish to Roblox*. Później możesz synchronizować zmiany na żywo (`rojo serve` + plugin Rojo).
- Projekt w Studio, który masz otwarty, **nie zostanie nadpisany**. To osobne miejsce (place).

## 1. Pętla gry

1. Trenujesz na bieżni → rośnie **Speed** (statystyka, np. 12 400).
2. Speed tracki (okrążenia) i bonusy dają dodatkowy Speed.
3. Speed odblokowuje światy (portale w hubie).
4. W każdym świecie jedzie taśmociąg z Papa Fritami. Kupujesz postać, jest **niesiona nad głową**, zanosisz ją do bazy.
5. Postać w bazie generuje monety na sekundę i odkłada je przy swoim slocie. Odbierasz je, wchodząc na płytkę *Collect*.
6. Monety idą na lepsze bieżnie, ulepszenia bazy i droższe postacie.
7. Kradzież: wchodzisz do cudzej bazy, przytrzymujesz **E** na postaci (pasek postępu) i uciekasz z nią do swojej bazy. Właściciel dostaje alert. Jeśli dotknie złodzieja albo złodziej zginie, postać wraca.
8. Rebirth: reset monet, Speedu i światów w zamian za stały mnożnik.

## 2. Szybkość, czyli żeby było kontrolowalne

- **Speed** to liczba w statystykach (do milionów). Prędkość chodzenia rośnie z nią **logarytmicznie**: `WalkSpeed = 16 + 9·log10(1 + Speed/100)`, max ok. **60**. Przy 5 mln Speedu da się jeszcze sterować.
- Bieżnie mają 5 poziomów: +1, +5, +25, +120 i +600 Speedu/s. Wyższe odblokowuje się za monety i Speed. Tick liczy **serwer**: gracz musi stać na bieżni i się ruszać (MoveDirection), limit 1 tick/s.
- Speed track: pętla z bramkami. Serwer sprawdza kolejność bramek i minimalny czas okrążenia (anty-teleport).
- Bonusy Speed (orby) pojawiają się na mapie co jakiś czas. Serwer sprawdza dystans przy zbieraniu.
- Mnożniki: rebirth (+50%/rebirth), event Speed Rush (×2), opcjonalny gamepass.

## 3. Mapa (ok. 900×900 studów, „latająca wyspa”, jak na grafice)

| Strefa | Zawartość |
|---|---|
| **Hub (środek)** | Spawn, okrągła arena z wielkim posągiem Papa Frity w okularach, taśmociąg Papas City wokół posągu, Shop (bieżnie/ulepszenia), budynek Collection (index), świątynia Rebirth, 3 tablice (Speed, Coins, Rebirths), 4 portale do światów |
| **Speed Training** | Bieżnie T1–T5 z tabliczkami wymagań, ciężarki (dekoracja), czerwona bieżnia lekkoatletyczna = Speed Track z bramkami |
| **Bazy (8 sztuk)** | Wokół hubu. Każda: 10 slotów (rozbudowa do 20), płytka Collect, laserowe drzwi + przycisk **Lock**, stacja ulepszeń, tabliczka z nazwą gracza |
| **Światy** | Wyspy za portalami: **Papas City** (start, 0), **Golden Desert** (50K), **Frozen Fries** (250K), **Volcano Papas** (1M), **Space Fries** (5M). Każdy ma własny taśmociąg, pulę postaci, oświetlenie/atmosferę i dekoracje |
| **Sekrety** | 3 ukryte pokoje (za wodospadem w City, pod piramidą w Desert, w kraterze wulkanu), 1 spawn sekretnej postaci, easter egg „PAPOI!” |

Na grafice Papas City ma próg 5K, ale brief mówi, że to świat startowy, więc przyjmuję 0.

## 4. Postacie (25, 7 rzadkości)

Wygląd na bazie Twojej planszy. Model z Partów: kartonik w kolorze postaci, 7–9 frytek, duże oczy z kul, usta z części/SurfaceGui, białe rękawiczki, buty i akcesorium charakterystyczne dla postaci. Każda ma animację proceduralną (bujanie, skoki, obrót, drżenie) i efekt zależny od rzadkości.

| # | Postać | Rzadkość | Świat | Cena | $/s |
|---|---|---|---|---|---|
| 1 | Papa Frita Clásica | Común | City | 25 | 1 |
| 2 | Papa Frita Salada | Común | City | 60 | 2 |
| 3 | Papa Frita Ketchup *(nowa)* | Común | City | 120 | 4 |
| 4 | Papa Frita Feliz | Poco Común | City | 300 | 9 |
| 5 | Papa Frita Triste | Poco Común | City | 600 | 16 |
| 6 | Papa Frita Dormilona *(nowa)* | Poco Común | City | 1 200 | 30 |
| 7 | Papa Frita Dorada | Rara | Desert | 5 000 | 110 |
| 8 | Papa Frita Momia *(nowa)* | Rara | Desert | 9 000 | 190 |
| 9 | Papa Frita Plátano | Épica | Desert | 20 000 | 400 |
| 10 | Papa Frita Cool | Épica | Desert | 35 000 | 650 |
| 11 | Papa Frita Helada | Rara | Frozen | 60 000 | 1 000 |
| 12 | Papa Frita Musical | Épica | Frozen | 110 000 | 1 700 |
| 13 | Papa Frita Gigante | Épica | Frozen | 200 000 | 2 900 |
| 14 | Papa Frita Ninja | Legendaria | Frozen | 400 000 | 5 200 |
| 15 | Papa Frita Explosiva | Legendaria | Volcano | 900 000 | 10 500 |
| 16 | Papa Frita Lava *(nowa)* | Legendaria | Volcano | 1 600 000 | 17 000 |
| 17 | Papa Frita Elegante | Legendaria | Volcano | 2 800 000 | 27 000 |
| 18 | Papa Frita Diabólica | Secreta | Volcano | 6 000 000 | 52 000 |
| 19 | Papa Frita Alien | Mítica | Space | 12 000 000 | 90 000 |
| 20 | Papa Frita Galáctica *(nowa)* | Mítica | Space | 25 000 000 | 165 000 |
| 21 | Papa Frita Cohete | Secreta | Space | 50 000 000 | 300 000 |
| 22 | Papa Frita del Futuro | Secreta | Space | 90 000 000 | 500 000 |
| 23 | Papa Frita Taco | Secreta | event *Viernes* | 15 000 000 | 140 000 |
| 24 | Papa Frita Fantasma | Secreta | sekretny pokój | — (znalezisko) | 75 000 |
| 25 | El Rey de las Papas | Secreta | event *Secret Fry* | 150 000 000 | 900 000 |

Pięć nowych postaci (*nowa*) to moje propozycje, żeby było 25. Na planszy jest 20.

Szanse na taśmociągu w danym świecie: Común 60%, Poco Común 28%, Rara 9%, Épica 2.5%, Legendaria 0.45%, Mítica 0.05%. Secretas wypadają tylko z eventów i sekretów.

Efekty rzadkości: Común brak · Poco Común zielony ring · Rara niebieskie iskry · Épica fioletowa aura · Legendaria złote promienie i ogień · Mítica różowa poświata + orbitujące gwiazdki · Secreta tęczowy shimmer + dźwięk przy pojawieniu.

## 5. Taśmociąg

- Postać spawnuje się na początku pasa i jedzie (serwer przesuwa CFrame, klienci interpolują). Nad nią billboard: nazwa, rzadkość (kolor), cena, $/s.
- Kupno przez ProximityPrompt „Buy” (serwer sprawdza monety, dystans, wolny slot i to, czy postać jest jeszcze na pasie). Kupiona postać jest niesiona nad głową, a do bazy wraca po dojściu albo automatycznie po 60 s.
- Postać znika po dojechaniu do końca pasa. Max 8 postaci naraz na pasie.

## 6. Kradzież (cała logika na serwerze)

- Prompt „Steal” (hold 2.5 s) działa tylko w cudzej bazie, bez aktywnego Locka, gdy złodziej nic nie niesie i nie ma cooldownu (30 s).
- Złodziej niesie postać: WalkSpeed −25%, czerwony highlight, nad głową „LADRÓN!”. Właściciel dostaje alert na ekranie i strzałkę do złodzieja.
- Złodziej dociera do swojej bazy → postać przechodzi na niego. Przy śmierci, wyjściu z gry albo dotknięciu przez właściciela postać wraca do właściciela.
- **Lock**: laserowe drzwi na 60 s (rozbudowa do 120 s), potem 60 s cooldownu. Dotknięcie lasera zabija i upuszcza niesioną postać.
- Nowi gracze mają 5 min ochrony bazy po wejściu.

## 7. Baza i ekonomia

- Sloty: start 10, rozbudowy +2 aż do 20. Ulepszenia: *Lock Duration*, *Collect Multiplier* (+10%/lvl), *Offline Earnings* (do 2 h z 25% stawki).
- Personalizacja: kolor bazy (6 palet) i flaga.
- Monety i Speed w formacie 1.2K / 3.4M / 5.6B.
- **Rebirth**: wymaga min. Speedu 1M·(n+1) i monet 10M·(n+1). Resetuje monety, Speed, światy i bieżnie. **Postacie zostają w bazie**. Daje +50% Speedu i +25% dochodu na stałe.
- **Daily rewards**: 7-dniowy cykl (monety → speed boost → losowa postać Rara).
- **Leaderboardy**: Top Speed, Top Coins, Top Rebirths (OrderedDataStore, odświeżanie co 2 min) + leaderstats nad graczami.
- **Index (kolekcja)**: 25 kart, odkryte i nieodkryte, nagroda za skompletowanie każdej rzadkości.

## 8. Eventy (co 8–12 min losowo, ogłoszenie 30 s wcześniej)

| Event | Działanie |
|---|---|
| **¡VIERNES DE PAPAS FRITAS!** | 3 min: ×2 monety, deszcz frytek, niebo zmienia kolor, na taśmie pojawia się Papa Frita Taco. W prawdziwy piątek (UTC) leci co drugi event i daje ×3 |
| **PAPOI INVASION** | 20 dzikich Papa Frit biega po hubie, złapanie daje monety |
| **GOLDEN RAIN** | 2 min: każda postać na taśmach ma 25% szans na wersję złotą (×2 $/s) |
| **SPEED RUSH** | 2 min: ×2 Speed z bieżni i tracku |
| **SECRET FRY** | El Rey de las Papas pojawia się w jednym z sekretnych miejsc na 90 s, z podpowiedzią na ekranie |

## 9. UI (własny styl, bez domyślnego wyglądu Roblox)

Paleta: złoty `#FFC21A`, pomarańcz `#FF8A1F`, ketchup `#E2321F`, krem `#FFF4DE`, brąz `#3A2216`. Font: **Fredoka One** (tytuły, liczby) + **Gotham SSm** (opisy), duże zaokrąglenia, obrys brązem, cienie.

- Na górze: monety, Speed, $/s oraz timer eventu.
- Z lewej przyciski: Shop, Index, Upgrades, Worlds, Rebirth, Daily.
- Okna: Shop (bieżnie), Index (siatka 25 kart), Upgrades (baza), Worlds (5 kart z progami), Rebirth (co tracisz / co zyskujesz), Daily (7 dni).
- Pływające: pasek kradzieży, alert „¡TE ROBAN!”, timer Locka, toasty, banner eventu.
- Animacje: TweenService (pop-in, bounce przy zakupie). UIScale pod telefony, przyciski min. 44 px.

## 10. Architektura kodu

```text
src/
  shared/            -> ReplicatedStorage.Shared
    Config/          (Papas.luau, Worlds.luau, Treadmills.luau, Upgrades.luau, Events.luau, Economy.luau)
    Types.luau, Remotes.luau, Format.luau, Signal.luau, Rarity.luau
    PapaModels/      (budowa 25 modeli z Partów, wspólna dla serwera i UI ViewportFrame)
  server/            -> ServerScriptService.Server
    init.server.luau (bootstrap: init() -> start())
    Systems/
      DataService      (DataStore, session lock, retry, autosave, BindToClose, migracje)
      MapBuilder       (hub, bazy, światy, sekrety, dekoracje)
      PlotService      (przydział baz, sloty, collect, lock, ulepszenia)
      SpeedService     (bieżnie, track, orby, walk speed)
      WorldService     (portale, odblokowania)
      ConveyorService  (spawn, ruch, zakup)
      CarryService     (noszenie postaci, dostarczenie)
      StealService     (kradzież, alerty, zwrot)
      IncomeService    (dochód co 1 s, offline earnings)
      RebirthService, DailyService, LeaderboardService, IndexService
      EventService     (5 eventów)
      RateLimiter
  client/            -> StarterPlayerScripts.Client
    Controllers/       (HudController, ShopUI, IndexUI, WorldsUI, RebirthUI, DailyUI,
                        StealUI, EventFX, PapaAnimator, SpeedFX, SoundController)
    UI/                (komponenty: Button, Card, Window, Toast, ProgressBar, theme)
```

Zasady: każdy RemoteEvent ma sprawdzanie typów + rate limit; serwer nigdy nie przyjmuje kwot ani Speedu od klienta; wszystkie zakupy, kradzieże i nagrody liczy serwer.

## 11. Placeholdery (uczciwie: co będzie zastępcze)

| Asset | v1 | Pełna jakość wymaga |
|---|---|---|
| Postacie 3D | Modele z Partów (styl blokowy-cartoon, rozpoznawalne akcesoria) | Modele w Blenderze (MeshPart) → upload do Roblox |
| Ikony UI | Kształty i tekst w GUI | Grafiki PNG z Twojej planszy → upload jako Decal (asset ID) |
| Dźwięki/muzyka | Puste sloty w `Config/Sounds.luau` | ID z Creator Store (darmowe, licencjonowane przez Roblox). Wybierasz albo wklejam ID po weryfikacji |
| Taniec na evencie | Domyślne emotki Roblox | Własna animacja → upload |
| Logo/thumbnail gry | — | Twoja grafika „Viernes de Papas Fritas” → upload na stronie gry |

## 12. Testy

- Tutaj: **luau-lsp** (pełne `--!strict` z typami Roblox), **Selene**, **StyLua**, testy logiki (ekonomia, losowanie, reguły kradzieży) w **Lune**, `rojo build` do .rbxl.
- U Ciebie w Studio (niezbędne, bo silnika Roblox nie da się tu uruchomić): Play solo + *Test → Start Server, 2 graczy* do kradzieży. Dam checklistę.
- DataStore w Studio działa dopiero po pierwszej publikacji i włączeniu *Game Settings → Security → Enable Studio Access to API Services*.

## 13. Kolejność budowy

1. Fundamenty: config, typy, remotes, DataService, bootstrap.
2. Mapa: hub, wyspa, bazy, 5 światów, sekrety.
3. Bazy + taśmociąg + zakupy + noszenie.
4. System Speed (bieżnie, track, orby, WalkSpeed).
5. Światy i portale.
6. 25 modeli Papa Frit + animacje + efekty rzadkości.
7. Dochód pasywny, collect, ulepszenia bazy.
8. Kradzież + Lock + alerty.
9. Pełne UI.
10. Eventy, rebirth, daily, leaderboardy, index, zapis.
11. Testy statyczne i logiki, poprawki, build `.rbxl`, checklista testów w Studio.

Po każdym etapie: commit + krótki raport (co działa, co wymaga uwagi).
