 Roblox Backend Framework

Clean, modular, and production-ready server-side architecture built with Luau for Roblox Studio projects.

 Included Architecture & Services

- **PlayerDataService:** Safe DataStore handling with `UpdateAsync`, retry logic, session locking, and data reconciliation.
- **DeveloperProductService:** Reliable and idempotent `ProcessReceipt` purchase handling to guarantee no loss of Robux or duplicate grants.
- **PassiveIncomeService:** Optimized single-loop passive reward engine using precise delta-time accrual logic.
- **EffectsService:** Clean client-server network replication interface for visual & sound effects.
- **MainInit:** Robust server initialization lifecycle manager with graceful shutdown (`BindToClose`) auto-saving.

Key Technical Highlights
- Pure modular structure (`ModuleScript` standard)
- Fully typed using **Luau static types**
- Defensive programming against memory leaks and data corruption
