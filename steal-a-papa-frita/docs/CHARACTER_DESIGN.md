# Postacie

Styl z planszy „Collection 25 Papa Fritas”: jajowaty żółty ziemniak z trzema zielonymi kiełkami,
duże oczy, rumieńce, błękitna pieluszka-pas, białe rękawiczki, akcesorium charakterystyczne
(kapelusz pirata, opaska ninja, korona…).

- 22 postacie mają wygenerowane modele 3D (`assetId` w `Config/Papas.luau`, ładowane przez
  `MeshService`), El Papador, The Forgotten Papa i Ultimate Papa są proceduralne (`PapaModels`).
- Animacje idle po stronie klienta (`PapaAnimator`): bob, bounce, spin, shake, sway, float, flex,
  dance, sob + machanie rękami.
- Rzadkości (`Shared/Rarity.luau`): Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, każda z kolorem.
- Efekty (`PapaModels.addRarityEffects`): Common nic; Uncommon pojedyncze błyski; Rare iskry i miękkie światło;
  Epic aura pod stopami i unoszące się drobinki; Legendary złote promienie i złota aura; Mythic aura i słup
  światła; Secret tęczowy słup, brokat i biała aura. Postać zawsze pozostaje czytelna (żadnych „świecących kul”).
- Zdobycie nowej postaci: karta „NEW DISCOVERY!” (`ShowcaseController`).
- Strefy (`world`): Dolina = Common, Miasto i Pustynia = Uncommon, Cukierki = Rare,
  Lód = Epic, Grzyby/Dżungla = Legendary, Lawowe Imperium = Mythic.
