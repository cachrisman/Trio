+++
uid = "01a24845-68ab-77bc-9fad-d1e621ee2305"
key = "TRIO-136"
title = "Reconcile watch G7 and complications with upstream #1809 (hybrid) and deploy"
status = "open"
kind = "project"
source = "human"
created = 2026-12-05
updated = 2026-12-05
touched = 2026-12-05
tags = ["watch", "g7", "upstream-sync", "build", "testflight"]
design = "docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md"
+++

## Intent

Reconcile the fork's patch stack with upstream Trio PR #1809 (Dexcom G7 direct to Apple Watch plus configurable complications) and the newer G7SensorKit, using the hybrid approach the operator chose on 2026-12-05: upstream's `WatchCGMHost` owns the watch's sensor connection, and the fork's layers (complication gating, history, exact dedupe, telemetry and diagnostics, sleep mode, HealthKit fallback, phone fast path, Glucose Bobble as a sixth complication kind) are rebuilt on top of it. The work ends in a full deploy build to TestFlight and an on-device soak with "Read on Apple Watch" turned on.

Design: docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md (approved 2026-12-05).

Pieces, each its own task under this project: G7SensorKit merge of loopandlearn trio-next-dev b44b00bf into the fork; repin patch 02; rebuild patch 09 (and fold or rebuild 04); re-port 05, 16, 10 and 20; redesign 13; patch-test and audit; deploy build; soak.

Operator decisions 2026-12-05: take upstream's behaviour for the TRIO-101 start-delay; keep `isPhoneCommandUnavailable` and the `isColdStart` refresh gate from patch 09, take upstream for the other two dosing-adjacent changes; phone-plus-watch links to one sensor are already well proven.
