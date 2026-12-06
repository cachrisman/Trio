+++
uid = "01a2484b-fb7a-77a2-bc42-a009adf51a11"
key = "TRIO-137"
title = "TRIO-136 plan Task 2: Merge upstream G7SensorKit (loopandlearn trio-next-dev b44b00bf) into the fork"
status = "in-progress"
kind = "code"
source = "human"
created = 2026-12-05
updated = 2026-12-06
touched = 2026-12-06
design = "docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md"
parent = "01a24845-68ab-77bc-9fad-d1e621ee2305"

[[acceptance]]
id = "AC-1"
text = "Plan Task 2 steps done and statically reviewed (diff vs base, deletions listed)"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-05
evidence_kind = "note"
evidence = ".superpowers/sdd/2026-12-05-watch-g7-hybrid-reconciliation/task-2-rereview-1.md"
met_at = 2026-12-06
met_ts = "2026-12-06T00:13:26+01:00"
met_by = "claude-code"
met_commit = "97b2ec5b0282057468127dcda053312a2e487214"

[[sessions]]
host = "claude-code"
ref = "d55396eb-5333-4c95-831b-dea254df8655"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:31:53+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "48c37df1-562b-4664-89f6-c1ae2979853f"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:32:47+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261205-233252-claude-implement-C"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:34:53+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "56efb5af-e42b-43bb-8fda-e799bc9b81c3"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:35:46+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261205-233613-claude-implement-C"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:38:37+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261205-234429-claude-implement-E"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:44:57+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261205-234858-claude-implement-F"
model_family = "claude"
started = 2026-12-05
role = "author"
started_at = "2026-12-05T22:49:24+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261206-000033-claude-implement-G"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-05T23:01:11+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "4be269a1-4478-4f40-87fa-8eaaf1d7053c"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-05T23:04:05+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "c862f3c4-2807-453a-823a-71b7fec3f93b"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-05T23:04:56+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"
+++

## Intent

Implements Task 2 (Merge upstream G7SensorKit (loopandlearn trio-next-dev b44b00bf) into the fork) of docs/superpowers/plans/2026-12-05-watch-g7-hybrid-reconciliation.md, part of the watch G7 hybrid reconciliation with upstream #1809.


## G7SensorKit merge: upstream lines the fork still overrides (TRIO-137, Step 7)

