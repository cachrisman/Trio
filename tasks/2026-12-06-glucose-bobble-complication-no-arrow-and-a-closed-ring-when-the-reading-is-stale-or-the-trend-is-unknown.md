+++
uid = "01a24a73-e7f9-7373-abb8-78a5fc0cd242"
key = "TRIO-151"
title = "Glucose Bobble complication: no arrow and a closed ring when the reading is stale or the trend is unknown"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["glucose-bobble", "watch"]
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"

[[acceptance]]
id = "AC-1"
text = "The fork's Glucose Bobble complication draws no trend arrow and an unbroken ring when the reading is stale or the trend is unknown, as in nightscout/Trio#1853, and its tests cover both cases"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "4e3acdc8d"
met_at = 2026-12-06
met_ts = "2026-12-06T11:34:54+01:00"
met_by = "claude-code"
met_commit = "4e3acdc8da63564d0b74acc6bb6a984c9f2a71fc"

[[acceptance]]
id = "AC-2"
text = "On the watch after the next build: a stale reading shows a closed ring with no arrow"
owner = "operator"
phase = "pre-review"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "e517c956-4196-4ffc-a1e6-05d49f5fd3e6"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T10:17:24+00:00"
orchestrator = "d55e3b46-5dd7-474f-8dea-b5c15669f39e"

[[sessions]]
host = "claude-code"
ref = "20261206-113500-direct-772e4b8b3"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T10:34:00+00:00"
orchestrator = "d55e3b46-5dd7-474f-8dea-b5c15669f39e"

[[reviews]]
run_id = "6c01ec3d-67cd-4265-a5fc-480078288cb3"
model_family = "codex"
verdict = "pass"
reviewed_commit = "644d9e3905a097786fd815d84278a8efcdfeae5a"
reviewed_paths = ["Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio/Sources/Services/ContactImage/ContactPicture.swift", "Trio Watch App Extension/ComplicationViews.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T10:33:59+00:00"

[[reviews]]
run_id = "d9d3794f-6ad4-4735-aee9-a18bba8059d4"
model_family = "codex"
verdict = "pass"
reviewed_commit = "772e4b8b333433d183d9758d5212cc2339e5dcf9"
reviewed_paths = ["Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio/Sources/Services/ContactImage/ContactPicture.swift", "Trio Watch App Extension/ComplicationViews.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T10:36:22+00:00"
+++

## Intent

Bring the upstream PR's stale behaviour (nightscout/Trio#1853, branch `feat/watch-glucose-bobble-complication`, commit 7b595f0d1) into the fork's Glucose Bobble complication. When the reading is stale, or the trend is not one of the known directions, the complication draws no arrow and a closed ring. The fork currently draws a flat (3 o'clock) arrow in both cases, which reads as "steady" when there is no trend at all. The operator asked for this on 2026-12-06, for the next build.

## Where it is today

- `patches/09-watch-g7.patch` (complication call site, around line 603): `rotationDegrees: GlucoseBobbleContactView.rotationDegrees(forTrend: model.isStale ? nil : model.displayedState.trend)`.
- `patches/03-glucose-bobble-shared.patch`: `GlucoseBobbleContactView.rotationDegrees(forTrend:)` returns 0 for `nil` and for any unknown string (`default:`), and the inside-ring layout always draws the wedge and the ring gap.

## Change

- The complication passes "no trend" when stale or unknown, and the bobble view draws no wedge and an unbroken ring in that case. One way to do it is an optional rotation, for example `rotationDegrees(forTrend:) -> Double?`, or a separate flag.
- The upstream version is `ComplicationModel.bobbleTrendRotation` (nil when stale, placeholder or unknown) together with the trim and the `if rotation != nil` in `ComplicationBobbleContent`, both in `Trio Watch App Extension/ComplicationViews.swift` on that branch.
- Decide whether the Contact Image "Glucose Bobble" style, which shares `GlucoseBobbleContactView` through patch 03, gets the same behaviour. The default is yes, for consistency; keep the flat arrow there only if the operator says so.
- Update the fork's bobble tests so that stale and unknown trends expect no arrow.
- Workflow: commit on the feature branch in `Trio`, then `./scripts/mid-stack-update.sh` for patch 03 and/or 09 from `Trio-dev`, then `./scripts/patch-test.sh`. Do this after TRIO-146's regeneration has landed; do not edit the patches while build 244 is in progress.
