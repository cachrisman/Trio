+++
uid = "01a249fb-d016-7128-9044-c1bafd30876a"
key = "TRIO-147"
title = "Build 243: watch G7 hybrid on upstream #1809 (TRIO-136), deploy and on-device checks"
status = "open"
kind = "project"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["build", "testflight", "watch", "g7"]
parent = "01a24845-68ab-77bc-9fad-d1e621ee2305"

[[acceptance]]
id = "AC-1"
text = "Every TRIO-136 task is at review with its pre-review ACs met; patch-test.sh clean on dev (all patches apply, patch-audit PASS, sentinel present)"
owner = "agent"
phase = "pre-review"
state = "open"
added_at = 2026-12-06

[[acceptance]]
id = "AC-2"
text = "Build 242 uploaded to TestFlight and release recorded (ci/local-build.sh, run on the operator request)"
owner = "operator"
phase = "pre-review"
state = "open"
added_at = 2026-12-06

[[acceptance]]
id = "AC-3"
text = "Installed on the operator phone and watch; phone and watch telemetry flowing on build 242 in BetterStack"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[acceptance]]
id = "AC-4"
text = "With Read on Apple Watch on, the watch connects to the G7 directly and shows fresh readings, and the complications (Glucose Bobble included) update with them"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[acceptance]]
id = "AC-5"
text = "With the phone unreachable, the watch treatment buttons are disabled; with it reachable, a watch bolus and a watch carb entry go through"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06
+++

## Intent

Build 242 ships the TRIO-136 reconciliation: the fork's watch G7 and complication work rebuilt on top of upstream Trio PR #1809 (Dexcom G7 direct to Apple Watch, configurable complications) and the merged G7SensorKit. This project holds the deploy and the post-deploy checks on the operator's phone and watch. It was created on the operator's request in chat on 2026-12-06.

Built with `./ci/local-build.sh --include-untracked` from Trio-dev on 2026-12-06 (log `build/artifacts/ci-local-build-20261206-035618.log`). The regenerated patches and the feature-branch fix are committed with the operator's Touch ID once the TestFlight upload passes.

## Behaviour changes to watch for

- Stale default is now 15 min; Show Delta is now Small Line; upstream's Color Mode replaces the fork's.
- A direct watch reading lingers up to 330 s; the sleep throttle is adapted to upstream's refresh.
- Treatment buttons are disabled when the phone is unreachable; the cold-start gate narrows upstream's refresh.
- Low-Glucose-Soon checks the whole 20-min window.
- HealthKit fallback bootstrap reads the full 24 h window, handles HealthKit deletions, and never moves the last-received sample backwards.
- Patch 13 is narrowed; patch 10 drops the delegate debounce; patch 20 lets non-log-carbs messages keep upstream's flow.

## Known gaps carried into the soak

- R34: right after the upgrade, before a sample uuid is persisted, one HealthKit fallback reading (about 5 min) can be missed.
- R35: HealthKit fallback edge cases beyond review round 5 go to a follow-up task.


## Build 244 (2026-12-06)

1.0.2 (244) was uploaded to TestFlight and processed at 10:14 local time. It carries the following.

- **TRIO-148:** the watch acquisition arm is on by default again. G7SensorKit c2d7516 is pushed, and patch 02 is repinned to it.
- **TRIO-149:** the watch debug screen shows live values, and the watch asks for HealthKit read access.
- **TRIO-150:** the watch pages scroll horizontally in the order alarm, chart, main, debug. The main screen shows the BLE source line, and the corner delta shows its age.

The first archive attempt failed at `WatchState.swift:1048`, an actor-isolation error. It was fixed in feature bbf580ae4 (codex PASS), folded into 09, and rebuilt.

Feature branch head: bbf580ae4. Each task's on-watch AC-4 is the operator's to check on this build.
