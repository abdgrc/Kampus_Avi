# Campus Quest - Architecture & Design Patterns

## 1. Architectural Pattern: MVVM + Layered Architecture
The project is strictly divided into three layers under `lib/`:

- `lib/domain/`: Pure Dart business logic, entities, value objects, GoF patterns, and repository interfaces. **ZERO Flutter or SQLite imports allowed.**
- `lib/data/`: Concrete implementations of repository interfaces using SQLite (`sqflite` / `sqflite_common_ffi`), database schema, and mappers.
- `lib/presentation/`: Flutter UI (Views), ViewModels (`ChangeNotifier`), pixel-art widgets, audio/effects controllers, and QR scanner UI.

## 2. Persistence Pattern: Repository
- `GameSessionRepository` (interface in `lib/domain/repositories/`)
- `SqliteGameSessionRepository` (implementation in `lib/data/repositories/`)
- `InMemoryGameSessionRepository` (fake implementation in `test/` for fast unit testing)

## 3. GoF Design Patterns (Individual Project: 4 Mandatory + 1 Bonus/Utility)

### A. Builder (Creational)
- **Problem:** Building a 5-task scenario with groups and prerequisite graphs safely.
- **Role:** `ScenarioBuilder` constructs the `Scenario` step-by-step and validates on `build()`: rejects duplicate task IDs, unknown prerequisite references, and cyclic dependencies (DFS cycle detection).

### B. Composite (Structural)
- **Problem:** Treating individual tasks and named task groups uniformly to compute completion percentages.
- **Role:** `QuestComponent` (abstract), `TaskLeaf` (individual task), `TaskGroup` (named group like "Gölgedeki İzler", "Büyük Yüzleşme"). Group hierarchy is strictly decoupled from task prerequisites.

### C. State (Behavioral)
- **Problem:** Enforcing allowed/forbidden actions across task lifecycle without sprawling `if-else` chains.
- **Role:** `TaskState` (interface) with concrete states: `LockedState`, `ReadyState`, `InProgressState`, `CompletedState`. Controls scanning, hint requests, and answer submissions.

### D. Observer (Behavioral)
- **Problem:** Decoupling domain events (task completed, clue discovered, score updated) from UI, Clue Log, and notifications.
- **Role:** `GameEventPublisher` (Subject) and `GameEventListener` (Observer). Events are published ONLY after successful persistence.

### E. Adapter (Structural - Bonus / Cross-Platform Utility)
- **Problem:** Unifying camera-based QR scanning (`mobile_scanner`) and manual station-code entry (for Windows/emulator testing) behind a single domain contract.
- **Role:** `StationCodeInputAdapter` adapts raw QR payloads or manual text into a normalized `StationScanResult`.

## 4. Planned Folder Structure
```text
lib/
  domain/
    entities/
    patterns/
      builder/
      composite/
      state/
      observer/
      adapter/
    repositories/
    services/
  data/
    database/
    repositories/
    seed/
  presentation/
    theme/
    viewmodels/
    views/
    widgets/
