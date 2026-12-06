+++
uid = "01a24d42-b2ee-77e7-b6b1-756ac745a879"
key = "TRIO-158"
title = "Fork Glucose Bobble matches upstream PR 1853 exactly; Background and Ring options removed"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"

[[acceptance]]
id = "AC-1"
text = "GlucoseBobbleContactView matches the PR head 03cf563b8 except for the kept static trend-rotation helpers, and the complication passes the PR's arguments (trendArrowCount, showsTrendArrow, ringFill black in full colour)"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "133d05465 — GlucoseBobbleContactView is the PR head 03cf563b8 version plus the kept rotation helpers and the contact image's hidden arrow; ComplicationBobbleContent passes trendArrowCount, showsTrendArrow and ringFill; codex-work 6fd7b23c PASS"
met_at = 2026-12-06
met_ts = "2026-12-06T22:35:51+01:00"
met_by = "claude-code"
met_commit = "8d939af5cc1b0e98887fc159a127f55f678ba2db"

[[acceptance]]
id = "AC-2"
text = "The Background and Ring options are gone from GlucoseBobbleComplicationSettings, the phone settings screen, the content key, the provider and telemetry; Show Reading Age stays; tests updated"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "133d05465 — backgroundStyle/ringStyle removed from the settings model, settings screen, content key, provider timeline and telemetry; showMinutesAgo kept; tests updated; codex-work 6fd7b23c PASS"
met_at = 2026-12-06
met_ts = "2026-12-06T22:35:51+01:00"
met_by = "claude-code"
met_commit = "8d939af5cc1b0e98887fc159a127f55f678ba2db"

[[acceptance]]
id = "AC-3"
text = "Folded into patch 09 with only this change's lines; patch-test passes and the audit passes"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "run"
evidence = "mid-stack-update --patch 09 --cherry-pick 133d05465: the patched tree's Swift code equals 133d05465 exactly; patch-test applied all patches, audit PASSED with 39 warnings"
met_at = 2026-12-06
met_ts = "2026-12-06T22:35:51+01:00"
met_by = "claude-code"
met_commit = "8d939af5cc1b0e98887fc159a127f55f678ba2db"

[[acceptance]]
id = "AC-4"
text = "On the next build, the Glucose Bobble on the watch looks like the PR's screenshots: black inside the ring, blue arrow in the ring's gap, no teal tint"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "e3ae3a4e-a641-4733-8b10-d628eb8976a3"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T21:31:18+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261206-223500-direct-133d054"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T21:34:39+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "76f20d6f-845a-4c09-9e3d-9388a500a448"
model_family = "codex"
verdict = "fail"
reviewed_commit = "06ad822a4ee5dceb2e24a409a76f70210691b6d8"
reviewed_paths = ["Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch Complication/GlucoseBobbleComplication.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "TrioTests/WatchComplicationTests.swift", "Trio Watch App Tests/Unit Tests.swift"]
recorded_at = "2026-12-06T21:33:49+00:00"

[[reviews]]
run_id = "6fd7b23c-09d2-492c-a800-a7d858bb7696"
model_family = "codex"
verdict = "pass"
reviewed_commit = "06ad822a4ee5dceb2e24a409a76f70210691b6d8"
reviewed_paths = ["Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch Complication/TrioWatchComplication.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T21:34:33+00:00"
+++

## Intent

The operator chose on 2026-12-06 to make the fork's Glucose Bobble complication match upstream PR nightscout/Trio#1853 exactly at its head 03cf563b8 ("Match the PR exactly. Then build and deploy"), so a real-watch screenshot of the PR's drawing can be taken from a fork build.

What changes in the fork (all inside patch 09, which already owns every file involved):
- `GlucoseBobbleContactView` becomes the PR's version: Trio's bobble with an `.insideRing` placement, 1 to 3 arrows, `showsTrendArrow` and a `ringFill`. The fork's `ringColor`, `arrowOutlineColor`, `trend` parameter and on-ring wedges go. The static trend-rotation helpers stay, because the phone's contact image, the settings preview and the tests call them.
- The complication draws it as the PR does: black fill inside the ring in full colour, no tint disc, no system background, the PR's digit colour, arrow count and VoiceOver trend.
- The fork's Background and Ring settings (glucose tint / system / none; trend gradient / loop status) are removed from the settings model, the phone settings screen, the content key, the provider's loop-age timeline and telemetry. "Show Reading Age" stays.

Rulings:
- Everything folds into patch 09. Patch 03 still carries the older view, which patch 09 now replaces; tidying patch 03 is a follow-up.
- The PR moves the trend triangle to `GlucoseTrendTriangle.swift`. The fork already has the identical `GlucoseTrendTriangle` in `Trio/Sources/Views/Triangle.swift`, shared with both watch targets by `scripts/sync_project_files_config.rb`, so no file is added and no project-file step is needed.
- Stored settings that still carry `backgroundStyle` or `ringStyle` decode fine: the custom decoder ignores unknown keys.
