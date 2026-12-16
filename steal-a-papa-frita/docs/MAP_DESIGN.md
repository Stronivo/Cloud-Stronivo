# Projekt mapy

Jedna długa, prosta droga (`Shared/Layout.luau`): oś −Z, `s` = odległość od wejścia.

| s | Obszar | Charakter / punkt orientacyjny |
|---|---|---|
| −70…560 | **Home (hub)** | wejście z mostkiem i tablicami PAPA FRITA, 8 baz-domków z podwórkami, taśma sklepu pośrodku, plac z **ogromną animowaną maskotką Papa Frita** na rondzie, Shop, Rebirth, Papas City (kolekcja), rankingi, brama PAPA FRITA z dwiema figurami |
| 560…860 | **Frytkowa Dolina** (`Farm`) | miasteczko: domki, frytkowe budki z markizami, stodoła, wiatrak, pola, strumień z mostkami; pokój za wodospadem |
| 860…1160 | **Frytkowe Miasto** (`City`) | wieżowce z oknami i neonowymi szyldami frytek, billboardy, skrzyżowanie z pasami, samochody, latarnie, restauracja z wielką frytką |
| 1160…1460 | **Pustynia** (`Desert`) | kanion z czerwonych skał (brama-kanion), westernowe miasteczko, palmy, kaktusy, piramida z sekretem |
| 1460…1760 | **Cukierkowa Kraina** (`Candy`) | lizaki, laski cukrowe, żelki, drzewa z waty |
| 1760…2060 | **Lodowa Kraina** (`Frozen`) | lodowy tunel na wejściu, lodowe łuki, zamarznięte jezioro, kryształy, ośnieżone sosny, bałwany |
| 2060…2360 | **Świecące Grzyby** (`Mushroom`) | olbrzymie świecące grzyby, noc |
| 2360…2660 | **Dzika Dżungla** (`Jungle`) | drzewa z lianami, zielone łuki nad drogą |
| 2660…2960 | **Lawowe Imperium** (`Volcano`) | fabryki frytek z kominami i dymem, rury z lawą, ogromne posągi Papa, rzeki lawy, na końcu wulkan ze schodami do krateru |

- Po bokach klify z tarasami, wyższe w głąb mapy; wodospady; „kamienne ziemniaki”.
- Każda strefa: łuk z nazwą, własny materiał drogi i krawężnika, latarnie, drogowskazy, 4 rodziny
  dzikich Pap na łące przy drodze (pas |x| < 62 jest wolny od dekoracji, żeby pościg miał miejsce).
- Przejścia: brama główna, tunel lodowy, brama-kanion pustyni, zmiana oświetlenia (ZoneController
  tweenuje Lighting, Atmosphere i ColorCorrection na wejściu do strefy).
