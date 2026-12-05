# Watch G7 and complications: reconciling the fork with upstream #1809 (hybrid)

Date: 2026-12-05. Status: approved by the operator 2026-12-05 ("Approved. Proceed").

## Why

Upstream Trio merged PR #1809 (Dexcom G7 direct to Apple Watch, plus configurable complications) and moved to a newer G7SensorKit (loopandlearn `trio-next-dev` b44b00bf). The fork carries its own answer to the same two problems in patch 04 (Glucose Bobble circular complication) and patch 09 (watch G7, ~14.7k lines). After merging upstream/dev into local `dev`, those patches and several that depend on them no longer apply, so no new build can ship until the stack is reconciled. The goal is a stack that builds on current upstream, keeps the fork's proven watch reliability, telemetry and complication work, and stops fighting every future upstream sync the way patch 09 did in TRIO-115.

## Decision on approach

Three approaches were laid out on 2026-12-05:

- **A. Adopt upstream.** Retire 04/09, re-add only a few small layers. Least sync pain; loses most fork-only features and replaces the fork's G7 reliability work with upstream's untested watch link.
- **B. Keep the fork's version.** Port 04/09 onto upstream's new file layout and leave upstream's watch reading switched off. No behaviour change; two G7 implementations live in the watch target and the large patch keeps conflicting at every sync.
- **C. Hybrid.** Upstream's watch CGM host owns the sensor connection; the fork's layers sit on top of it.

The operator chose C ("Go with your recommendation", 2026-12-05). Everything below builds on that.

## Goals

1. A patch stack that applies cleanly on current upstream/dev, passes `scripts/patch-test.sh` including the deletion audit, and builds and deploys to TestFlight.
2. Upstream's `WatchCGMHost` plus `G7CGMManager` is the only code on the watch that talks to the sensor.
3. These fork features survive, rebuilt on top of upstream's watch reading path:
   - complication reload and freshness gating (TRIO-118/120/126) where upstream lacks an equivalent;
   - 24 h watch glucose history with backfill and the cold-start / snapshot fallback;
   - exact, per-reading dedupe between watch and phone readings;
   - telemetry ring, diagnostics page, kill switches and stall recovery;
   - sleep mode and the Focus filter;
   - the HealthKit fallback (TRIO-113);
   - the phone-side complication fast path, age gate and transfer pruning;
   - the Glucose Bobble, as a sixth complication kind inside upstream's complication system.
4. The fork's G7SensorKit reliability work (timeouts, retries, backfill, telemetry, diagnostics snapshot) keeps running on both phone and watch, because both now use the same `G7CGMManager` from the fork.
5. Patch 09 ends up much smaller and touches upstream files mostly through additions, so future syncs conflict less.

## Non-goals

- Changing anything about how boluses or carbs are calculated, sent, confirmed or refused.
- Keeping the fork's passive watch listener (`G7WatchSensorAdapter`, `G7Sensor(sensorID:)` eavesdropping). It goes away.
- Upstreaming any of this.
- Redesigning upstream's five complication kinds or its watch alarms.

## Anti-goals (a failure even if it builds)

- A safety-path deletion slipping through, as with patch 13 and the Omnipod fallback. Any `patch-audit.sh` FAIL is a hard stop to surface, never to silence.
- Phone-side G7 readings getting worse because the watch now holds its own link to the sensor. The phone feeds the loop; the watch must never cost it readings.
- Watch bolus or carb entry behaving differently from what the operator reviewed.
- A watch that shows a stale number as if it were fresh.

## Constraints

- Patches are changed only through `scripts/mid-stack-update.sh` from `Trio-dev` on `dev`; patches that add files need `--extra-files`. No hand-edited patches, no `project.pbxproj` edits.
- `scripts/patch-audit.safety-paths` and `scripts/patch-audit.waivers` are human-maintained and not edited.
- G7SensorKit is edited only in the standalone clone (`~/Code/personal/health/diabetes/G7SensorKit`, `main`), which is a deny-signing repo; the operator signs and pushes. Trio commits are plain `git commit` with the operator approving Touch ID. Nothing is pushed by an agent.
- Watch target now requires watchOS 10.6 (upstream). The operator's watch (Ultra 4) is fine.
- Insulin-dosing code is hard-class: every change in that area is the operator's call.
- Verification is static review of the complete diff vs base (deletions especially) plus `patch-test.sh`. Builds are not verification; the deploy build happens once, at the end, because the operator asked for one.

