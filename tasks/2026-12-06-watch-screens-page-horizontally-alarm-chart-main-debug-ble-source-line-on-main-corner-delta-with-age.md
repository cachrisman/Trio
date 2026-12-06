+++
uid = "01a24a4c-0ec8-75ad-9894-5ffa6e23cb62"
key = "TRIO-150"
title = "Watch screens page horizontally (alarm, chart, main, debug); BLE source line on main; corner delta with age"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["watch", "complication", "ui"]
parent = "01a24845-68ab-77bc-9fad-d1e621ee2305"

[[acceptance]]
id = "AC-1"
text = "Watch screens page horizontally in the order alarm, chart, main, debug; app opens on main; treatment buttons on alarm, chart, main only"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — TrioMainWatchView: .tabViewStyle(.page), tags alarm 0, chart 1, main 2, debug 3, currentPage starts at 2; the toolbar items are gated on currentPage != 3"
met_at = 2026-12-06
met_ts = "2026-12-06T08:58:30+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-2"
text = "Main screen status line shows BLE (with today count), Phone or HealthKit plus stalled/no direct"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — GlucoseTrendView.sourceSuffix appends ' · BLE · N today' (WatchGlucoseHistoryStore.bleReadingsSinceMidnight), ' · Phone' or ' · HealthKit', then ' · stalled' (yellow) or ' · no direct' (red) from WatchLinkStall.tier, in both the direct and non-direct branches"
met_at = 2026-12-06
met_ts = "2026-12-06T08:58:30+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-3"
text = "Corner complication with Corner Label = Delta shows delta and age, advancing each minute for 30 minutes through timeline entries"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — ComplicationModel.cornerText returns '<delta> • <age>' (bobbleAge) for cornerValue .delta; TrioGlucoseProvider.getTimeline uses timelineGridDates: 60 s entries for 30 min, then 5 min to 2 h, de-duplicated; tests cornerDeltaAge and timelineGrid"
met_at = 2026-12-06
met_ts = "2026-12-06T08:58:31+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-4"
text = "On build 244 the operator confirms paging, order, BLE line and corner delta+age on the watch"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "b1a6d358-64cd-4b7d-94f2-e833e1ca6967"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T07:47:14+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "7e518b1a-de75-4ec7-8251-0c6c8ba3053d"
model_family = "codex"
verdict = "fail"
reviewed_commit = "8ccc55c5bfbd7dc8f430756ae3f41142c5dfdb02"
reviewed_paths = ["Trio Watch App Extension/Alarms/WatchAlarms.swift", "Trio Watch App Extension/Alarms/WatchNotificationHandler.swift", "Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/Assets.xcassets/AccentColor.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/AppIcon.appiconset/Contents.json", "Trio Watch App Extension/Assets.xcassets/AppIcon.appiconset/trioBlack watch.png", "Trio Watch App Extension/Assets.xcassets/Colors/Background_DarkBlue.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Background_DarkerDarkBlue.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Basal.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Chart.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Insulin.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopGray.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopGreen.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopRed.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopYellow.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/TabBar.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/TempBasal.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/UAM.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/ZT.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Contents.json", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/Devices/WatchDeviceManagers.swift", "Trio Watch App Extension/Devices/WatchHealthKitFallback.swift", "Trio Watch App Extension/Devices/WatchLinkStall.swift", "Trio Watch App Extension/Devices/WatchReadingIngest.swift", "Trio Watch App Extension/Helper/ComplicationLogForwarder.swift", "Trio Watch App Extension/Helper/Helper+ButtonStyles.swift", "Trio Watch App Extension/Helper/Helper+Enums.swift", "Trio Watch App Extension/Helper/Helper+Extensions.swift", "Trio Watch App Extension/Helper/WatchErrorReporter.swift", "Trio Watch App Extension/Helper/WatchLogger+Legacy.swift", "Trio Watch App Extension/Helper/WatchLogger.swift", "Trio Watch App Extension/Helper/WatchResidentTelemetry.swift", "Trio Watch App Extension/Helper/WatchTelemetryRing.swift", "Trio Watch App Extension/Info.plist", "Trio Watch App Extension/Preview Content/Preview Assets.xcassets/Contents.json", "Trio Watch App Extension/State/WatchState+Requests.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/TrioWatchApp.entitlements", "Trio Watch App Extension/Views/Alarms/AlarmSnoozeView.swift", "Trio Watch App Extension/Views/Diagnostics/WatchDiagnosticsView.swift", "Trio Watch App Extension/Views/Glucose/GlucoseChartView.swift", "Trio Watch App Extension/Views/Glucose/GlucoseTrendView.swift", "Trio Watch App Extension/Views/Glucose/TrendShape.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Extension/Views/Treatments/AcknowledgementPendingView.swift", "Trio Watch App Extension/Views/Treatments/BolusConfirmationView.swift", "Trio Watch App Extension/Views/Treatments/BolusInputView.swift", "Trio Watch App Extension/Views/Treatments/BolusProgressOverlay.swift", "Trio Watch App Extension/Views/Treatments/CarbsInputView.swift", "Trio Watch App Extension/Views/Treatments/OverridePresetsView.swift", "Trio Watch App Extension/Views/Treatments/TempTargetPresetsView.swift", "Trio Watch App Extension/Views/Treatments/TreatmentMenuView.swift", "Trio Watch App Extension/WatchGlucoseColorComputer.swift", "Trio Watch App Extension/WatchGlucoseHistoryStore.swift", "Trio Watch Complication/Assets.xcassets/AccentColor.colorset/Contents.json", "Trio Watch Complication/Assets.xcassets/AppIcon.appiconset/Contents.json", "Trio Watch Complication/Assets.xcassets/AppIcon.appiconset/trioBlack watch.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_40x40.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_44x44 1.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_44x44.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_48x48.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/Contents.json", "Trio Watch Complication/Assets.xcassets/Contents.json", "Trio Watch Complication/Assets.xcassets/WidgetBackground.colorset/Contents.json", "Trio Watch Complication/GlucoseBobbleComplication.swift", "Trio Watch Complication/Info.plist", "Trio Watch Complication/TrioWatchComplication.entitlements", "Trio Watch Complication/TrioWatchComplication.swift", "Trio Watch App Tests/ComplicationLogTests.swift", "Trio Watch App Tests/ComplicationReloadGateTests.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch App Tests/WatchLinkStallTests.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T07:58:14+00:00"

[[reviews]]
run_id = "40f8455a-4e1b-4ba6-9d10-54c6815e0bfe"
model_family = "codex"
verdict = "pass"
reviewed_commit = "194b5ca82d2627759fa4ff30d41c3231984f9bdd"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Glucose/GlucoseTrendView.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T07:58:18+00:00"
+++

## Intent

Restore three things the operator had in build 241 and lost with upstream #1809's views. Findings: /private/tmp/claude-501/s/663534964176/scratchpad/inv-screens-complication.md (2026-12-06).

Scope agreed with the operator in chat on 2026-12-06:
- Watch app screens page horizontally (`.page`, as build 241), in the order alarm, chart, main, debug, opening on main. Treatment buttons stay in the bottom bar on alarm, chart and main, and stay hidden on debug.
- Main screen status line shows the reading source again: "BLE · N today" for direct readings (N = direct readings since midnight from the watch history store; upstream has no eligible-slot count, so no denominator), "Phone", or "HealthKit", plus " · stalled" (yellow) or " · no direct" (red) from WatchLinkStall, as in build 241.
- Corner complication: when the phone's Corner Label setting is Delta, show "<delta> • <age>" (for example "-8 • 3m", age as NOW/Nm/Nh/Nd like build 241). The timeline carries 1-minute entries for the first 30 minutes so the age advances with the clock (timeline entries, not reloads).
