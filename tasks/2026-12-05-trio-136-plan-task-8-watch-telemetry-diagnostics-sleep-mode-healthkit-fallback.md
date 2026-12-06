+++
uid = "01a2484c-029a-70e4-b0b7-34ccd6ae42ab"
key = "TRIO-143"
title = "TRIO-136 plan Task 8: Watch telemetry, diagnostics, sleep mode, HealthKit fallback"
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
text = "Plan Task 8 steps done and statically reviewed (diff vs base, deletions listed)"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-05
evidence_kind = "commit"
evidence = "f9de4ea5a — Task 8 range 957999e0c..f9de4ea5a, codex review clean after 2 fix rounds (Trio-g7hybrid note 20261206-021409-17349-codex-work-review.md)"
met_at = 2026-12-06
met_ts = "2026-12-06T02:14:51+01:00"
met_by = "claude-code"
met_commit = "97b2ec5b0282057468127dcda053312a2e487214"

[[sessions]]
host = "claude-code"
ref = "0010815d-3af2-418e-b5b4-9c76f2c738fa"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T01:13:45+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "e7f7b30e-8583-4b1b-b65e-ef410af819f0"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T02:31:22+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "d2820969-963f-4a0f-a916-7b1c4f626899"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T02:37:39+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "20261206-034500-direct-a74eaa3b0"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T02:40:57+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "db4a4ec0-e76e-4ba1-b163-1dd1a739ad58"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T02:43:15+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "a5308f6d-cd59-4517-a5e6-3c127cd173d0"
model_family = "codex"
verdict = "fail"
reviewed_commit = "957999e0cfde519c710aaaea80fcd67ac80cf021"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "TrioTests/SleepModeProviderTests.swift"]
recorded_at = "2026-12-06T01:05:43+00:00"

[[reviews]]
run_id = "95ce7da0-5886-4a7f-a7c1-53b8d621691e"
model_family = "codex"
verdict = "fail"
reviewed_commit = "ff7137f71bfa4336403499c95bffbaeec16698e7"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "Trio/Sources/Services/WatchManager/ComplicationTransferAgeGate.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "TrioTests/ComplicationTransferAgeGateTests.swift", "TrioTests/SleepModeProviderTests.swift"]
recorded_at = "2026-12-06T01:12:44+00:00"

[[reviews]]
run_id = "0153e51a-fa7c-417a-8597-5a332c86327b"
model_family = "codex"
verdict = "pass"
reviewed_commit = "f9de4ea5a0a066990844580b1ac7b6fd931c938b"
reviewed_paths = ["Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "Trio/Sources/Services/WatchManager/ComplicationTransferAgeGate.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "TrioTests/ComplicationTransferAgeGateTests.swift", "TrioTests/SleepModeProviderTests.swift"]
recorded_at = "2026-12-06T01:14:50+00:00"

[[reviews]]
run_id = "58bd6480-5e83-482f-b2ca-38b28ce74577"
model_family = "codex"
verdict = "pass"
reviewed_commit = "8447c32b8379ec2d8f71b950bcaa3f70c848b0ed"
reviewed_paths = ["Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Tests/Unit Tests.swift"]
recorded_at = "2026-12-06T02:29:06+00:00"

[[reviews]]
run_id = "2e5d526a-87e2-41a3-85fe-d971b4cb32f3"
model_family = "codex"
verdict = "fail"
reviewed_commit = "a74eaa3b0eebe3c36b2d3017b08194970a239540"
recorded_at = "2026-12-06T02:44:37+00:00"

[[reviews]]
run_id = "0668ecf8-3132-4eda-8c73-245a6e42ab3b"
model_family = "codex"
verdict = "pass"
reviewed_commit = "8e1f57d0e686bb18765d916349f12672b6e9ff31"
recorded_at = "2026-12-06T02:44:52+00:00"