Merge of loopandlearn trio-next-dev b44b00bf into the fork, branch `merge/trio-next-dev-b44b00bf`. `git diff b44b00bf` on the four resolved files shows only fork additions plus the overrides below. Method: each conflicted file was reset to upstream's version and the fork's pieces were re-added through the offload (notes in the clone's `.task-relay/notes/`).

Dropped fork behaviour (upstream wins):
- TRIO-101 start-delay reconnect (`LinkEndCause`, `ReconnectPlan`, `reconnectPlan`, `reconnectStartDelay`, `reconnectAfterAdvertisingTail`, `connectOptions`, `connectStartDelay`): upstream #149's 2 s rescan with `holdLink` is the only reconnect path. `G7ReconnectPlanTests` deleted with it (operator ruling 2026-12-05).
- Re-kick of a stalled but `.connected` peripheral on a connection event (`shouldRekickBoundStalled`, `rekickBoundStalledPeripheral`, zombie clock, `lastGlucoseAt`): would cancel a live link; operator ruling (phone and watch both hold links).
- Fork pending-restore state (`pendingRestoredConnectedResume`, `pendingStaleRestoredCancels`): upstream #147 already defers restored peripherals to poweredOn; the fork's resume and stale-cancel decisions now run inside upstream's `managerQueue_handleRestoredPeripherals()`.
- Fork `discoverServices` / `discoverCharacteristics` helpers and the `.discoverServices` conditions: replaced by upstream's `startEarlySetup` / `awaitDiscovery` (#138).
- `G7BluetoothManager.recheckAcquisition()` and `G7AcquisitionArm.recheck()`: upstream removed them.
- `connectionEventDidOccur` fork bound-case handling: upstream's peer-connected-only logic.

Fork lines kept on top of upstream (override or addition):
- `applyConfiguration` / `awaitDiscovery` use the fork's 5 s foreground / 6 s backgrounded discovery timeout (`currentDiscoveryTimeout`) instead of upstream's 2 s. Reason: 2026-10-28 telemetry tied phone missed readings to 2 s GATT timeouts on a live link.
- `runCommand(timeout:op:)` with op labels, `command_timeout` / `command_slow` telemetry; configuration fail-closed retry (C3) with `retryOnConfigFailure`; config-retry exhaustion disconnect (drops only this process's own non-working link).
- Connect watchdogs (`scheduleConnectTimeout`, `scheduleDiscoveryConnectTimeout`, 330 s, late-tick deferral), connect gate and gated retry; they act only on a pending or wedged connect. `reinitCentral` now refuses while the active peripheral is `.connected`; `requestCentralReinit` stays (R1).
- Kept passive-listen APIs: `G7Sensor(sensorID:)`, `G7BackgroundHints`, `requestCentralReinit` (removal is a later follow-up).
- `pendingAuth` stays `Locked`; upstream's new `controlResponseOnCurrentLink` is wrapped the same way.
- `G7Sensor.recheckAcquisition()` forwards to the new `G7BluetoothManager.ensureConnectionActiveOrPending()` (no-op unless the active peripheral is disconnected and the central poweredOn). `G7CGMManager.recheckAcquisition()` re-added (upstream deleted it; Trio's watch calls it). The name `ensureConnectionActiveOrPending` did not exist upstream; it is new here.
- Telemetry hooks (`G7Telemetry`, `did_connect`, `did_discover`, `connection_event`, `rssi_read`, `rescan_scheduled`), `diagnosticsSnapshot`, `noteLatestReading`, backfill (TRIO-094), `requestMissedReadings` setting, "Last Reading" and "Configuration" settings sections.
- `G7WatchAcquisition` arm kill switch (`G7BackgroundHints.isWatchAcquisitionArmEnabled`).


### Review verdicts (codex-work, gpt-5.6-terra, high), on the uncommitted merge in the G7SensorKit clone

Not recorded through `tasks review`: the CLI needs a `--reviewed-commit` that resolves in Trio-dev, and the reviewed tree lives in another repository, as uncommitted merge state on fork main 8e134d0.

- Round 1: fail (1 MEDIUM, fixed). Note: /Users/charlie/Code/personal/health/diabetes/G7SensorKit/.task-relay/notes/20261205-233908-37390-codex-work-review.md, run 7df76eb1-86bc-406b-a29e-980fa8e45ead
- Round 2: fail (1 MEDIUM, fixed; restoring the start-delay rejected under the operator's decision). Note: /Users/charlie/Code/personal/health/diabetes/G7SensorKit/.task-relay/notes/20261205-234501-51811-codex-work-review.md, run d11a93ea-09ef-4158-8444-be669bf06ec5
- Round 3: pass for the merge. 1 HIGH, in unchanged upstream code (`G7CGMManager.adoptNextSensor`), parked for a separate decision. Note: /Users/charlie/Code/personal/health/diabetes/G7SensorKit/.task-relay/notes/20261205-234928-62481-codex-work-review.md, run c36b88b6-668a-422c-9adb-8f27522ca168



## Override list (complete, round 1)

Supersedes the earlier list ("G7SensorKit merge: upstream lines the fork still overrides"). One entry per upstream behaviour the fork still overrides or drops. Baseline is upstream loopandlearn trio-next-dev b44b00bf; `git diff --cached b44b00bf` shows these and nothing else.

Dropped fork behaviour (upstream wins):
1. TRIO-101 start-delay reconnect (`LinkEndCause`, `ReconnectPlan`, `connectOptions`, `connectStartDelay`, the iOS start-delay): upstream #149's 2 s rescan with `holdLink` is the only reconnect path. `G7ReconnectPlanTests` deleted (R10).
2. Re-kick of a stalled `.connected` peripheral on a connection event (`shouldRekickBoundStalled`, zombie clock, `lastGlucoseAt`): it would cancel a live link; operator ruling that two links to one sensor are fine.
3. Fork pending-restore state (`pendingRestoredConnectedResume`, `pendingStaleRestoredCancels`): upstream #147 defers restored peripherals to poweredOn; the fork's resume and stale-cancel decisions run inside upstream's `managerQueue_handleRestoredPeripherals()`.
4. Fork `discoverServices` / `discoverCharacteristics` helpers: replaced by upstream `startEarlySetup` / `awaitDiscovery` (#138).
5. `G7BluetoothManager.recheckAcquisition()` and `G7AcquisitionArm.recheck()`: upstream removed them; replaced by item 15.
6. `connectionEventDidOccur` fork bound-case handling: upstream's peer-connected-only logic stands.
7. The fork's LoopKit-free watchOS build (gates `#if os(iOS)`, the `DeviceLogEntryType` stand-in, the pbxproj watch-target edits): obsolete under R13; removed in round 1.

Overrides kept (fork differs from upstream, with reason):
8. G7Sensor backfill guard and background-GATT skip (`G7BackgroundHints.isHostBackgrounded`): no backfill request while the host app is backgrounded, because the GATT write would time out and wedge the link (TRIO-094/C-208).
9. `G7PeripheralManager.peripheral` didSet: upstream `queue.sync`, fork `queue.async` (C-208-12), because the sync hop deadlocks when set from the manager queue. Consequence: a short stale window where callbacks may see the previous peripheral; mitigated by the `scheduledFor = self.peripheral` guards in `scheduleConfigurationRetry` and `endEarlySetup()` in the didSet (round-0 review fixes).
10. `setNotifyValue` / `applyConfiguration` / `awaitDiscovery` timeout: upstream 2 s default, fork 5 s foreground / 6 s backgrounded (`currentDiscoveryTimeout`, R11). Reason: 2026-10-28 telemetry tied 20-24% missed readings on some sensors to 2 s GATT timeouts on a live link.
11. `readyingFailed` forwarding is active-peripheral only (`didDisconnect`, `didFailToConnect`): upstream forwards for any peripheral; a stale peripheral must not fail the current acquisition (C-212).
12. `G7WatchAcquisition.restored`: fork defers the synthesized `didConnect` when the central is not poweredOn (TRIO-111) and emits `restored_didconnect_deferred` / `restored_didconnect_synthesized` telemetry; upstream synthesizes unconditionally.
13. Config fail-closed retry (C3, `perform(retryOnConfigFailure:)`, `scheduleConfigurationRetry`) and config-retry exhaustion disconnect (M2: drops only this process's own non-working link); `runCommand(timeout:op:)` op labels with `command_timeout` / `command_slow` telemetry.
14. Connect watchdogs (C-212-1, C-216-W7, 330 s timeout, late-tick deferral), connect gate and gated retry: act only on a pending or wedged connect. `reinitCentral` refuses while the active peripheral is `.connected` (`central_reinit_refused`, R12); `requestCentralReinit` kept (R1).
15. `ensureConnectionActiveOrPending()` (new, replaces `recheck()`): no-op unless the active peripheral is disconnected and the central poweredOn (M4: also a no-op with no active peripheral). `G7Sensor.recheckAcquisition()` forwards to it. `G7CGMManager.recheckAcquisition()` re-added (upstream deleted it; Trio's watch calls it, R9).
16. `.deferToPoweredOn` path is unreachable after upstream's restore deferral; kept as a harmless enum case.
17. `connectionEvent` telemetry plus `did_connect`, `did_discover`, `rssi_read`, `rescan_scheduled` telemetry hooks (`G7Telemetry.swift`, fork-only file; the only pbxproj additions).
18. `acquisitionArm` kill switch (`G7BackgroundHints.isWatchAcquisitionArmEnabled`) in `G7BluetoothManager.init`.
19. Passive-listen APIs kept (R1): `G7Sensor(sensorID:)`, `G7BackgroundHints`, `requestCentralReinit`.
20. `pendingAuth` stays `Locked`; upstream's `controlResponseOnCurrentLink` wrapped the same way.
21. Features: `diagnosticsSnapshot`, `noteLatestReading`, backfill (TRIO-094) with `requestMissedReadings` setting, "Last Reading" and "Configuration" settings sections, `egv_unreliable` / `backfill_entry_unreliable` telemetry (G7GlucoseMessage), C-209-12 length-checked `Data.to`, C-208-18 timestamp underflow guard.

Residual gates: no `#if os(iOS)` anywhere (`grep -rn "os(iOS)"` empty). Only `#if os(watchOS)` platform selectors remain (G7Sensor display type, G7BluetoothManager lines ~441/1392) and the simulator gates in G7PairingService; all exist upstream. pbxproj: upstream plus 6 lines for G7Telemetry.swift in the group and the two Sources phases.

Open concern: `G7CGMManager.swift` uses `shortStatusNote` (defined in G7WatchPlugin.swift, compiled in the watch target only, as upstream). Trio's LoopKit has no definition, so the iOS framework may fail to resolve it exactly as upstream's b44b00bf does. Not changed under R13; fix if the build shows it is to add G7WatchPlugin.swift and G7WatchAcquisition.swift to the iOS Sources phase.



## Override list addendum (round 2)

Adds to "Override list (complete, round 1)". Items (a)-(d) were named by the re-review; items (e)-(k) come from a further pass over `git diff --cached b44b00bf` of G7Sensor.swift, G7PeripheralManager.swift and G7BluetoothManager.swift. Entry numbers continue from round 1 (21 entries). No code changed in this round.

22. (a) Backfill frame length guard, G7Sensor.swift ~l.1421. Upstream: `guard response.count % 9 == 0`. Fork: `guard response.count >= 9, response.count % 9 == 0`, and a rejected frame logs `Backfill frame of unexpected length` with a per-shape signature (`"<bytes>-<mod9>"`) in `backfillRejectSignatures`: the first 3 occurrences of each shape log in full with hex, later ones only a periodic total (TRIO-028). Reason: with upstream's guard an empty frame passes (0 % 9 == 0) and then decodes nothing silently; the 2026-08-16 radio-gap capture showed that unknown shapes must be visible offline but a 20-byte burst must not flood telemetry.
23. (b) `G7PeripheralManager.runCommand` wait loop. Upstream: single `commandLock.wait(until:)` and treats any return as signaled. Fork: `while !commandConditions.isEmpty && commandLock.wait(until: deadline) {}`, then `signaled = commandConditions.isEmpty`. Reason: NSCondition may wake spuriously, so upstream's single wait can report success while the callback has not run, and the command's result is read before it exists (TRIO-093 review). The fork also takes an `op:` label, emits `command_timeout` (with peripheral and central state, C-216-W1a) and `command_slow` (> 2 s) telemetry, and tracks `currentCommandOp`.
24. (c) `G7BluetoothManager.activePeripheralManager` didSet. Upstream: always calls `delegate.didAdoptPeripheral(identifier)` when the identifier changes. Fork: skipped while `suppressAdoptNotification` is true. `reinitCentral` sets the flag around `activePeripheralManager = nil` and then restores `lockedPeripheralIdentifier.value = boundIdentifier`. Reason: dropping the peripheral manager during a central reinit must not tell the delegate the sensor was let go, because a watch's stored binding would be erased by it and the sensor forgotten. Also in `makeActive` (G7BluetoothManager ~l.1212): when the new peripheral differs from the bound one, the fork resets `bindingState = BindingBLEState()` and bumps `bindingGeneration` (C-210-6), so stall, throttle and retry state from the old binding cannot leak into the new one and a pending gated-retry closure no-ops. Upstream has none of this state.
25. (d) `connectIssuedAt` clearing. Fork-only binding state (`BindingBLEState.connectIssuedAt`), set on connect issue or on watchdog adoption of a restored in-flight attempt, and cleared only by the connect watchdog on a `.connected` tick, by an explicit `disconnect()`, and by binding resets. Deliberately NOT cleared in `didConnect`, `didDisconnect` or `didFailToConnect` (C-212-1 review #1): a belated callback from a cancelled attempt would disarm the newer attempt's watchdog and re-wedge `.connecting`, which `connect()` (no timeout) cannot recover from. Upstream has no connect timeout.
26. (e) `G7PeripheralManager.delegate` setter: upstream `queue.sync { needsConfiguration = true }`, fork `queue.async` plus `cancelConfigurationRetry()` (C-208-12, same lock-order inversion as item 9).
27. (f) Config-retry budget resets (C-215 on abandon when disconnected, C-208-11 on exhaustion, and in `cancelConfigurationRetry`): the same stored-id CBPeripheral reconnects without firing the identity-guarded `peripheral` didSet, so without the resets the backoff ladder would climb across reconnects. Belongs with item 13.
28. (g) G7Sensor thread-safety wrappers: `activationDate`, `needsVersionInfo`, `lastSequence`, `lastGlucoseTimestamp`, backfill state and `requestMissedReadings` are `Locked` where upstream confines them to the manager queue (upstream header says "confined to bluetoothManager.managerQueue"). Reason: the fork reads and writes them off the manager queue (settings toggle, delegate queue callbacks).
29. (h) Gap-triggered background backfill (G7Sensor ~l.640-700): while the host is backgrounded, a sequence gap > 1 allows one backfill subscribe and extended-version attempt per 10 minutes (`backgroundBackfillMinInterval`), with `background_gatt_skipped`, `background_backfill_gap` and `backfill_request_skipped` telemetry. Extends item 8; upstream always subscribes.
30. (i) Active backfill request (TRIO-094, off by default): `requestMissedReadingsIfNeeded`, `G7PeripheralManager.requestBackfill` (0x59 request), `outstandingBackfillRange`, ack handling and `backfill_request_*` telemetry, guarded by connection generation, eavesdropping mode, host-foreground and one request per connection. `requestExtendedVersion` and other control writes carry op labels.
31. (j) `unmatched_notification_while_pending` telemetry and `unmatchedWhilePendingCount` in `G7PeripheralManager` (TRIO-094); the fork's old gate would have dropped those notifications, so the count shows what upstream's removal of the gate delivers.
32. (k) Telemetry-only additions in G7Sensor: `egv_received`, `backfill_toggle_state`, `gatt_ready`, `sensor_name_locked`, `backfill_notify_failed`; `noteGlucoseReceived()` call (C-210-6) feeds `receivedGlucoseSinceConnect` and the watchdogs; `G7Sensor` `diagnosticsSnapshot()` and `noteLatestReading` made public for the Trio watch app.

Not overrides (checked): `G7CGMManagerState`/`G7SettingsView` additions are features listed in round-1 item 21; pbxproj and `os(iOS)` entries: none remain.


## Codex review 2026-12-06: FAIL (not recordable as a reviews entry)

codex-work gpt-5.6-terra, run 848ac139-fed6-4f96-aeb3-656d2222fcf7, G7SensorKit 245fb56 vs upstream b44b00b. Note: /Users/charlie/Code/personal/health/diabetes/G7SensorKit/.task-relay/notes/20261206-074848-58948-codex-work-review.md. `tasks review` refuses it because 245fb56 lives in the G7SensorKit repo, not in Trio-dev.

- HIGH: the merge dropped the fork's TRIO-111 `pendingRestoredConnectedResume`; `G7WatchAcquisition.restored` still returns early before power-on and relies on it, so a restored connected watch link is never resumed on the arm path. Not reachable in build 243: `G7BackgroundHints.isWatchAcquisitionArmEnabled` defaults to false and Trio never sets it, so the stock path (upstream #147 restoredPeripherals) runs. Follow-up: fix the deferral or remove the arm.
- MEDIUM: a rate-gated connect during unbound new-sensor discovery is not retried after the gate drains. Pre-existing fork code (June 2026), documented in place as an accepted limitation. Follow-up.
