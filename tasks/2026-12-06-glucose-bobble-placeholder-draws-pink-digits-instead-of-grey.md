+++
uid = "01a24b28-1392-74f5-90e7-c92fd3cf84a4"
key = "TRIO-154"
title = "Glucose Bobble placeholder draws pink digits instead of grey"
status = "in-progress"
kind = "code"
source = "agent-discovered"
source_ref = "pr1853-placeholder-pink-fe759bec3"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["watch", "complication", "glucose-bobble"]
files = ["Trio Watch App Extension/ComplicationViews.swift", "TrioTests/WatchComplicationTests.swift"]
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"
priority = 2

[[acceptance]]
id = "AC-1"
text = "On the fork branch, the placeholder Bobble's digits use the stale grey and lighterSameHueColor returns saturation 0 for an achromatic hex; WatchComplicationTests covers both"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "8cc770814"
met_at = 2026-12-06
met_ts = "2026-12-06T13:03:24+01:00"
met_by = "claude-code"
met_commit = "fd49310b00ba6d1a75f8ec20f6729c31b58185ee"

[[acceptance]]
id = "AC-2"
text = "Patch 09 regenerated with only these lines added vs the committed patch; patch-test.sh applies all patches and patch-audit PASSES"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "run"
evidence = "patch 09 regenerated with mid-stack-update --cherry-pick 8cc770814 --feature-branch hstack/09; the patch diff vs HEAD is only 8cc770814's 4 changed and 3 added lines plus header churn; patch-test.sh applied all 16 patches, patch-audit PASSED (39 warnings)"
met_at = 2026-12-06
met_ts = "2026-12-06T13:05:21+01:00"
met_by = "claude-code"
met_commit = "f280e2153646b98d55c87e8b3cbf93a617eb097c"

[[acceptance]]
id = "AC-3"
text = "On the next build, the Bobble in the watch face editor's complication gallery shows grey sample digits with no arrow and no delta, not pink"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "3459cddd-1c2b-41a8-8b30-47faa6b5bf2f"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T11:41:58+00:00"
orchestrator = "d55e3b46-5dd7-474f-8dea-b5c15669f39e"
+++

## Intent

The Glucose Bobble placeholder (no reading yet, for example in the watch face editor's complication gallery) draws pink-red "--" digits instead of grey. The placeholder state's `glucoseColorHex` is `#ffffff`. `ComplicationModel.bobbleValueColor` passes it to `lighterSameHueColor(hex:)`, which leaves hue 0 (red) for an achromatic colour and returns `Color(hue: 0, saturation: 0.45, brightness: 1)`, i.e. pink.

Found by rendering the upstream PR's Bobble in the simulator (nightscout/Trio#1853, fixed there in fe759bec3). The fork's patch 09 has the same code.

Fix: `bobbleValueColor` returns the stale grey for a placeholder as well as for a stale reading, and `lighterSameHueColor` keeps saturation 0 for an achromatic colour. Tests in `WatchComplicationTests`.

The phone settings preview's `lighterSameHueGlucoseColor` in `GlucoseBobbleComplicationSettingsView.swift` uses UIKit HSB and only sees real glucose colours, so it is left alone.
