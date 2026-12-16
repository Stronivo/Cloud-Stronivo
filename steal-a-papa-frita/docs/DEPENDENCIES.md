# Zależności

## Systemy serwera (kto kogo wymaga)

- `MapBuilder` ← prawie wszyscy (plots, conveyors, familySpots, secretSpots, papaFolder, boards).
- `DataService` ← wszyscy, którzy zmieniają dane gracza; po zmianie `StateService.markDirty`.
- `PlotService` ← `ConveyorService`, `WildService`, `StealService`, `SecretService`, `EventService`,
  `DailyService`, `DebugService` (dodawanie/usuwanie Pap w bazie).
- `CarryService` ← `ConveyorService`, `WildService`, `StealService`, `SecretService`, `WorldService`.
- `SpeedService` ← `WorldService` (SpeedChanged), `RebirthService`, `DebugService`.

## Elementy mapy używane przez skrypty (nie zmieniać nazw)

| Element | Kto czyta | Jak |
|---|---|---|
| `Workspace.PapaMap` | klient: Effects, Speed, Steal, Treadmill, PapaAnimator | nazwa folderu |
| `PapaMap.Papas` | PapaAnimator | modele Pap z atrybutem `Anim` |
| `PapaMap.SpeedOrbs` | EffectsController | żetony (obrót, wybuch) |
| `PapaMap.Plots.PlotN` | StealController, TreadmillController | `PrimaryPart`, `TrainingRoom/{Belt,SpeedScreen,TrainingZone}` |
| `NameSign` (w bazie) | PlotService | tekst z nazwą właściciela |
| `Accent` (części bazy) | PlotService | kolor bazy gracza |
| `Laser`, `Door` + atrybuty `OpenCFrame`/`ClosedCFrame` | PlotService | kłódka |
| atrybut `OpenUI` | PromptController | otwiera okno (Shop, Index, Rebirth, Upgrades) |
| atrybut `TeleportTo` | WorldService | sekretne przejścia |
| atrybut `ConveyorBelt` | — | znacznik taśmy |
| `PapaMap.Home.Mascot` | MascotController (klient) | animacja maskotki |
| atrybuty `Spin` / `Pulse` | WorldAnimator (klient) | obracające się / pulsujące elementy świata |

## Remotes (`Shared/Remotes.luau`)

StateChanged, Notify, EventAnnounce, StealAlert, PapaGrew, Effect (s→c); BuyTreadmill, BuyUpgrade,
ToggleLock, Rebirth, ClaimDaily, ClaimIndexReward, TeleportWorld (tylko "Home"), SetBaseColor (c→s);
GetState, GetLeaderboards (RemoteFunction). Bez zmian w tej przebudowie.
