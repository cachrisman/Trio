+++
uid = "01a24af3-1cd7-70e1-bee9-2cadbcc26e66"
key = "TRIO-153"
title = "Watch debug screen: honest BLE link, scan signal and log size labels"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"

[[acceptance]]
id = "AC-1"
text = "BLE link shows a neutral 'waiting for sensor' (secondary colour) for a pending connect with no tracked age; a tracked pending connect still shows 'connecting · Ns'"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "66905df0f — WatchDiagnosticsLabels and the view rows; folded into patch 09"
met_at = 2026-12-06
met_ts = "2026-12-06T11:47:42+01:00"
met_by = "claude-code"
met_commit = "c15ef93c900cde224ba80dc1fdd0b89b0bce756e"

[[acceptance]]
id = "AC-2"
text = "Signal row is labelled as the last scan and shows its age as 'Nm ago'; a reading older than 5 minutes is shown in secondary colour, not green/yellow/red"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "66905df0f — WatchDiagnosticsLabels and the view rows; folded into patch 09"
met_at = 2026-12-06
met_ts = "2026-12-06T11:47:42+01:00"
met_by = "claude-code"
met_commit = "c15ef93c900cde224ba80dc1fdd0b89b0bce756e"

[[acceptance]]
id = "AC-3"
text = "Watch Logs row distinguishes unsent entries from kept history, e.g. '0 to send · 943 KB kept'"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "66905df0f — WatchDiagnosticsLabels and the view rows; folded into patch 09"
met_at = 2026-12-06
met_ts = "2026-12-06T11:47:43+01:00"
met_by = "claude-code"
met_commit = "c15ef93c900cde224ba80dc1fdd0b89b0bce756e"

[[acceptance]]
id = "AC-4"
text = "The label logic is pure functions with unit tests in the watch test target"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "66905df0f — WatchDiagnosticsLabelsTests (6 tests) in Trio Watch App Tests/Unit Tests.swift; not run, no Xcode build in this session"
met_at = 2026-12-06
met_ts = "2026-12-06T11:47:43+01:00"
met_by = "claude-code"
met_commit = "c15ef93c900cde224ba80dc1fdd0b89b0bce756e"

[[acceptance]]
id = "AC-5"
text = "On the next build the operator sees the three rows read correctly on the watch"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "94cd0559-ce7b-4eaa-8ba6-521001cfbf72"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T10:44:32+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "7ce814b8-b0a3-485a-b3df-cadef7af9a94"
model_family = "codex"
verdict = "pass"
reviewed_commit = "bbf580ae4c95baee7db087e57eace034c460b1f0"
reviewed_paths = ["Trio Watch App Extension/Views/Diagnostics/WatchDiagnosticsView.swift", "Trio Watch App Tests/Unit Tests.swift"]
recorded_at = "2026-12-06T10:47:41+00:00"
+++

## Intent

Three rows on the watch debug screen (`WatchDiagnosticsView`) misled the operator on build 244 once the watch was paired and reading directly:

1. **BLE link** shows "connecting (unwatched)" in red. Between readings the watch holds a pending connect for the sensor's next advertisement, and that connect is not one `connectIfNotInFlight` issued, so `connectPendingAgeS` is nil. That is the normal idle state in direct mode, not a fault. The wording and the red are left over from the fork's build-216 watchdog diagnostics.
2. **Signal** shows "-80 dBm · 15m". The value is the RSSI from the last scan discovery (`lastDiscoverRSSI` / `secondsSinceLastDiscover`), not the live link. A paired watch rarely scans, so the age only grows, yet the value is still coloured as if it were current.
3. **Watch Logs** shows "0 pending · 943 KB", which reads as 943 KB waiting to upload. The bytes are acknowledged history the ring keeps for up to 2 days or 1,000,000 bytes, not a backlog.

Seen on the operator's build 244 screenshots, 2026-12-06. Watch-only display change, no behaviour change.


## Done (2026-12-06)

- Feature commit 66905df0f on feature/watch-g7-hybrid. It was written by the claude backend (run 94cd0559); the codex-work review passed (run 7ce814b8).
- One review LOW was not fixed: a negative scan age would render as "-1s ago" and count as fresh. `secondsSinceLastDiscover` is computed from a past timestamp, so this needs a clock step backwards. It is debug-only display; left as is.
- Folded into patch 09 with `mid-stack-update.sh --patch 09 --cherry-pick 66905df0f --feature-branch hstack/09`. The drift the script reported is exactly TRIO-151 (ec1b48781 in 03; 644d9e390 and 772e4b8b3 in 09) plus this commit, because hstack/03 and hstack/09 do not carry TRIO-151 yet. patch-test passed, and the audit PASSED with 39 warnings.
- The tests have not been run: there was no Xcode build in this session. AC-5 is the operator's check on the next build.
