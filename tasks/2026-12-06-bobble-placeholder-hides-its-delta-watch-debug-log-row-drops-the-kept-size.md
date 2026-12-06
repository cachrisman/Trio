+++
uid = "01a24bb4-dc5d-7256-994e-a9f5bd144f08"
key = "TRIO-157"
title = "Bobble placeholder hides its delta; watch debug log row drops the kept size"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"

[[acceptance]]
id = "AC-1"
text = "bobbleDeltaText returns nil for placeholder content, and a unit test covers it"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "06ad822a4 — bobbleDeltaText guard adds !isPlaceholder; bobbleDeltaFollowsSmallLine asserts nil for a placeholder model; codex-work b68cee52 PASS"
met_at = 2026-12-06
met_ts = "2026-12-06T15:18:46+01:00"
met_by = "claude-code"
met_commit = "fe94925b2683e4a39275c1e45fb92ae7a05e5ec9"

[[acceptance]]
id = "AC-2"
text = "The watch debug screen's Watch Logs row shows only the count to send (no KB size), with its unit test updated, and the unused ring-size state is removed"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "06ad822a4 — logRingText(pending:) returns N to send; ringBytes and the ring-size loop removed; logRing test updated; codex-work b68cee52 PASS"
met_at = 2026-12-06
met_ts = "2026-12-06T15:18:46+01:00"
met_by = "claude-code"
met_commit = "fe94925b2683e4a39275c1e45fb92ae7a05e5ec9"

[[acceptance]]
id = "AC-3"
text = "Folded into patch 09, and patch-test passes"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "run"
evidence = "mid-stack-update --patch 09 --cherry-pick 06ad822a4: patch gained only this commit's lines; patch-test applied all patches, audit PASSED with 39 warnings"
met_at = 2026-12-06
met_ts = "2026-12-06T15:18:36+01:00"
met_by = "claude-code"
met_commit = "fe94925b2683e4a39275c1e45fb92ae7a05e5ec9"

[[acceptance]]
id = "AC-4"
text = "On the next build, the gallery Bobble shows grey sample digits with no delta, and the debug screen's Watch Logs row shows only the count"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "f4d620cc-3a7c-4674-beb4-89035b44bfa4"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T14:15:34+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "b68cee52-c275-4637-8cef-e868b2eab31a"
model_family = "codex"
verdict = "pass"
reviewed_commit = "c02cd77520a1dbb3f08a9de10ec91ecdeeb0a634"
reviewed_paths = ["Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Views/Diagnostics/WatchDiagnosticsView.swift", "TrioTests/WatchComplicationTests.swift", "Trio Watch App Tests/Unit Tests.swift"]
recorded_at = "2026-12-06T14:16:37+00:00"
+++

## Intent

Two display fixes on build 245, both chosen by the operator on 2026-12-06 ("1" to: hide the Bobble's delta in the "no data" style and drop the log size; reword TRIO-154 AC-3).

1. **Bobble gallery delta.** The face editor's gallery draws the Bobble from sample data in the "no data" (placeholder) style: grey "115", no arrow, no tint. The sample's delta "0" still shows in white under the grey digits, because `ComplicationModel.bobbleDeltaText` checks staleness but not `isPlaceholder`. Every other Bobble element, and the corner complication's delta, already hides for a placeholder.
2. **Debug screen log size.** The "Watch Logs:" row reads "N to send · X KB kept". The size is the whole ring, mostly entries the phone has already acknowledged, so it says nothing about what is waiting. The pending count already shows on the "Upload:" row. The row keeps the count ("N to send") and drops the size.

Ruling: the row stays with the count rather than going away entirely, which keeps the change to one label. If the operator wants the row gone, that is a follow-up.