## Design

### 1. G7SensorKit: merge upstream into the fork

Merge (not rebase) loopandlearn `trio-next-dev` b44b00bf into fork `main`. Take upstream's #110 and #128 (device configuration sharing between phone and watch, which `WatchCGMHost` needs) and #138, #145, #147 as the base behaviour, then re-layer the fork's work on top: telemetry (`G7Telemetry`, `diagnosticsSnapshot`, `noteLatestReading`), timeouts and retries, backfill, reconnect watchdogs. A dry merge found four conflicting files:

| File | Main conflict |
|---|---|
| `G7BluetoothManager.swift` | fork `reconnectPlan` / `LinkEndCause` / watchdogs vs upstream `resumeAfterLinkEnded` / `holdLink`; TRIO-101 iOS start-delay vs upstream #149 |
| `G7PeripheralManager.swift` | fork timeouts and retries vs upstream #138 `startEarlySetup` / `awaitDiscovery` |
| `G7Sensor.swift` | `.connect` vs `.identify` (#145); `recheckAcquisition` should forward to `ensureConnectionActiveOrPending` |
| `G7SettingsView.swift` | re-home the fork's sections into #114's layout |

Where the fork and upstream solve the same link problem, upstream's mechanism wins and the fork keeps only what upstream lacks (telemetry hooks, extra timeouts, backfill). Fork-only APIs that existed only for the passive watch listener (`G7Sensor(sensorID:)` passive mode, `G7BackgroundHints`, `requestCentralReinit`) are removed if nothing else uses them, to keep the fork's diff against upstream small.

Patch 02 then repins the submodule to the new fork commit (it already switches the URL to the fork).

Estimate: 3–4 days including a device soak on the phone before any Trio work depends on it.

### 2. Watch sensor path: upstream owns it

Patch 09 drops `G7WatchSensorAdapter.swift` and everything that drives it (identity push of `g7ActiveSensorName` / `g7ActivationEpoch`, the extended runtime session it needs, its stall detection). Upstream's `WatchCGMHost` builds the watch's `G7CGMManager` from the phone's `SharedDeviceConfiguration` and is the only sensor owner. "Read on Apple Watch" (`watchDirectReadEnabled`) keeps upstream's default of off; the operator turns it on in settings. Turning it off is the rollback: the watch falls back to phone-relayed readings with no rebuild. Until the operator turns it on after installing, the watch shows phone-relayed readings only; that gap is accepted rather than changing upstream's default (my call: one tap after install, and it keeps the fork's diff off upstream's settings).

**Two links to one sensor.** With reading on, the phone and the watch each hold their own link to the sensor. Upstream #110/#128 is built for exactly that, and the operator reports that phone and watch holding their own links to one sensor is already well proven (2026-12-05), so this is not treated as a design risk. The remaining check is narrower: during the G7SensorKit merge, any fork-only logic that re-grabs a link (watchdogs, central reinit) must not take the sensor from the other device, and the step 8 soak still compares phone miss rates. Turning watch reading off stays the immediate way out.

### 3. Readings: one seam between upstream and the fork's layers

Upstream turns watch readings into `BloodGlucose` in `WatchCGMHost.readings(from:)` and hands them to `WatchState.applyOwnReadings`, which dedupes by minute and keeps phone readings out within 150 s of an own reading. That conversion throws away the sample's `syncIdentifier`, which for G7 is built from the sensor's `glucoseTimestamp` and is therefore exact per reading.

The fork's layers attach at one seam: a small hook where the watch's own samples and the phone's readings arrive, which feeds the fork's complication data store (formerly fed by the adapter) with the reading, its source, and its exact identity. Sequence-exact dedupe moves from `g7Sequence` to the G7 `syncIdentifier` (or the sensor-relative timestamp it is built from). Upstream's `ownReadingFreshFor` / `applyOwnReadings` logic stays as is for what the watch app shows; the fork's store decides what the complications and history show. Where the two would disagree about which reading is newest, the builder makes them agree (one source of truth for "newest reading") rather than letting the face and the app show different numbers.

### 4. Complications: inside upstream's system

Upstream's `ComplicationState` and its five kinds (Glucose, Gauge, IOB, Chart, Loop) are the framework. The fork adds:

- the Glucose Bobble as a sixth kind, using upstream's slot settings instead of the fork's separate settings model and `glucoseBobbleComplicationSettings` message key where upstream's settings can carry it;
- reload and freshness gating from TRIO-118/120/126 only where upstream's `staleTransitionDates` / `loopFreshnessTransitionDates` don't already cover it — the builder compares the two and keeps the fork's tests that still describe real behaviour;
- the snapshot fallback for cold start.

The Bobble needs whatever upstream needs for its other kinds: if the kind list is mirrored in the phone's complication settings and carried by `WatchStateTransport`, the Bobble is added there too, and that phone-side work belongs to the same patch as the Bobble. Patch 04 is folded into this; whether it stays a separate patch or merges into 09 is the builder's call, favouring whatever keeps each patch's scope clear for `mid-stack-update.sh`.

### 5. Fork layers carried over

Ported onto upstream's file layout (`App/`, `State/`, `Helper/`, `Alarms/`, `Views/Main/`, `Views/Glucose/`) and fed from the seam in §3:

- `TrioComplicationDataStore` (source arbitration now: watch direct > phone > HealthKit), `WatchGlucoseHistoryStore` (24 h, backfill), HealthKit observer;
- telemetry ring and diagnostics page, re-pointed at the fork G7SensorKit's `G7Telemetry` / `diagnosticsSnapshot` from the watch's own `G7CGMManager`; kill switches for the fork's layers;
- stall recovery, reduced to what upstream's 60 s acquisition backstop (`recheckAcquisition`) doesn't already do;
- `SleepModeProvider` and `SleepFocusFilterIntent`;
- phone side: `ComplicationFastPathPolicy`, `ComplicationTransferAgeGate` and transfer pruning, re-ported onto upstream's `scheduleWatchStatePush` / `WatchStateTransport` instead of the old `AppleWatchManager` send path. Upstream now sends `glucoseRangeLow/High/Target`, `colorScheme` and `complicationRingStops` itself; the fork stops sending its own versions of those.

The fork's paged `TrioMainWatchView` layout is dropped in favour of upstream's main view; the diagnostics page needs a new entry point there (builder's call where).

### 6. Dependent patches

| Patch | Plan |
|---|---|
| 05 watch-error-reporting | Path remap to `App/` and `Helper/`, ~10-line re-port of `TrioWatchApp` init / `onChange`. Independent of 04/09. |
| 10 watch-session-crash-guard | `TrioApp.swift` half: context fix around upstream's `MealTimeReminderService`. `AppleWatchManager` half: redesign on upstream's session handling; likely keep only the `.activated` guard and the `retryConnection` removal. |
| 13 phone-ble-observer-telemetry | Redesign after 09; reuse upstream's `glucoseRange*` keys instead of adding its own. |
| 16 treatments-bolus-mode | Context fix at `TreatmentsRootView.swift` around upstream's `mealTimeReminderRow`. Dosing UI: operator reviews. |
| 20 carbs-required-actions | Nine files apply as is. `WatchNotificationHandler` remaps to `Alarms/`. The duplicate `session(_:didReceiveMessage:replyHandler:)` becomes a branch inside upstream's existing handler that calls `handleLogCarbsRequest`. Carb entry: operator reviews. |

### 7. Data already on the devices

Nothing is migrated (my call). On upgrade the fork's old watch-side state is ignored and cleared: the 24 h history cache, `g7ActiveSensorName` / `g7ActivationEpoch`, and the fork's Bobble settings. History refills from phone readings, backfill and HealthKit within hours. If the history store's format is unchanged it may be kept, but a cached reading is never shown as fresh after upgrade: freshness is always judged against the reading's own timestamp. The Bobble needs to be re-added to the watch face once.

### 8. Dosing-adjacent code in patch 09

Patch 09 today carries four changes near watch treatments: flattened max limits in `processRawDataForWatchState` (behaviour-equivalent), the `isColdStart` gate on the refresh after reachability changes (TRIO-115 finding 2), acknowledgement handling moved into a `@MainActor` closure, and `isPhoneCommandUnavailable` disabling treatment buttons when the phone is unreachable. Operator decision (2026-12-05): keep `isPhoneCommandUnavailable` (treatment buttons disabled while the phone is unreachable) and the `isColdStart` gate on the refresh after reachability changes. The other two (flattened max limits, acknowledgement handling in a `@MainActor` closure) are dropped in favour of upstream's code. Both kept changes are re-ported onto upstream's layout unchanged in behaviour and go to the operator for review, since they sit in dosing UI.

## Order of work

1. Draft the re-ports of 05, 16 and the `TrioApp` half of 10 early; they don't depend on 04/09 in content. But `patch-test.sh` applies the stack in order and stops at the first patch that fails, so they are only validated together with the rebuilt 04/09 in step 6.
2. G7SensorKit merge in the fork clone. Trio work in steps 3–5 proceeds against the local, unpushed fork commit (the submodule pointer can reference it locally); only the deploy build in step 7 needs the operator to have signed and pushed it. A phone-only soak of the merged kit runs in parallel if the operator wants one before the deploy.
3. Repin patch 02.
4. Rebuild 09 (and fold or rebuild 04) on top of upstream, in the sub-order: seam → data store and history → complications and Bobble → telemetry and diagnostics → sleep mode → phone fast path.
5. Redesign 10 (`AppleWatchManager` half) and 13; re-port 20.
6. `patch-test.sh` and audit clean; static review of every reconciled patch's complete diff vs base.
7. Full deploy build (`ci/local-build.sh`), TestFlight.
8. On device: turn on "Read on Apple Watch", soak, compare.

## Acceptance

- `scripts/patch-test.sh` passes with no audit FAIL; no waivers added.
- Every reconciled patch's full diff vs base reviewed, deletions listed and explained.
- Only one sensor owner on the watch: no `G7WatchSensorAdapter`, no passive-listen calls into G7SensorKit.
- Phone G7 miss rate during the soak with watch reading on is no worse than the same sensor's rate before, within 2 percentage points, over at least 3 days on the same sensor (BetterStack, split by sensor since miss rates are per-sensor). Threshold and length are my call; a sensor change during the soak restarts the comparison.
- Watch complications never show a reading older than the freshness limit as fresh (TRIO-118/120/126 tests pass where still applicable).
- Watch bolus and carb entry work after deploy, and an entry older than 2 min is refused (TRIO-115 AC-4).
- Bobble available as a complication kind and shows the same reading as the other kinds.

## Left to the builder

- Exact shape of the reading seam in §3 and how it keeps the app and complications agreeing on "newest".
- Which TRIO-118/120/126 gates upstream already covers.
- Whether 04 stays its own patch.
- Which fork-only G7SensorKit APIs can be removed after the merge.
- Where the diagnostics page entry point lives in upstream's main view.

## Operator decisions (2026-12-05)

1. **TRIO-101 iOS start-delay:** take upstream's behaviour (#149); the fork's start-delay is not carried over.
2. **Dosing-adjacent changes in patch 09:** keep `isPhoneCommandUnavailable` and the `isColdStart` refresh gate; take upstream's code for the other two (§8).
3. **Task tracking:** a task-relay project container tracks this work.
4. **Two links to one sensor:** already well proven; not a design risk (§2).

None of the builder-check questions needed the operator; they are answered above as marked calls.
