+++
uid = "01a24a4c-0d8e-7131-8654-839d7448c61c"
key = "TRIO-149"
title = "Watch debug screen reads live data under the hybrid; HealthKit read permission requested again"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["watch", "diagnostics", "healthkit"]
parent = "01a24845-68ab-77bc-9fad-d1e621ee2305"

[[acceptance]]
id = "AC-1"
text = "Watch requests HealthKit blood-glucose read access about 10 s after becoming active and then registers the observer; enabling the fallback toggle registers without a relaunch"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — WatchHealthKitFallback.requestAuthorizationIfNeededAndRegister asks for the read grant when it was never decided (read only), then registers the observer and background delivery; TrioWatchApp schedules it 10 s after .active and cancels it on inactive or background; a foreground check and an in-flight guard prevent duplicate or background requests; WatchState.setHealthKitFallbackDisabled(false) calls it. codex review PASS (note 20261206-085636-83981)"
met_at = 2026-12-06
met_ts = "2026-12-06T08:58:29+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-2"
text = "Every debug-screen row, toggle and button listed in the task body reads a value something still writes under the hybrid, or is removed"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — each debug row now reads live state: G7 acquisition (arm flag); Since EGV and Last BLE EGV from the manager's persisted latestReadingTimestamp and latestReading; Status falls back to lifecycleState; Reading directly from shownSource == .own; Sensor link also from activePeripheralStateRaw == 2; Last data stamped on phone, direct and HealthKit readings; Flush chains shipNow; Force reload also reloads installed kinds; Request data reports Phone unreachable; the toggles are kept"
met_at = 2026-12-06
met_ts = "2026-12-06T08:58:30+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-3"
text = "Legacy watch_log_*.txt files are deleted at launch and the Logs section shows WatchLogRing/shipper state"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "194b5ca82 — WatchReadingIngest.removeLegacyLogFiles deletes Documents/logs/watch_log_*.txt once per launch (from clearLegacyState) and logs the counts; the Logs row shows WatchLogRing pending entries (nextSeq - 1 - ackedSeq) and ring bytes; Upload shows Clean or N pending · D drain files; unit tests in Trio Watch App Tests"
met_at = 2026-12-06
met_ts = "2026-12-06T08:58:30+01:00"
met_by = "claude-code"
met_commit = "702bea43400c13780b9c6a953357944c8825ac0d"