[[reviews]]
run_id = "f61650a5-21f1-497e-b73c-c19d50f93a35"
model_family = "codex"
verdict = "fail"
reviewed_commit = "14be17dc0f678ad02ff8eee03b321e4bb584b975"
reviewed_paths = [".gitmodules", "Trio Watch App Extension/Alarms/WatchNotificationHandler.swift", "Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/Helper/WatchLogger.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Application/TrioApp.swift", "Trio/Sources/Helpers/DynamicGlucoseColor.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Helpers/GlucoseHueColor.swift", "Trio/Sources/Logger/Watch/WatchCrashlyticsForwarder.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Logger/Watch/WatchLogIngest.swift", "Trio/Sources/Models/GlucoseAlerts/GlucoseAlertConfiguration.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/NightscoutAlgorithmSettings.swift", "Trio/Sources/Models/NightscoutStatus.swift", "Trio/Sources/Models/NotificationIdentifiers.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/GlucoseAlerts/View/GlucoseAlertsRootView.swift", "Trio/Sources/Modules/Home/View/Header/CurrentGlucoseView.swift", "Trio/Sources/Modules/Treatments/View/TreatmentsRootView.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/Alerts/ForecastedGlucoseEvaluator.swift", "Trio/Sources/Services/Alerts/GlucoseAlertCoordinator.swift", "Trio/Sources/Services/Alerts/TrioUserNotificationAlertScheduler.swift", "Trio/Sources/Services/ContactImage/ContactPicture.swift", "Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio/Sources/Services/Network/Nightscout/NightscoutManager.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Services/UserNotifications/UserNotificationsManager.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathLoopRace.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathPolicy.swift", "Trio/Sources/Services/WatchManager/ComplicationTransferAgeGate.swift", "Trio/Sources/Services/WatchManager/WatchStatePushDedup.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "Trio/Sources/Views/Triangle.swift", "TrioTests/ComplicationFastPathLoopRaceTests.swift", "TrioTests/ComplicationFastPathPolicyTests.swift", "TrioTests/ComplicationTransferAgeGateTests.swift", "TrioTests/ForecastedGlucoseEvaluatorTests.swift", "TrioTests/GlucoseAlertCoordinatorTests.swift", "TrioTests/SleepModeProviderTests.swift", "TrioTests/WatchComplicationTests.swift", "TrioTests/WatchStatePushDedupTests.swift"]
recorded_at = "2026-12-06T02:44:48+00:00"

[[reviews]]
run_id = "362b7f9b-60b3-40c4-a417-f43e444ea4b9"
model_family = "codex"
verdict = "fail"
reviewed_commit = "8447c32b8379ec2d8f71b950bcaa3f70c848b0ed"
reviewed_paths = [".gitmodules", "Trio Watch App Extension/Alarms/WatchNotificationHandler.swift", "Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/Helper/WatchLogger.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Application/TrioApp.swift", "Trio/Sources/Helpers/DynamicGlucoseColor.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Helpers/GlucoseHueColor.swift", "Trio/Sources/Logger/Watch/WatchCrashlyticsForwarder.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Logger/Watch/WatchLogIngest.swift", "Trio/Sources/Models/GlucoseAlerts/GlucoseAlertConfiguration.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/NightscoutAlgorithmSettings.swift", "Trio/Sources/Models/NightscoutStatus.swift", "Trio/Sources/Models/NotificationIdentifiers.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/GlucoseAlerts/View/GlucoseAlertsRootView.swift", "Trio/Sources/Modules/Home/View/Header/CurrentGlucoseView.swift", "Trio/Sources/Modules/Treatments/View/TreatmentsRootView.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/Alerts/ForecastedGlucoseEvaluator.swift", "Trio/Sources/Services/Alerts/GlucoseAlertCoordinator.swift", "Trio/Sources/Services/Alerts/TrioUserNotificationAlertScheduler.swift", "Trio/Sources/Services/ContactImage/ContactPicture.swift", "Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio/Sources/Services/Network/Nightscout/NightscoutManager.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Services/UserNotifications/UserNotificationsManager.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathLoopRace.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathPolicy.swift", "Trio/Sources/Services/WatchManager/ComplicationTransferAgeGate.swift", "Trio/Sources/Services/WatchManager/WatchStatePushDedup.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "Trio/Sources/Views/Triangle.swift", "TrioTests/ComplicationFastPathLoopRaceTests.swift", "TrioTests/ComplicationFastPathPolicyTests.swift", "TrioTests/ComplicationTransferAgeGateTests.swift", "TrioTests/ForecastedGlucoseEvaluatorTests.swift", "TrioTests/GlucoseAlertCoordinatorTests.swift", "TrioTests/SleepModeProviderTests.swift", "TrioTests/WatchComplicationTests.swift", "TrioTests/WatchStatePushDedupTests.swift"]
recorded_at = "2026-12-06T02:44:49+00:00"

[[reviews]]
run_id = "b7e795ae-d961-4ad5-bf77-34eeecaac5e1"
model_family = "codex"
verdict = "fail"
reviewed_commit = "b4a9174acc4e6dfea1e3a8565cabf34d687ab87e"
reviewed_paths = [".gitmodules", "Trio Watch App Extension/Alarms/WatchNotificationHandler.swift", "Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/Helper/WatchLogger.swift", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Application/TrioApp.swift", "Trio/Sources/Helpers/DynamicGlucoseColor.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Helpers/GlucoseHueColor.swift", "Trio/Sources/Logger/Watch/WatchCrashlyticsForwarder.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Logger/Watch/WatchLogIngest.swift", "Trio/Sources/Models/GlucoseAlerts/GlucoseAlertConfiguration.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/NightscoutAlgorithmSettings.swift", "Trio/Sources/Models/NightscoutStatus.swift", "Trio/Sources/Models/NotificationIdentifiers.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/GlucoseAlerts/View/GlucoseAlertsRootView.swift", "Trio/Sources/Modules/Home/View/Header/CurrentGlucoseView.swift", "Trio/Sources/Modules/Treatments/View/TreatmentsRootView.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/Alerts/ForecastedGlucoseEvaluator.swift", "Trio/Sources/Services/Alerts/GlucoseAlertCoordinator.swift", "Trio/Sources/Services/Alerts/TrioUserNotificationAlertScheduler.swift", "Trio/Sources/Services/ContactImage/ContactPicture.swift", "Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio/Sources/Services/Network/Nightscout/NightscoutManager.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Services/UserNotifications/UserNotificationsManager.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathLoopRace.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathPolicy.swift", "Trio/Sources/Services/WatchManager/ComplicationTransferAgeGate.swift", "Trio/Sources/Services/WatchManager/WatchStatePushDedup.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "Trio/Sources/Views/Triangle.swift", "TrioTests/ComplicationFastPathLoopRaceTests.swift", "TrioTests/ComplicationFastPathPolicyTests.swift", "TrioTests/ComplicationTransferAgeGateTests.swift", "TrioTests/ForecastedGlucoseEvaluatorTests.swift", "TrioTests/GlucoseAlertCoordinatorTests.swift", "TrioTests/SleepModeProviderTests.swift", "TrioTests/WatchComplicationTests.swift", "TrioTests/WatchStatePushDedupTests.swift"]
recorded_at = "2026-12-06T02:44:51+00:00"

[[reviews]]
run_id = "4656d524-fc92-4a7c-afb6-76a646ed70b6"
model_family = "codex"
verdict = "fail"
reviewed_commit = "8ccc55c5bfbd7dc8f430756ae3f41142c5dfdb02"
reviewed_paths = [".gitmodules", "Trio Watch App Extension/Alarms/WatchNotificationHandler.swift", "Trio Watch App Extension/App/TrioWatchApp.swift", "Trio Watch App Extension/App/TrioWatchAppDelegate.swift", "Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch App Extension/Devices/WatchCGMHost.swift", "Trio Watch App Extension/Helper/WatchLogger.swift", "Trio Watch App Extension/Info.plist", "Trio Watch App Extension/State/WatchState.swift", "Trio Watch App Extension/TrioWatchApp.entitlements", "Trio Watch App Extension/Views/Main/TrioMainWatchView.swift", "Trio Watch App Tests/Unit Tests.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Application/TrioApp.swift", "Trio/Sources/Helpers/DynamicGlucoseColor.swift", "Trio/Sources/Helpers/G7StructuredTelemetryLogLine.swift", "Trio/Sources/Helpers/GlucoseHueColor.swift", "Trio/Sources/Logger/Watch/WatchCrashlyticsForwarder.swift", "Trio/Sources/Logger/Watch/WatchLogEntry.swift", "Trio/Sources/Logger/Watch/WatchLogIngest.swift", "Trio/Sources/Models/GlucoseAlerts/GlucoseAlertConfiguration.swift", "Trio/Sources/Models/GlucoseBobbleComplicationSettings.swift", "Trio/Sources/Models/NightscoutAlgorithmSettings.swift", "Trio/Sources/Models/NightscoutStatus.swift", "Trio/Sources/Models/NotificationIdentifiers.swift", "Trio/Sources/Models/TrioSettings.swift", "Trio/Sources/Models/WatchMessageKeys.swift", "Trio/Sources/Models/WatchState.swift", "Trio/Sources/Modules/GlucoseAlerts/View/GlucoseAlertsRootView.swift", "Trio/Sources/Modules/Home/View/Header/CurrentGlucoseView.swift", "Trio/Sources/Modules/Treatments/View/TreatmentsRootView.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "Trio/Sources/Modules/WatchConfig/View/WatchConfigAppleWatchView.swift", "Trio/Sources/Modules/WatchConfig/WatchConfigStateModel.swift", "Trio/Sources/Services/Alerts/ForecastedGlucoseEvaluator.swift", "Trio/Sources/Services/Alerts/GlucoseAlertCoordinator.swift", "Trio/Sources/Services/Alerts/TrioUserNotificationAlertScheduler.swift", "Trio/Sources/Services/ContactImage/ContactPicture.swift", "Trio/Sources/Services/ContactImage/GlucoseBobbleContactView.swift", "Trio/Sources/Services/Network/Nightscout/NightscoutManager.swift", "Trio/Sources/Services/SleepMode/SleepModeProvider.swift", "Trio/Sources/Services/UserNotifications/UserNotificationsManager.swift", "Trio/Sources/Services/WatchManager/AppleWatchManager.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathLoopRace.swift", "Trio/Sources/Services/WatchManager/ComplicationFastPathPolicy.swift", "Trio/Sources/Services/WatchManager/ComplicationTransferAgeGate.swift", "Trio/Sources/Services/WatchManager/WatchStatePushDedup.swift", "Trio/Sources/Shortcuts/SleepFocusFilterIntent.swift", "Trio/Sources/Views/Triangle.swift", "TrioTests/ComplicationFastPathLoopRaceTests.swift", "TrioTests/ComplicationFastPathPolicyTests.swift", "TrioTests/ComplicationTransferAgeGateTests.swift", "TrioTests/ForecastedGlucoseEvaluatorTests.swift", "TrioTests/GlucoseAlertCoordinatorTests.swift", "TrioTests/SleepModeProviderTests.swift", "TrioTests/WatchComplicationTests.swift", "TrioTests/WatchStatePushDedupTests.swift"]
recorded_at = "2026-12-06T07:26:49+00:00"
+++

## Intent

Implements Task 8 (Watch telemetry, diagnostics, sleep mode, HealthKit fallback) of docs/superpowers/plans/2026-12-05-watch-g7-hybrid-reconciliation.md, part of the watch G7 hybrid reconciliation with upstream #1809.
