/// Stored by name, never by ordinal, so schema upgrades remain safe.
enum SyncStatus { synced, pendingCreate, pendingUpdate, pendingDelete }
