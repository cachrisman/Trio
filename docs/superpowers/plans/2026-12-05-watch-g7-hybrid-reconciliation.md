# Watch G7 hybrid reconciliation — implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild the fork's watch G7 and complication patches (04, 09) and their dependents on top of upstream #1809 and a merged G7SensorKit, then deploy to TestFlight.

**Architecture:** Upstream's `WatchCGMHost` + `G7CGMManager` is the only sensor owner on the watch. One added call in `WatchCGMHost`'s new-data path feeds a new fork file, `WatchReadingIngest`, which drives the fork's existing history store and complication data store. Everything else in patch 09 is ported onto upstream's file layout and reads from those two stores.

**Tech Stack:** Swift / SwiftUI / WidgetKit (watchOS 10.6+, iOS), LoopKit, G7SensorKit (fork), WatchConnectivity, HealthKit; patch stack tooling in `Trio-dev/scripts`.

**Spec:** `docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md` (approved 2026-12-05). Project: TRIO-136.

## Global Constraints

- Patches change only via `scripts/mid-stack-update.sh` from `Trio-dev` on `dev`; patches that add files pass `--extra-files`; no hand-edited patches; no `project.pbxproj` edits.
- `scripts/patch-audit.safety-paths` and `scripts/patch-audit.waivers` are never edited; an audit FAIL is a hard stop reported to the operator.
- No `xcodebuild`, no routine `ci/local-build.sh` (AGENTS.md rule 10). Swift tests are written and statically reviewed here; they run in Xcode or the requested deploy build (Task 12). Verification per task = full diff review vs base (deletions listed) + `scripts/patch-test.sh` where the stack is touched.
- `mid-stack-update.sh`, `patch-test.sh`, `ci/local-build.sh`, `repin-g7.sh` need `dangerouslyDisableSandbox: true`.
- Code is written through task-relay offloads (`task-relay implement --task <KEY> …`, claude backend); diverse reviews through codex-work, `--model gpt-5.6-terra --effort high`. Never bypass the gate.
- Commits: Trio and Trio-dev — plain `git commit` through a private index, operator approves Touch ID. G7SensorKit (`agent.signing=deny`) — operator signs. Nobody but the operator pushes; a push the operator asks for in chat is per instance.
- G7SensorKit is edited only in `~/Code/personal/health/diabetes/G7SensorKit`.
- Insulin-dosing code is hard-class. Kept dosing-adjacent changes are exactly `isPhoneCommandUnavailable` and the `isColdStart` refresh gate (spec §8); both go to the operator for review.
- TRIO-101 iOS start-delay is not carried over; upstream #149 behaviour wins.
- "Read on Apple Watch" keeps upstream's default (off).
- Nothing from the fork's old watch storage is migrated (spec §7).

## Review Focus

1. **Same reading from watch and phone.** A G7 reading arriving directly and again via the phone (same sensor timestamp, dates ≤ 1 s apart) is one history entry and one chart point. → Task 6.
2. **Sensor change.** After a new sensor starts, its readings (sensor timestamp restarting near 0) are never deduped against the old sensor's. → Task 6.
3. **In-place upgrade with old caches.** A watch upgraded from the current build, with the fork's history file, snapshot and `g7ActiveSensorName`/`g7ActivationEpoch` keys present, never shows an old reading as fresh and clears the old keys. → Task 6.
4. **Watch reading switched off while running.** Complications and the app fall back to phone readings; nothing keeps showing the last direct reading as fresh. → Task 7.
5. **Phone unreachable while treatments are open.** Bolus and carb buttons are disabled while the phone is unreachable and come back when it returns. → Task 9 (operator review).

---

### Task 1: Working branch and baseline

**Files:** none changed; creates worktree `~/Code/personal/health/diabetes/Trio-g7hybrid` on branch `feature/watch-g7-hybrid`.

- [ ] **Step 1:** Create child tasks under TRIO-136 for Tasks 2–12 (`task-relay tasks new --parent <TRIO-136 uid> --kind code …`, each with ACs from its task below).
- [ ] **Step 2:** `git worktree add ../Trio-g7hybrid -b feature/watch-g7-hybrid dev` from `Trio-dev` (sandbox off). Do not reuse the shared `Trio` worktree.
- [ ] **Step 3:** In the new worktree, apply patches in order with `git am --3way` until the first failure; record which apply (expected: 01–03 apply, 04 fails).
- [ ] **Step 4:** Record the apply results on TRIO-136's body. Expected output: a list naming each patch and `applied` / `failed at <file>`.

