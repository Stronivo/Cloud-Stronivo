# System UI

Całe UI jest budowane z kodu: `src/client/UI/`.

| Plik | Rola |
|---|---|
| `Theme.luau` | paleta, fonty, rogi, czasy animacji, `shade()` / `tint()` |
| `Components.luau` | `screen`, `glass`, `sheen`, `icon`, `button`, `chip`, `squish`, `progressBar`, `isCompact` |
| `Windows.luau` | okna modalne: przyciemnione tło (klik = zamknij), nagłówek w kolorze sekcji z ikoną, okrągły X |
| `Sections.luau` | 6 sekcji gry: id, etykieta, tytuł okna, kolor, ikona (wspólne dla menu i okien) |

## Kierunek wizualny

- **HUD:** ciemne, półprzezroczyste „szkło” (`Ink`, przezroczystość 0,18) z cienką jasną krawędzią.
- **Okna:** jasne tło (`Surface`), białe karty z cienką linią (`Line`), akcent sekcji tylko w nagłówku,
  pasku z lewej strony karty i przycisku.
- **Typografia:** Builder Sans (ExtraBold w nagłówkach i liczbach, Bold w etykietach, Medium w opisach).
- **Przyciski:** kolor sekcji z gradientem (jaśniejsza góra) i ciemniejszą obwódką; hover 1,05, wciśnięcie 0,94
  (skala, więc układ się nie przesuwa); wyłączone = szary + przygaszony tekst.
- **Ikony:** emoji na kolorowych krążkach (sklep 🛒, kolekcja 📖, ulepszenia 🔧, strefy 🗺️, rebirth 🔄,
  nagrody 🎁, strefy mają własne: 🌾 🏙️ 🌵 🍭 ❄️ 🍄 🌴 🌋).
- **Kolory sekcji:** Shop pomarańczowy, Collection niebieski, Upgrades zielony, Zones fioletowy,
  Rebirth czerwony, Daily złoty. Poza tym tylko neutralne.

## Elementy

- **Pigułki walut** (góra, środek): $, Speed, $/s; liczby animują się do nowej wartości, pigułka „podskakuje” przy wzroście.
- **Menu:** kafelki 66 px (na telefonie ok. 50 px po skalowaniu). Komputer: szyna 2×3 po lewej. Telefon:
  blok 3×2 w lewym górnym rogu (joystick zostaje wolny). Czerwona kropka, gdy czeka nagroda dzienna albo
  nagroda kolekcji. Menu leży nad przyciemnieniem, więc przełącza okna jednym kliknięciem.
- **Toasty:** prawy górny róg, ciemne szkło z kolorowym paskiem rodzaju (info/good/bad/money/rare), najnowszy na górze.
- **Kolekcja:** filtry (ALL, OWNED, każda rzadkość), pasek „DISCOVERED x / 25”, karty z modelem 3D na tle w kolorze
  rzadkości, pigułka rzadkości, dochód; nieodkryte jako sylwetki. Na dole nagrody za komplet rzadkości.
- **Daily:** 7 kart (dzień, ikona, nagroda); odebrane na zielono ze znacznikiem, dzisiejsza złota, pasek serii,
  licznik do następnej, pulsujący przycisk CLAIM gdy gotowe.
- **Rebirth:** trzy karty (tracisz / zachowujesz / zyskujesz) i paski postępu Speed i gotówki do wymagań.
- **Skalowanie:** jeden `UIScale` na ScreenGui (0,75–1,25 wg rozmiaru ekranu). Na telefonie okna zajmują prawie cały ekran.
