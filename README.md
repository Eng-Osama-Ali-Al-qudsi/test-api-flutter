# Category Workspace — Week 7 Professional (v3.0.0+4)

An offline-first upgrade of the supplied `test_api_flutter` project. Existing Android package `com.example.test_api_flutter`, GetX routes, login/register, JWT, API configuration and ProblemDetails handling remain in place. Android and Web source projects are included. The default server is `http://testapi13.runasp.net`, as verified in the assignment Swagger; auth routes are `/register`, `/login`, `/refresh`. HTTP is unencrypted and only for disposable classroom accounts.

## Run on Windows / PowerShell

Use Flutter with Dart **3.10 or newer**. From the project root:

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter devices
flutter run
```

For a debug APK:

```powershell
flutter build apk --debug
```

Or use the fail-fast validation script (run from project root):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\verify_week7.ps1 -BuildApk
```

No build_runner step: AppDatabase uses Drift's runtime SQL interface, versioned schema, parameterized queries and transactions. The supplied `pubspec.lock` is the original week-six lockfile; run `flutter pub get` to resolve the new dependencies and regenerate it. Do not delete your original application's local data before syncing it.

### Web

Drift Web requires a matching WASM database binary and worker. The included setup script downloads them from the pinned official Drift 2.35.4 release and verifies the published SHA-256 hashes. The release artifacts are not bundled because the execution environment has no outbound downloads.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare_web.ps1
flutter run -d chrome
# or:
flutter build web
```

For Hive on Web, the setup script is not needed. For a public HTTPS Web build, configure a compatible HTTPS API first: browsers can block mixed content. For local development, use localhost. The server must allow your Web origin and HEAD/GET/POST/PUT/DELETE, Authorization and Content-Type headers, and expose Location if using it for creation IDs. Serve WASM as `application/wasm`. Use one active application instance/tab: cross-tab concurrent writes are not coordinated by this app.

## V3 professional UX

- Arabic/English localization (149 matching translation keys), RTL and LTR, Material localization delegates, and local persistence of language preferences. The settings page is available before and after authentication.
- Light/dark/system themes with GetStorage persistence, compact statistics, fixed bottom add button, category filters by sync state, search by name or ID, sorting, category details and copy name.
- Connection diagnostics, current database engine, server URL, explicit HTTP warning, and app version. Server-provided error text can remain in its original language.
- Name validation follows the documented 100-character category schema. The original offline data model, cache names and account scope are retained.

<!-- BEGIN WEEK7 SCREEN GALLERY -->

## Application screenshots | صور التطبيق

Real Android screenshots of Category Workspace Professional v3.0.0, demonstrating the implemented interface in both languages and themes. Personal email addresses have been masked for public documentation.

<table>
  <tr>
    <td align="center" width="33%"><a href="docs/screenshots/01-login-dark-en.jpg"><img src="docs/screenshots/01-login-dark-en.jpg" width="220" alt="English sign-in screen in dark mode"></a><br><b>01 · Sign in</b><br>English · Dark mode</td>
    <td align="center" width="33%"><a href="docs/screenshots/02-settings-dark-ar.jpg"><img src="docs/screenshots/02-settings-dark-ar.jpg" width="220" alt="Arabic settings screen in dark mode"></a><br><b>02 · Settings</b><br>Arabic · RTL · Dark mode</td>
    <td align="center" width="33%"><a href="docs/screenshots/03-workspace-light-ar.jpg"><img src="docs/screenshots/03-workspace-light-ar.jpg" width="220" alt="Arabic categories dashboard in light mode"></a><br><b>03 · Workspace</b><br>Arabic · RTL · Light mode</td>
  </tr>
  <tr>
    <td align="center"><a href="docs/screenshots/04-logout-confirmation-ar.jpg"><img src="docs/screenshots/04-logout-confirmation-ar.jpg" width="220" alt="Arabic sign-out confirmation dialog"></a><br><b>04 · Sign-out confirmation</b><br>Session and local cache notice</td>
    <td align="center"><a href="docs/screenshots/05-dual-delete-ar.jpg"><img src="docs/screenshots/05-dual-delete-ar.jpg" width="220" alt="Arabic dialog for local-only or permanent category deletion"></a><br><b>05 · Dual deletion</b><br>Local-only or permanent removal</td>
    <td align="center"><b>Screen documentation</b><br><a href="docs/SCREENS.md">Full screen guide / دليل الشاشات</a></td>
  </tr>
</table>

| Screen | Purpose |
| --- | --- |
| Sign in | Authenticate against the classroom API and access the category workspace. |
| Settings | Change language and theme; inspect the storage engine and server reachability. |
| Workspace | View categories, synchronization counters, search and status filters. |
| Sign-out confirmation | Confirm ending the session while retaining the account-scoped local cache. |
| Dual deletion | Choose local-only removal or a queued permanent server deletion. |

The workspace screenshot shows three visible, synchronized categories and zero pending or deleting records at capture time. These screenshots document the running interface; they do not by themselves establish successful offline recovery, rollback, or both storage engines' end-to-end behavior.

<!-- END WEEK7 SCREEN GALLERY -->

## Toggle storage

`lib/main.dart`:

```dart
const bool useHiveStorage = false; // Drift / SQLite
// true = Hive / NoSQL
```

Stop and restart the app after changing the flag. The two engines maintain independent persistent caches and pending queues. Sync and resolve pending operations before switching. They are alternate implementations, not simultaneous replicas; switching does not migrate or erase either database.

## Offline-first behavior

1. Restore the existing authenticated session and open that account's local cache immediately. First-time sign-in/registration needs the server. No fabricated sign-in is allowed.
2. Add/edit/remove is committed to local storage first. Local records have a stable UUID-based key; remote IDs are separate.
3. `sync()` pushes pending operations then pulls/merges a complete category list. It does not overwrite pending edits or tombstones with stale server data. Synced rows absent from a complete server list are removed. Known partial/paginated responses are rejected rather than wiping the cache.
4. The network service monitors connectivity_plus, performs a real unauthenticated HTTP HEAD on the configured API host, checks every 25 seconds while foregrounded, and probes again on resume. GetX `ever` triggers synchronization when reachable again. A manual Sync button and pull-to-refresh are available.
5. Confirmed 4xx rejections roll back to the last confirmed snapshot (create is removed, update/delete restore the previous value). 401 retains pending work while auth is recovered or login is required; 408/425/429/5xx and transport failures are treated conservatively. A DELETE 404 is accepted as already absent. PUT/DELETE are retriable; ambiguous POST is not blindly replayed.
6. If creation may have committed but no usable ID was returned, the record stays pending with a Review creation badge. Verify the server record, then link its exact ID, or confirm no record was created before requeueing. POST idempotency-key support is disabled by default because the live backend contract is unverified. Enable it only if the backend explicitly implements it (`--dart-define=API_IDEMPOTENCY_ENABLED=true`).
7. Local-only removal does not send DELETE; a future pull can restore a server copy. An unsent draft is canceled locally. Pending edits cannot be removed locally until synced, to avoid silent loss. Permanent deletion hides a tombstone and pushes DELETE on connection; unsent creation is canceled without an API call.
8. Account scopes are derived from the server URL and normalized email; pending data remains after logout for that same account. The app serializes sync and local mutations and disables conflicting actions while sync runs. The UI remains scrollable. No background OS sync or cross-device conflict versioning is claimed.

## API configuration (same week-six endpoint)

`lib/core/constants/api_config.dart` supports the original defines and:

```powershell
flutter run --dart-define=API_BASE_URL=http://testapi13.runasp.net --dart-define=API_HEALTH_PATH=/api/Categories
```

HEAD checks reachability, not authorization or database health. 401/403/404/405 demonstrate the configured HTTP server answered. If the server provides a public `/health` endpoint use it. Redirects and 5xx are considered unreachable (browser redirect handling may differ). API GET must supply a complete list; if the API returns pagination, adapt the remote source before production deployment. POST must return a usable category ID in its body or Location header for unattended automatic confirmation.

## Acceptance test on a real device

- Sign in online, load categories; record original names and IDs of disposable test items.
- Enable airplane mode; add two categories, edit an existing one, delete a disposable server record permanently. Check badges and pending counts.
- Force-stop and reopen while offline. Check that all records and tombstones survived.
- Re-enable network, wait for HEAD probe/auto-sync, verify IDs/status against Swagger or a second client. Delete test records afterward.
- Reject a request in a test environment with HTTP 400/403; verify rollback. Check 503/timeout behavior and creation review path.
- Remove a synced category from the device only; confirm no DELETE, then sync to restore it.
- Sign out and into a different account; verify cache separation. Return to original account.
- Sync all pending records before switching to Hive; repeat the flow on Hive and then switch back.

## Security / production boundaries

The live classroom endpoint is HTTP-only in the user's tests; do not deploy real credentials on it. No passwords are stored. The original GetStorage token persistence and the local category databases are not encrypted at rest. The account hash isolates application-level access; it is not encryption. A real production deployment also needs platform secure token storage, encrypted local storage, access-control policies on the server, idempotent creates, pagination/versioned concurrency contracts and integration/device tests. This source release does not claim these server-side capabilities.

See `IMPLEMENTATION_REPORT.md`, `WEEK7_IMPLEMENTATION_REPORT.md` and `WEEK6_IMPLEMENTATION_REPORT.md`. The provided source has not been compiled in the delivery environment because Flutter/Dart and network access are unavailable there.
