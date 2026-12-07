+++
uid = "01a24f4d-196d-7271-af09-a0609ddb1d1d"
key = "TRIO-159"
title = "Fork: Glucose Bobble Classic complication and the PR's VoiceOver sentence (PR 1853 6944f297c + exp c95ac9268)"
status = "review"
kind = "code"
source = "human"
created = 2026-12-07
updated = 2026-12-07
touched = 2026-12-07
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"

[[acceptance]]
id = "AC-1"
text = "Patch 09's patched Swift equals the feature commit; patch-test applies every patch and the audit passes"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-07
evidence_kind = "run"
evidence = "patch-test 2026-12-07: all patches applied, patch-audit PASSED (39 warnings); git diff d869b0c37 tmp/watch-g7-update -- '*.swift' is empty"
met_at = 2026-12-07
met_ts = "2026-12-07T08:12:14+01:00"
met_by = "claude-code"
met_commit = "f2d1896dbc70ecee4b0402c04ca0615cb45aec5f"

[[acceptance]]
id = "AC-2"
text = "WatchComplicationTests cover the Classic kind and the VoiceOver sentence"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-07
evidence_kind = "commit"
evidence = "d869b0c37 — WatchComplicationTests: Classic and Small Arrow kinds (slots, widget kinds, 3-kind suffix, no background), HUD sentence and spoken age; Unit Tests: 8 kinds, upstream-reload set, bobbleSettingsUpstreamKinds"
met_at = 2026-12-07
met_ts = "2026-12-07T08:12:14+01:00"
met_by = "claude-code"
met_commit = "f2d1896dbc70ecee4b0402c04ca0615cb45aec5f"

[[acceptance]]
id = "AC-3"
text = "codex-work review passes (no HIGH or MEDIUM open)"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-07
evidence_kind = "note"
evidence = ".worktrees/trio-155/.task-relay/notes/20261207-080933-69000-codex-work-review.md"
met_at = 2026-12-07
met_ts = "2026-12-07T08:12:14+01:00"
met_by = "claude-code"
met_commit = "f2d1896dbc70ecee4b0402c04ca0615cb45aec5f"

[[acceptance]]
id = "AC-4"
text = "On the watch, Trio Glucose Bobble Classic (HUD arrow) and Trio Glucose Bobble Small Arrow (contact image's arrow) are offered for circular slots and each shows a full ring with the arrow outside, beside the Glucose Bobble"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-07

[[sessions]]
host = "claude-code"
ref = "20261207-080124-24082-claude-implement.md"
model_family = "claude"
started = 2026-12-07
role = "author"
started_at = "2026-12-07T07:04:02+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261207-080714-49482-claude-implement.md"
model_family = "claude"
started = 2026-12-07
role = "author"
started_at = "2026-12-07T07:07:52+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261207-080801-54556-claude-implement.md"
model_family = "claude"
started = 2026-12-07
role = "author"
started_at = "2026-12-07T07:09:29+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "29cf353c-c2ee-4af8-b77d-4b2b7eff66bb"
model_family = "codex"
verdict = "fail"
reviewed_commit = "133d054654ca3c550dccb05a04ef09f52eda8cc6"
reviewed_paths = ["Trio Watch App Extension/ComplicationViews.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "TrioTests/WatchComplicationTests.swift", "Trio Watch App Tests/Unit Tests.swift"]
recorded_at = "2026-12-07T07:07:13+00:00"

[[reviews]]
run_id = "5bfda1f8-8309-4adb-9ed4-987edbf10737"
model_family = "codex"
verdict = "pass"
reviewed_commit = "133d054654ca3c550dccb05a04ef09f52eda8cc6"
reviewed_paths = ["Trio Watch App Extension/ComplicationViews.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio Watch App Extension/State/WatchState.swift", "TrioTests/WatchComplicationTests.swift", "Trio Watch App Tests/Unit Tests.swift"]
recorded_at = "2026-12-07T07:11:08+00:00"

[[reviews]]
run_id = "bb72bfba-e0b7-4501-bbf3-55e285c15a61"
model_family = "codex"
verdict = "pass"
reviewed_commit = "d869b0c37cc0e37ac792b9d8dd67391056de3e7d"
reviewed_paths = ["Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift"]
recorded_at = "2026-12-07T08:21:07+00:00"
+++

## Intent

The operator wants three complications side by side on one watch face to compare them: the contact image, the Glucose Bobble, and a new Glucose Bobble Classic. The request came from the upstream PR session and was confirmed by the operator in chat on 2026-12-07: "Once the 3 complications are built, then build and deploy".

Port two commits from the PR worktree (branch exp/glucose-bobble-classic) into the fork's patch 09, after TRIO-158's port of 03cf563b8:

1. **6944f297c:** VoiceOver speaks the Glucose Bobble the way Trio's glucose bobble does (the HUD sentence). It is on the PR branch; build 246 predates it.
2. **c95ac9268:** adds ComplicationKind.glucoseBobbleClassic and a TrioGlucoseBobbleClassicComplication widget (circular only): a full ring with the arrow outside it, in the HUD's proportions. It is an experiment and is not on the PR branch; whether it goes upstream is undecided.

The fork's own changes on top of the PR stay as they are: the static trend-rotation helpers, the hidden outside-ring arrow for no reading or an unknown trend, showsAccessoryBackground, and the placeholder hiding its delta. No new files and no project.pbxproj edits.


## Port notes (2026-12-07)

- Ported 6944f297c, c95ac9268, ebae14590 and 7f3c46030 as feature commit d869b0c37, folded into patch 09. The three bobble complications are Trio Glucose Bobble, Trio Glucose Bobble Classic (HUD arrow) and Trio Glucose Bobble Small Arrow (the contact image's arrow).
- **Fork wiring:** the Classic and Small Arrow use the upstream TrioGlucoseProvider and reloader, not the Bobble's own provider and gates. A Bobble settings change reloads them through WatchState.bobbleSettingsUpstreamKinds, which was review round 1's MEDIUM.
- **Deferred LOW:** the phone's complication preview screen draws the new kinds with the default Bobble settings, so it shows the reading age even when Show Reading Age is off.


- **89911b3dd** (feature commit a701eea1f, folded into patch 09): keeps the Classic's and the Small Arrow's arrow inside the slot. codex-work review PASSED. Not in build 247.
