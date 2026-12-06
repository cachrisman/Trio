+++
uid = "01a24845-68ab-77bc-9fad-d1e621ee2305"
key = "TRIO-136"
title = "Reconcile watch G7 and complications with upstream #1809 (hybrid) and deploy"
status = "open"
kind = "project"
source = "human"
created = 2026-12-05
updated = 2026-12-06
touched = 2026-12-06
tags = ["watch", "g7", "upstream-sync", "build", "testflight"]
design = "docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md"
+++

## Intent

Reconcile the fork's patch stack with upstream Trio PR #1809 (Dexcom G7 direct to Apple Watch plus configurable complications) and the newer G7SensorKit, using the hybrid approach the operator chose on 2026-12-05: upstream's `WatchCGMHost` owns the watch's sensor connection, and the fork's layers (complication gating, history, exact dedupe, telemetry and diagnostics, sleep mode, HealthKit fallback, phone fast path, Glucose Bobble as a sixth complication kind) are rebuilt on top of it. The work ends in a full deploy build to TestFlight and an on-device soak with "Read on Apple Watch" turned on.

Design: docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md (approved 2026-12-05).

Pieces, each its own task under this project: G7SensorKit merge of loopandlearn trio-next-dev b44b00bf into the fork; repin patch 02; rebuild patch 09 (and fold or rebuild 04); re-port 05, 16, 10 and 20; redesign 13; patch-test and audit; deploy build; soak.

Operator decisions 2026-12-05: take upstream's behaviour for the TRIO-101 start-delay; keep `isPhoneCommandUnavailable` and the `isColdStart` refresh gate from patch 09, take upstream for the other two dosing-adjacent changes; phone-plus-watch links to one sensor are already well proven.

Task 1 baseline (2026-12-05): `git am --3way` of Trio-dev/patches in order onto worktree ../Trio-g7hybrid (branch feature/watch-g7-hybrid from dev 6ec36125c), stopped at first failure:
- 01-ns-richer-settings: applied
- 02-g7-reading-time-with-seconds: failed at G7SensorKit (submodule conflict, "not checked out" in the new worktree; .gitmodules auto-merged)
- 03 onward: not attempted (stopped at first failure; am aborted, worktree back at 01 applied, head 6a1813a1e)
Child tasks: TRIO-137..TRIO-146 = plan Tasks 2..11.


### Baseline correction (2026-12-05, controller)

Patch 02 failed in the new worktree only because it carries the G7SensorKit pointer move 08d4886 → 8e134d0, while dev's gitlink is now b44b00bf (upstream). Task 3's repin refreshes that base side. Patch 02 was skipped in `../Trio-g7hybrid`, and the pointer and `.gitmodules` change come back in the R3 commit after Task 3. With 02 skipped, 03 applied and 04 failed (merge conflict), as the plan expected. Branch head f6b008a40 = dev + 01 + 03.


## Patch regeneration: deletions (TRIO-146, Task 11 Step 3)

Each deleted line in the regenerated patches 05, 09, 10, 13, 16 and 20 is listed and justified, hunk by hunk, in `.superpowers/sdd/2026-12-05-watch-g7-hybrid-reconciliation/task-11-deletions.md`.

- **Counts.** 48 hunks with deletions: 32 justified by a task report or ruling, 16 mechanical in-place rewrites, 0 unexplained.
- **Patch 04.** Deleted outright (R30). Its Glucose Bobble lives on in 09 as upstream's sixth complication kind.
- **Pump code untouched.** No deleted line mentions Omnipod, pump, `managerIdentifier` or migration, and no patch touches `Trio/Sources/APS/DeviceDataManager.swift`.
- **Dosing- and carb-adjacent deletions.**
  - 16: the Reduced/Super Bolus toggles became a segmented picker (TRIO-140 AC-2, operator).
  - 20: the carbs-required alert path, alert text and firing only. Low-Glucose-Soon now checks the whole 20-min forecast window (TRIO-145 AC-2, operator).
  - 09: the treatment, override and temp-target buttons are gated by `isPhoneCommandUnavailable` (TRIO-144 AC-2, operator).
