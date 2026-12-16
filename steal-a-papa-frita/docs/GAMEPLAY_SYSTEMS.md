# Systemy rozgrywki (stan faktyczny w kodzie)

| System | Plik | Reguły |
|---|---|---|
| Pieniądze | `IncomeService`, `PlotService` | każda Papa w bazie co 1 s dodaje `income × etap dorastania × rebirth` do magazynu slotu (max 4 h). Płytka COLLECT przenosi do `coins`. Offline earnings raz przy wejściu. |
| Bazy | `PlotService`, `Map/Base` | 8 działek, przydział przy wejściu. 10 slotów (ulepszenie do 20). Kłódka: lasery dookoła płotu + bramka, zabija obcych, cooldown 60 s. Ochrona nowego gracza 5 min. |
| Postacie | `Config/Papas`, `PapaModels`, `MeshService` | 25 postaci, 22 z modelem 3D (assetId), 3 proceduralne. |
| Dorastanie | `Config/Growth` | Baby → Teen (3 min) → Adult (10 min). Dochód ×1 / ×2,5 / ×5. Ukraść można tylko Baby. |
| Kupowanie | `ConveyorService` | taśma sklepu w strefie Home, losowanie wg wag rzadkości, kupiona Papa niesiona nad głową do bazy. |
| Dzikie rodziny | `WildService` | 4 rodziny w każdej strefie. Przytrzymaj E na maluchu → rodzic goni z prędkością strefy aż do bramy PAPA FRITA (lub 150 s). Złapie → maluch wraca. |
| Kradzież | `StealService`, `CarryService` | E (2,5 s) na cudzej Baby, ucieczka do własnej bazy, alert dla właściciela, właściciel odbija dotykiem. |
| Speed | `SpeedService` | bieżnia w bazie (tick 0,25 s, pozycja sprawdzana na serwerze), żetony na drodze. WalkSpeed = 16 + 9·log10(1+Speed/100), max 60. |
| Strefy | `WorldService`, `Config/Worlds` | brak teleportów do stref. `unlockedWorlds` = strefy, w których jesteś dość szybki. Menu ZONES: GO HOME. |
| Ulepszenia | `Config/Upgrades` | More Space, Longer Lock, Double Harvest, Night Fryer. |
| Rebirth | `RebirthService` | reset monet/Speed/bieżni, Papy zostają, +50% Speed i +25% dochodu na rebirth. |
| Daily | `DailyService` | 7 dni, okno 48 h, cooldown 20 h. |
| Kolekcja | `IndexService` | nagroda za skompletowanie rzadkości. |
| Eventy | `EventService` | co 8–12 min: Viernes, Invasion, GoldenRain, SpeedRush, SecretFry. |
| Sekrety | `SecretService`, `MapBuilder` | pokój za wodospadem (PAPOI!), piramida z Forgotten Papa, krater wulkanu (spawn Ultimate Papa). |
| Ranking | `LeaderboardService` | OrderedDataStore, 3 tablice na placu. |
| Koło losowania | — | **nie istnieje w grze**, więc nie zostało przebudowane. |
