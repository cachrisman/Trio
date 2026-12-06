+++
uid = "01a2484c-0175-7339-b196-4025ad790b63"
key = "TRIO-142"
title = "TRIO-136 plan Task 7: Complications inside upstream's system, Bobble as sixth kind (patch 04 folded into 09)"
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
text = "Plan Task 7 steps done and statically reviewed (diff vs base, deletions listed)"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-05
evidence_kind = "commit"
evidence = "1733ca4eb — Task 7 range 71af865cc..1733ca4eb, codex review clean after 3 fix rounds (Trio-g7hybrid note 20261206-014747-33339-codex-work-review.md)"
met_at = 2026-12-06
met_ts = "2026-12-06T01:48:42+01:00"
met_by = "claude-code"
met_commit = "97b2ec5b0282057468127dcda053312a2e487214"

[[sessions]]
host = "claude-code"
ref = "8c866d95-bfff-4397-9522-97868af86e92"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:12:39+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "49905d4e-4b00-495e-9e15-b05d51e14dfa"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:14:15+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "486e4139-5ea6-4d39-80f9-6817bd53d14f"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:15:41+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "894354e0-9ca3-4187-b7b4-4b85127dbcf4"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:16:41+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "925cd802-3321-48ec-96b2-8d73f6887707"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:21:03+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "f4af6dff-d7d1-4f24-9900-0f73bcae0f94"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:25:09+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "63834f70-b299-426b-87e1-8d90a13e3cb3"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:32:54+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "a7d1a505-4ee9-4845-a93e-67b545ae3a0a"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:35:34+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "04d2fd42-c15e-4334-9a32-7fb588cc3a38"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:37:25+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "9e4c06fb-efc1-4edb-97b4-0db0359a748b"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:43:17+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "e012ea22-d14d-4f4f-809f-bef06e74399b"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T00:47:12+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "7faf9abb-3400-4aa3-bd1a-bb9c035ceeaf"
model_family = "codex"
verdict = "fail"
reviewed_commit = "71af865ccd194a0cb2c8264a52c67b3ef1edf57a"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T00:29:41+00:00"

[[reviews]]
run_id = "477a1fc6-c8eb-4162-a3a9-a85b25e42471"
model_family = "codex"
verdict = "fail"
reviewed_commit = "94e2f349930d0fa4f0ffc89999180943ddaff436"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T00:41:24+00:00"

[[reviews]]
run_id = "b8a5cf41-9d2b-4aaf-88de-55e82a99d998"
model_family = "codex"
verdict = "fail"
reviewed_commit = "a46e36c72af886c070fcbd51ec76f5c35103b578"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T00:46:03+00:00"

[[reviews]]
run_id = "4a9bd826-0c2a-4831-912d-b03ad9d5a8b6"
model_family = "codex"
verdict = "pass"
reviewed_commit = "1733ca4eb73756919a88aaa9f27fb950ce7c2979"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T00:48:29+00:00"
+++

## Intent

Implements Task 7 (Complications inside upstream's system, Bobble as sixth kind (patch 04 folded into 09)) of docs/superpowers/plans/2026-12-05-watch-g7-hybrid-reconciliation.md, part of the watch G7 hybrid reconciliation with upstream #1809.


## Task 7 Step 2: fork reload gates vs upstream #1809

Upstream (`ComplicationReloader` in `ComplicationState.swift`, `WatchState.saveComplicationSnapshot`): every saved `ComplicationState` that differs from the last one reloads the installed upstream kinds, with no content gate, no debounce, no trailing reload, no servicing check, no open or close refresh. Freshness is handled in the provider timeline (`staleTransitionDates`, `loopFreshnessTransitionDates`) and `ownReadingFreshFor` / `TrioComplicationSnapshot.freshFor` (both 330 s) in the reading seam.

| Fork gate | Upstream covers it? | Decision |
|---|---|---|
| TRIO-118 trailing reload after a debounced save (reload coalescing never drops the last save) | No: upstream has no coalescing, so no trailing reload is needed there | Kept, Bobble only (store) |
| TRIO-120 content-key gate (reload only when a displayed field changed) | No | Kept, Bobble only; the key now includes the Bobble settings string `bobbleSettingsKey` and no loop date |
| TRIO-120 servicing check, launch reconcile, sleep-gap reload, installed-kinds tracking | No | Kept, Bobble only; launch reconcile is called from `TrioWatchApp.init` |
| TRIO-126 open and close refresh | No | Kept, Bobble only; wired in `TrioWatchApp` scene-phase handling |
| TRIO-126 per-kind run keys / open-to-run telemetry | No | Kept, Bobble only |
| Stale transitions (face blanks when the reading goes stale) | Yes: `staleTransitionDates` in the timeline | Bobble provider reuses `staleTransitionDates`; store keeps no stale logic of its own beyond the content key |
| 330 s own-reading freshness / phone fallback | Yes (`ownReadingFreshFor`, Task 6 seam) | Nothing added |
| Loop-age staleness | Yes (`loopFreshnessTransitionDates`) | Not applicable: the Bobble shows no loop status, so `bobbleLastLoopDateProvider` is `{ nil }` |
| Reload of the app-icon kind (`TrioWatchComplication`) | n/a | Dropped: it has no content to refresh and is no longer gated |
| Reloads of the five upstream kinds | Yes (`ComplicationReloader`) | Left to upstream; `WatchState.upstreamReloadedWidgetKinds` excludes the Bobble so no kind is reloaded twice |
| Bobble settings change (Color Mode, Small Line is Delta, Mark Stale After) | Reloads upstream kinds only | New: `saveComplicationSnapshot` compares `bobbleSettingsKey` and calls `reloadGlucoseBobbleKind(caller: "bobble_settings")`, which bypasses the content gate |

Not carried over: the fork's own Bobble settings model and its settings view (upstream's slot settings carry Color Mode, Small Line and Mark Stale After; the model file never existed on this branch); ring style, background style and show-minutes options; the fixed 12-minute stale threshold (now Mark Stale After, default 15).