### Task 2: Merge upstream G7SensorKit into the fork

**Files (in the G7SensorKit clone):** `G7SensorKit/BluetoothManager/G7BluetoothManager.swift`, `G7SensorKit/BluetoothManager/G7PeripheralManager.swift`, `G7SensorKit/G7Sensor.swift`, `G7SensorKitUI/Views/G7SettingsView.swift` (exact paths from `git merge-tree` output).

**Interfaces:**
- Produces: fork `main` containing b44b00bf; still exports `G7Telemetry`, `diagnosticsSnapshot` / `G7BLEDiagnosticsSnapshot`, public `noteLatestReading`, public `recheckAcquisition()` (now forwarding to `ensureConnectionActiveOrPending`).
- Removes (only if no caller remains after Task 6): passive `G7Sensor(sensorID:)`, `G7BackgroundHints`, `requestCentralReinit`.

- [ ] **Step 1:** `git remote add loopandlearn https://github.com/loopandlearn/G7SensorKit.git` (if absent), fetch `trio-next-dev`, confirm it contains b44b00bf.
- [ ] **Step 2:** On branch `merge/trio-next-dev-b44b00bf` from `main`: `git merge --no-commit b44b00bf`.
- [ ] **Step 3:** Resolve `G7Sensor.swift`: take upstream `.identify` (#145); `recheckAcquisition()` calls `ensureConnectionActiveOrPending`.
- [ ] **Step 4:** Resolve `G7PeripheralManager.swift`: upstream #138 `startEarlySetup` / `awaitDiscovery` as the flow; re-add fork timeouts/retries only where upstream has none on that call.
- [ ] **Step 5:** Resolve `G7BluetoothManager.swift`: upstream `resumeAfterLinkEnded` / `holdLink` and #149 start behaviour; drop TRIO-101 start-delay; keep fork telemetry hooks and backfill. Any fork watchdog or central reinit that would cancel a live link held by the other device is removed.
- [ ] **Step 6:** Resolve `G7SettingsView.swift`: fork sections placed inside #114's layout.
- [ ] **Step 7:** Static review: `git diff b44b00bf` lists only fork additions on top of upstream; write the list of every upstream line the fork still overrides, with reason, into the child task body.
- [ ] **Step 8:** Diverse review (codex-work) of the merge; fix HIGH/MEDIUM; record verdicts.
- [ ] **Step 9:** Operator commits the merge (deny repo) and merges the branch into `main`.

### Task 3: Push and repin

- [ ] **Step 1:** Ask the operator in chat to push G7SensorKit `main` (or push on their explicit yes for that commit).
- [ ] **Step 2:** From `Trio-dev` on `dev`: `./scripts/repin-g7.sh` (sandbox off). Expected: `on origin … no push needed`, both SHA sites in patch 02 rewritten, base side rewritten to b44b00bf.
- [ ] **Step 3:** In `Trio-g7hybrid`, re-apply 01–02 and confirm the submodule pointer is the new fork commit.
- [ ] **Step 4:** Commit patch 02 in `Trio-dev`.

### Task 4: Re-port patch 05 (watch error reporting)

**Files:** `Trio Watch App Extension/App/TrioWatchApp.swift`, `Trio Watch App Extension/Helper/WatchLogger.swift`, create `Trio Watch App Extension/WatchErrorReporter.swift` (keep the patch's own location unless upstream moved its neighbours — then `Helper/`), `Trio/Sources/Logger/Watch/WatchCrashlyticsForwarder.swift`, `Trio/Sources/Logger/Watch/WatchLogIngest.swift`.

- [ ] **Step 1:** Re-apply the patch's hunks onto the moved files; re-port the ~10-line `TrioWatchApp` init / `onChange` change onto upstream's `App/TrioWatchApp.swift`.
- [ ] **Step 2:** Static review: diff vs the old patch shows the same behaviour, paths only changed.
- [ ] **Step 3:** Commit on `feature/watch-g7-hybrid`.

### Task 5: Re-port patch 16 and the `TrioApp` half of patch 10

**Files:** `Trio/Sources/Modules/Treatments/View/TreatmentsRootView.swift` (16); `Trio/Sources/Application/TrioApp.swift` (10).

- [ ] **Step 1:** 16: re-anchor the hunk around upstream's `mealTimeReminderRow`; behaviour unchanged.
- [ ] **Step 2:** 10: re-apply the `TrioApp` guard around upstream's `MealTimeReminderService` resolution, using the same resolve pattern the patch already uses for its neighbours.
- [ ] **Step 3:** Operator review of 16 (`bolusAdjustmentBinding`, `$state.externalInsulin` unchanged). Record as an operator AC.
- [ ] **Step 4:** Commit.

### Task 6: Reading seam, history store and data store (core of patch 09)

**Files:**
- Create: `Trio Watch App Extension/Devices/WatchReadingIngest.swift`
- Modify: `Trio Watch App Extension/Devices/WatchCGMHost.swift` (one call in `cgmManager(_:hasNew:)` `.newData` branch, before `WatchState.shared.applyOwnReadings`)
- Port: `Trio Watch App Extension/WatchGlucoseHistoryStore.swift`, `Trio Watch Shared/TrioComplicationDataStore.swift`, `Trio Watch Shared/GlucoseComplicationSnapshot.swift`, `Trio Watch App Extension/WatchGlucoseColorComputer.swift`
- Delete from the patch: `Trio Watch App Extension/G7WatchSensorAdapter.swift` and every call into it
- Test: `Trio Watch App Tests/Unit Tests.swift`

**Interfaces:**
- Produces:
  - `struct G7ReadingIdentity: Codable, Equatable { let sensorID: String; let sensorTimestamp: Int; init?(syncIdentifier: String) }` — parses `"<activationHours> <sensorID> <timestamp>"`; returns nil for `"invalid"` or malformed.
  - `StoredGlucoseReading`: field `sequence: Int?` replaced by `identity: G7ReadingIdentity?`; dedupe in `mergeInMemory` = dates within 1 s AND (either identity nil OR identities equal). Source strings stay `"ble" | "wc" | "hk"`.
  - `TrioComplicationSnapshot.sequence` replaced by `identity: G7ReadingIdentity?`; `TrioComplicationDataSource.g7DirectBLE` kept as the source for watch-direct readings.
  - `@MainActor enum WatchReadingIngest { static func ingestOwn(_ samples: [NewGlucoseSample]); static func clearLegacyState() }` — `ingestOwn` does what the adapter's `drainPendingEGVTailIfAny` did (history insert, snapshot build, `TrioComplicationDataStore.shared.save(_, triggerReload: true, minInterval: 5)`), minus the adapter's session/slot counters; skips `wasUserEntered` samples.
- `clearLegacyState()` removes `G7WatchAdapter.*` UserDefaults keys and `g7ActiveSensorName` / `g7ActivationEpoch`; called once at launch.

- [ ] **Step 1: Write the failing tests** in `Unit Tests.swift`:
  - `testIdentityParsesSyncIdentifier`: `G7ReadingIdentity(syncIdentifier: "473112 ABC123 86400")` == `(sensorID: "ABC123", sensorTimestamp: 86400)`; `"invalid"` → nil.
  - `testSameReadingFromWatchAndPhoneIsOneEntry`: insert a `"ble"` reading with identity and a `"wc"` reading 1 s later with nil identity → one entry, the `"ble"` one kept.
  - `testNewSensorReadingsNotDedupedAgainstOld`: two `"ble"` readings, same epoch second, identities `(A, 300)` and `(B, 300)` → two entries.
  - `testLegacyKeysClearedAndNoStaleFresh`: seed `g7ActiveSensorName`, `g7ActivationEpoch`, a snapshot with `readingDate` 20 min old → after `clearLegacyState()` keys absent; `TrioComplicationDataStore` reports the snapshot as stale.
- [ ] **Step 2:** Static check that each test fails against the old types (they reference `identity`, which doesn't exist yet).
- [ ] **Step 3:** Implement the interfaces above; port the two stores onto upstream's layout; insert the one-line hook in `WatchCGMHost`; call `clearLegacyState()` from `App/TrioWatchApp.swift` launch.
- [ ] **Step 4:** Make upstream's shown reading and the fork's snapshot agree: when `WatchState.newestReadingIsOwn` is true the data store's newest snapshot is the same reading (same date); write `testAppAndComplicationAgreeOnNewest`.
- [ ] **Step 5:** Static review: grep the worktree for `G7WatchSensorAdapter`, `G7Sensor(sensorID`, `G7BackgroundHints`, `requestCentralReinit`, `g7Sequence` → no hits outside removed code. Report the G7SensorKit APIs now unused back to Task 2 Step-removal.
- [ ] **Step 6:** Commit.

### Task 7: Complications inside upstream's system (patch 04 folded in)

**Files:** upstream `Trio Watch App Extension/ComplicationState.swift`, `ComplicationViews.swift`, `Trio Watch Complication/TrioWatchComplication.swift`; port `Trio Watch Complication/GlucoseBobbleComplication.swift`; phone-side kind list / settings wherever upstream defines its five kinds (`Trio/Sources/Modules/WatchConfig/...`, `WatchStateTransport`); `Trio Watch App Tests/Unit Tests.swift`, `TrioTests/WatchComplicationTests.swift`.

**Interfaces:**
- Consumes: `TrioComplicationDataStore.latestSnapshot()`, `contentKey(forKind:snapshot:)`, `glucoseBobbleComplicationKind`.
- Produces: a sixth complication kind `glucoseBobble` in upstream's kind enum, rendered by `GlucoseBobbleComplication`, configured through upstream's slot settings. Fork `GlucoseBobbleComplicationSettings` model, view and `WatchMessageKeys.glucoseBobbleComplicationSettings` are removed unless upstream's slot settings cannot carry font size / weight / ring width — then they stay, scoped to the Bobble.

- [ ] **Step 1: Tests:** `testBobbleKindListedWithUpstreamKinds` (kind enum has 6 cases incl. `glucoseBobble`); `testDirectReadingOffFallsBackToPhone` (watch reading disabled → shown reading and complication snapshot come from phone readings, last direct snapshot marked stale once older than `ownReadingFreshFor`).
- [ ] **Step 2:** Compare fork TRIO-118/120/126 gating with upstream `staleTransitionDates` / `loopFreshnessTransitionDates`; write the comparison (gate → covered by upstream? keep?) into the child task. Port only uncovered gates and the tests that describe them.
- [ ] **Step 3:** Implement the Bobble kind and kept gates; port the cold-start snapshot fallback.
- [ ] **Step 4:** Static review; commit.

### Task 8: Telemetry, diagnostics, sleep mode, HealthKit fallback

**Files:** port `WatchTelemetryRing.swift`, `Helper/WatchResidentTelemetry.swift`, `Views/WatchDiagnosticsView.swift` (→ `Views/Diagnostics/`), `ComplicationLogForwarder.swift`, `Trio Watch Shared/ComplicationLogBuffer.swift`, `WatchLogger+Legacy.swift`, `Trio/Sources/Services/SleepMode/*`, `Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift`, `Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift`, `Trio/Sources/Logger/Watch/WatchLogEntry.swift`, HealthKit observer code from 09's `ExtensionDelegate.swift` / `WatchState.swift` (→ `App/TrioWatchAppDelegate.swift`, `State/WatchState.swift`); tests `TrioTests/SleepModeProviderTests.swift`.

**Interfaces:**
- Consumes: `WatchCGMHost.shared.cgmManager` (as `G7CGMManager` for `diagnosticsSnapshot`), `G7Telemetry`.
- Produces: diagnostics page reachable from upstream's main view (entry point the implementer picks; record where); kill switches only for fork layers (ingest, gating, HealthKit fallback, sleep throttle).

- [ ] **Step 1:** Port telemetry ring and diagnostics, re-pointed at the watch's own `G7CGMManager`; drop adapter-session fields (slot counters, extended-session state).
- [ ] **Step 2:** Stall recovery: keep only what upstream's 60 s acquisition backstop doesn't do; list what was dropped and why in the child task.
- [ ] **Step 3:** Port sleep mode + Focus filter and its tests unchanged in behaviour.
- [ ] **Step 4:** Port the HealthKit observer (TRIO-113 launch registration) into upstream's app delegate.
- [ ] **Step 5:** Static review; commit.

### Task 9: Phone side and the two kept dosing-adjacent changes

**Files:** `Trio/Sources/Services/WatchManager/AppleWatchManager.swift`, `ComplicationFastPathPolicy.swift`, `ComplicationTransferAgeGate.swift`, `Trio/Sources/Models/WatchState.swift`, `Trio/Sources/Models/WatchMessageKeys.swift`, `Trio/Sources/Modules/WatchConfig/*`; watch `State/WatchState.swift`, `Views/Main/TrioMainWatchView.swift`; tests `TrioTests/ComplicationFastPathPolicyTests.swift`, `TrioTests/ComplicationTransferAgeGateTests.swift`.

**Interfaces:**
- Consumes: upstream `scheduleWatchStatePush`, `WatchStateTransport`.
- Produces: fast path and age gate wired into `scheduleWatchStatePush`; transfer pruning on upstream's transport. The fork no longer sends its own glucose range / color scheme / ring stops.

- [ ] **Step 1:** Port policy and age gate unchanged; port their tests unchanged.
- [ ] **Step 2:** Wire them into `scheduleWatchStatePush` / `WatchStateTransport`; remove fork sends that duplicate upstream keys.
- [ ] **Step 3:** Port `isPhoneCommandUnavailable` onto upstream `TrioMainWatchView` treatment buttons; port the `isColdStart` gate onto upstream's `handleReachabilityChange`. Nothing else in watch treatment code changes. Test `testTreatmentButtonsDisabledWhilePhoneUnreachable`.
- [ ] **Step 4:** Operator review of Step 3's diff (hard-class); record as operator AC.
- [ ] **Step 5:** Commit.

### Task 10: Patches 10 (`AppleWatchManager` half), 13 and 20

**Files:** per patch lists — 10: `AppleWatchManager.swift`; 13: `TrioApp.swift`, `DynamicGlucoseColor.swift`, `GlucoseHueColor.swift`, `WatchGlucoseObject.swift`, `AppleWatchManager.swift`; 20: its 12 files with `WatchNotificationHandler` at `Alarms/`.

- [ ] **Step 1:** 10: keep the `.activated` guard and the `retryConnection` removal on upstream's session code; drop the rest; list what was dropped.
- [ ] **Step 2:** 13: rebuild on upstream's `glucoseRange*` keys; no duplicate keys.
- [ ] **Step 3:** 20: apply the nine clean files; remap `WatchNotificationHandler`; turn the duplicate `session(_:didReceiveMessage:replyHandler:)` into a branch inside upstream's handler calling `handleLogCarbsRequest`. Operator review of `handleLogCarbsRequest`, `logCarbsRequired` / `handleLogCarbsResponse`, `sendLogCarbsRequest`.
- [ ] **Step 4:** Commit.

### Task 11: Regenerate the stack and verify

- [ ] **Step 1:** From `Trio-dev` on `dev`, regenerate each changed patch with `mid-stack-update.sh --from-feature-branch --feature-branch feature/watch-g7-hybrid --force-from-feature-branch "TRIO-136 hybrid rebuild: history diverged from upstream #1809" --extra-files "<new files>"` in stack order. After each, check `Files in patch: N` matches the feature-branch file count and grep the patch for each new file.
- [ ] **Step 2:** `./scripts/patch-test.sh`. Expected: all patches apply, audit PASS. Any audit FAIL: stop and report.
- [ ] **Step 3:** Full diff vs base for each regenerated patch; deletions listed and explained in TRIO-136.
- [ ] **Step 4:** Diverse review (codex-work, gpt-5.6-terra, high) over the regenerated patches; triage per the review-round rule; record verdicts.
- [ ] **Step 5:** Commit patches in `Trio-dev` (private index, Touch ID).

### Task 12: Deploy and soak

- [ ] **Step 1:** Create the build project (ask first), then `ci/local-build.sh --task <KEY> --include-untracked` in the background (sandbox off); follow the watchdogs skill while it runs.
- [ ] **Step 2:** On TestFlight install: operator turns on "Read on Apple Watch", re-adds the Bobble.
- [ ] **Step 3:** Soak ≥ 3 days on one sensor; BetterStack: phone G7 miss rate within 2 percentage points of the same sensor before; watch direct readings arriving; no complication shows a reading past freshness as fresh.
- [ ] **Step 4:** TRIO-115 AC-4: watch bolus and carb entry work; an entry older than 2 min is refused.
- [ ] **Step 5:** Move tasks to `review`.
