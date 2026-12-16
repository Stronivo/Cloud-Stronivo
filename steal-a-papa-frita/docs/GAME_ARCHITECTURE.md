# Architektura

```
src/shared  (ReplicatedStorage.Shared)   konfiguracja, typy, Layout, PapaModels, Remotes, Format
src/server  (ServerScriptService.Server) init.server.luau + Systems/* + Map/* + Util/*
src/client  (StarterPlayerScripts.Client) init.client.luau + Controllers/* + UI/* + State
```

## Bootstrap

- **Serwer** (`init.server.luau`): `Remotes.setup()`, potem `require` każdego modułu z `Systems/`,
  `init()` wszystkich (najpierw `MeshService`, `MapBuilder`, `DataService`), potem `start()`
  wszystkich w osobnych wątkach. Błąd jednego systemu nie zatrzymuje reszty (pcall + warn).
- **Klient** (`init.client.luau`): to samo dla `Controllers/`.

## Przepływ danych

- Jedynym źródłem prawdy jest serwer. `DataService` trzyma `PlayerData` (`Shared/Types.luau`),
  zapisuje go w DataStore (session lock, UpdateAsync, autosave, BindToClose, migracje).
- Systemy zmieniają dane i wołają `StateService.markDirty(player)`. StateService wysyła klientowi
  `ClientState` (RemoteEvent `StateChanged`, throttling). Klient: `State.observe(fn)`.
- Klient → serwer wyłącznie przez remotes z `Shared/Remotes.luau`. Każdy remote ma walidację typu
  i `RateLimiter` po stronie serwera.
- Mapa powstaje w `MapBuilder.init()` (serwer) do `Workspace.PapaMap`. Inne systemy czytają
  referencje z `MapBuilder` (plots, conveyors, familySpots, secretSpots…) dopiero po `init()`.
- Efekty wizualne świata (animacje maskotki, obracające się elementy, dorastanie, żetony) liczy
  klient, bez ruchu sieciowego.
- `Workspace.StreamingEnabled = true`: klient dostaje tylko pobliską część mapy.
