+++
uid = "01a24a4c-0c2d-77f5-bdea-eca1bdca7c62"
key = "TRIO-148"
title = "G7SensorKit: watch acquisition arm always on (upstream) and restored-link resume before power-on"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["watch", "g7", "g7sensorkit"]
parent = "01a24845-68ab-77bc-9fad-d1e621ee2305"
files = ["patches/02-g7-reading-time-with-seconds.patch"]

[[acceptance]]
id = "AC-1"
text = "On watchOS the acquisition arm is created unless explicitly disabled (default on, as upstream b44b00b); watch_acquisition_mode logs arm=upstream"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — pins G7SensorKit c2d7516, where G7Telemetry.swift has lockedWatchAcquisitionArmEnabled = Locked<Bool>(true), so G7BluetoothManager.init creates G7WatchAcquisition on watchOS unless the kill switch is set; the init telemetry logs arm=upstream"
met_at = 2026-12-06
met_ts = "2026-12-06T08:56:41+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-2"
text = "A restored peripheral the arm defers before power-on is resumed through the arm once the central powers on"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — pins G7SensorKit c2d7516: willRestoreState stores arm-deferred connected peripherals in armDeferredRestoredPeripherals (pre-poweredOn); managerQueue_handleRestoredPeripherals drains them at poweredOn and calls acquisitionArm.restored() for those still connected and active or managed (restored_connected_resumed path=arm)"
met_at = 2026-12-06
met_ts = "2026-12-06T08:56:42+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-3"
text = "Committed in the G7SensorKit fork, pushed, and patch 02 repinned with repin-g7.sh; diverse review passes"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — pins G7SensorKit c2d7516, which is pushed to cachrisman/G7SensorKit origin/main (245fb56..c2d7516); patch 02 repinned with repin-g7.sh; codex-work gpt-5.6-terra review PASS with 0 findings (run 13c61dc5, note G7SensorKit .task-relay/notes/20261206-084246-95160-codex-work-review.md, details in the task body)"
met_at = 2026-12-06
met_ts = "2026-12-06T08:56:42+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-4"
text = "On build 244 the watch logs arm=upstream and receives direct G7 readings (link_summary outcome=egv) in Better Stack"
owner = "operator"
phase = "post-deploy"
state = "met"
added_at = 2026-12-06
evidence_kind = "operator"
evidence = "Operator in chat 2026-12-06: 'Yes record it.' After forgetting the stale bond, restarting the watch and accepting the pairing dialog, the build 244 debug screen showed G7 acquisition upstream, Last BLE EGV 11:33:23 · 140, Reading directly yes. Better Stack: build 244 watch link_summary outcome=egv at 10:33:58 UTC; arm=upstream at launch."
met_at = 2026-12-06
met_ts = "2026-12-06T11:40:31+01:00"
met_by = "charlie"
met_commit = "c15ef93c900cde224ba80dc1fdd0b89b0bce756e"

[[sessions]]
host = "claude-code"
ref = "bc573109-c572-40ed-bacf-185c1d34589d"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T07:42:31+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"
+++

## Intent

Build 243's watch gets no direct G7 readings. Upstream G7SensorKit (b44b00b) always creates the watch acquisition arm (`G7WatchAcquisition`) on watchOS. The fork gated it behind `G7BackgroundHints.isWatchAcquisitionArmEnabled`, default false, which build 241's G7WatchSensorAdapter switched on from a phone toggle. The hybrid replaced that adapter with upstream's WatchCGMHost, so nothing sets the flag: build 243 logs `watch_acquisition_mode arm=stock`, no direct EGV since install, and repeated `did_fail_to_connect ... Failed to encrypt the connection` (4-9 per 5 min, Better Stack source 1659391, 2026-12-06 06:50-07:35 UTC). The phone's link is unaffected.

The TRIO-137 codex review (run 848ac139) also found that the merge dropped the fork's TRIO-111 `pendingRestoredConnectedResume`: `G7WatchAcquisition.restored` returns early before power-on and relies on it, so with the arm on, a restored connected link that arrives before power-on is never resumed.

Fix in the G7SensorKit fork (standalone clone, main), push (operator approved in chat 2026-12-06), repin patch 02 with scripts/repin-g7.sh.

Operator approval 2026-12-06: "I approve the push for G7 Sensor Kit. All sounds good. Let's go."


## Review evidence (recorded in the body)

`tasks review` cannot record this review: the reviewed commit is in the G7SensorKit repo, and `--reviewed-commit` must resolve in Trio-dev.

- **Commit:** G7SensorKit `c2d75167097ea68fa38029b1a40782ace45c0dbc`, diff vs `245fb56`. Pushed to `origin/main` on 2026-12-06 with the operator's approval.
- **Reviewer:** codex-work, gpt-5.6-terra, effort high. Run `13c61dc5-ac25-4b9b-bf4e-4d9bf5620e97`.
- **Note:** `G7SensorKit/.task-relay/notes/20261206-084246-95160-codex-work-review.md`.
- **Result:** PASSED; 0 high, 0 medium, 0 low.
- **Checks:**
  - With the arm on, the arm paths route scan, discovery, connect, fail and disconnect; the stock-only operations stay gated.
  - The deferred restored link is resumed once, at poweredOn, and only while it is still connected and active or managed. It never enters the stock restored path.
  - `armDeferredRestoredPeripherals` is touched only on managerQueue.
  - iOS is unchanged.
- **Author family:** claude, from the author session `bc573109-c572-40ed-bacf-185c1d34589d` on this task. The reviewer is a different family.