[[acceptance]]
id = "AC-4"
text = "On build 244 the debug screen ring, Last/Next connect, Last BLE EGV, Last data and Logs show live values"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "e8683237-f695-4b36-a760-cab3d63c6d9f"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T07:45:58+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "3117207f-b241-4467-bb91-ea7cf2090303"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T07:50:54+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "661d87df-9e6c-4bff-a6f0-9833b99877bd"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T07:52:43+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261206-090845-direct-bbf580ae4"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T08:08:45+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "7e518b1a-de75-4ec7-8251-0c6c8ba3053d"
model_family = "codex"
verdict = "fail"
reviewed_commit = "8ccc55c5bfbd7dc8f430756ae3f41142c5dfdb02"
reviewed_paths = ["Trio Watch App Extension/Alarms/WatchAlarms.swift", "Trio Watch App Extension/Alarms/WatchNotificationHandler.swift", "Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/Assets.xcassets/AccentColor.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/AppIcon.appiconset/Contents.json", "Trio Watch App Extension/Assets.xcassets/AppIcon.appiconset/trioBlack watch.png", "Trio Watch App Extension/Assets.xcassets/Colors/Background_DarkBlue.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Background_DarkerDarkBlue.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Basal.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Chart.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/Insulin.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopGray.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopGreen.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopRed.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/LoopYellow.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/TabBar.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/TempBasal.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/UAM.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Colors/ZT.colorset/Contents.json", "Trio Watch App Extension/Assets.xcassets/Contents.json", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/Devices/WatchDeviceManagers.swift", "Trio Watch App Extension/Devices/WatchHealthKitFallback.swift", "Trio Watch App Extension/Devices/WatchLinkStall.swift", "Trio Watch App Extension/Devices/WatchReadingIngest.swift", "Trio Watch App Extension/Helper/ComplicationLogForwarder.swift", "Trio Watch App Extension/Helper/Helper+ButtonStyles.swift", "Trio Watch App Extension/Helper/Helper+Enums.swift", "Trio Watch App Extension/Helper/Helper+Extensions.swift", "Trio Watch App Extension/Helper/WatchErrorReporter.swift", "Trio Watch App Extension/Helper/WatchLogger+Legacy.swift", "Trio Watch App Extension/Helper/WatchLogger.swift", "Trio Watch App Extension/Helper/WatchResidentTelemetry.swift", "Trio Watch App Extension/Helper/WatchTelemetryRing.swift", "Trio Watch App Extension/Info.plist", "Trio Watch App Extension/Preview Content/Preview Assets.xcassets/Contents.json", "Trio Watch App Extension/State/WatchState+Requests.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/TrioWatchApp.entitlements", "Trio Watch App Extension/Views/Alarms/AlarmSnoozeView.swift", "Trio Watch App Extension/Views/Diagnostics/WatchDiagnosticsView.swift", "Trio Watch App Extension/Views/Glucose/GlucoseChartView.swift", "Trio Watch App Extension/Views/Glucose/GlucoseTrendView.swift", "Trio Watch App Extension/Views/Glucose/TrendShape.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Extension/Views/Treatments/AcknowledgementPendingView.swift", "Trio Watch App Extension/Views/Treatments/BolusConfirmationView.swift", "Trio Watch App Extension/Views/Treatments/BolusInputView.swift", "Trio Watch App Extension/Views/Treatments/BolusProgressOverlay.swift", "Trio Watch App Extension/Views/Treatments/CarbsInputView.swift", "Trio Watch App Extension/Views/Treatments/OverridePresetsView.swift", "Trio Watch App Extension/Views/Treatments/TempTargetPresetsView.swift", "Trio Watch App Extension/Views/Treatments/TreatmentMenuView.swift", "Trio Watch App Extension/WatchGlucoseColorComputer.swift", "Trio Watch App Extension/WatchGlucoseHistoryStore.swift", "Trio Watch Complication/Assets.xcassets/AccentColor.colorset/Contents.json", "Trio Watch Complication/Assets.xcassets/AppIcon.appiconset/Contents.json", "Trio Watch Complication/Assets.xcassets/AppIcon.appiconset/trioBlack watch.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_40x40.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_44x44 1.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_44x44.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/ComplicationIcon_48x48.png", "Trio Watch Complication/Assets.xcassets/ComplicationIcon.imageset/Contents.json", "Trio Watch Complication/Assets.xcassets/Contents.json", "Trio Watch Complication/Assets.xcassets/WidgetBackground.colorset/Contents.json", "Trio Watch Complication/GlucoseBobbleComplication.swift", "Trio Watch Complication/Info.plist", "Trio Watch Complication/TrioWatchComplication.entitlements", "Trio Watch Complication/TrioWatchComplication.swift", "Trio Watch App Tests/ComplicationLogTests.swift", "Trio Watch App Tests/ComplicationReloadGateTests.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch App Tests/WatchLinkStallTests.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T07:58:13+00:00"

[[reviews]]
run_id = "694f2b42-aa3d-4014-9515-8a9a89d1eaee"
model_family = "codex"
verdict = "fail"
reviewed_commit = "8ccc55c5bfbd7dc8f430756ae3f41142c5dfdb02"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/Devices/WatchHealthKitFallback.swift", "Trio Watch Complication/TrioWatchComplication.swift"]
recorded_at = "2026-12-06T07:58:15+00:00"

[[reviews]]
run_id = "40f8455a-4e1b-4ba6-9d10-54c6815e0bfe"
model_family = "codex"
verdict = "pass"
reviewed_commit = "194b5ca82d2627759fa4ff30d41c3231984f9bdd"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Glucose/GlucoseTrendView.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T07:58:17+00:00"

[[reviews]]
run_id = "8ccd5354-69ac-4bb7-82db-a6a561e0ff4b"
model_family = "codex"
verdict = "pass"
reviewed_commit = "bbf580ae4c95baee7db087e57eace034c460b1f0"
reviewed_paths = ["Trio Watch App Extension/State/WatchState.swift"]
recorded_at = "2026-12-06T09:16:03+00:00"
+++

## Intent

Rework the watch debug screen so every line reads live data under the hybrid, and restore the HealthKit read-permission request the reconciliation dropped. Findings: /private/tmp/claude-501/s/663534964176/scratchpad/inv-debug-screen.md and inv-watch-logs.md (2026-12-06), and the whole-branch codex review MEDIUM (run 4656d524).

Scope agreed with the operator in chat on 2026-12-06:
- HealthKit: about 10 s after the watch app becomes active, request blood-glucose read access, then register the observer and background delivery (as build 241 did). Turning the HealthKit fallback toggle on registers at once instead of after a relaunch.
- Show a "G7 acquisition: upstream/stock" line again.
- Data store "Last data": write lastDataReceivedAt again on phone payloads, direct readings and HealthKit readings.
- Logs: delete leftover Documents/logs/watch_log_*.txt at launch; show the live WatchLogRing / shipper state (pending lines and bytes, last sent, last acked) instead of the legacy file count.
- "Reading directly" reflects whether the watch is talking to the sensor; "Since EGV" survives a relaunch.
- Keep the Reading ingest, Reload gating and HealthKit fallback toggles.
- Flush logs ships immediately after the drain; Force reload reloads every complication kind; Request data does not claim to request when the phone is unreachable.
