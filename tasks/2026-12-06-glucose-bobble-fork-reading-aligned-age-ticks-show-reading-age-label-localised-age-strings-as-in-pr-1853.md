+++
uid = "01a24b60-6da0-74fa-b551-ad78633bfec6"
key = "TRIO-155"
title = "Glucose Bobble (fork): reading-aligned age ticks, Show Reading Age label, localised age strings as in PR #1853"
status = "review"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
parent = "01a24ad6-9045-7044-8144-bfe2ff65f580"

[[acceptance]]
id = "AC-1"
text = "The fork's Bobble timeline has an entry at each whole minute of the reading's age from 1 to 60 minutes (reading-aligned, Bobble only, only when the age is shown); the fork's 4 h span, 15-minute tail and .after policy are unchanged; unit tests cover the dates"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "c02cd7752 on feature/trio-155-bobble-age, folded into patch 09; tests not run (no Xcode build in this session)"
met_at = 2026-12-06
met_ts = "2026-12-06T13:52:02+01:00"
met_by = "claude-code"
met_commit = "9f92634ee56e0641a0b20cb41a927a9d50267657"

[[acceptance]]
id = "AC-2"
text = "The fork's age setting reads 'Show Reading Age'"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "c02cd7752 on feature/trio-155-bobble-age, folded into patch 09; tests not run (no Xcode build in this session)"
met_at = 2026-12-06
met_ts = "2026-12-06T13:52:02+01:00"
met_by = "claude-code"
met_commit = "9f92634ee56e0641a0b20cb41a927a9d50267657"

[[acceptance]]
id = "AC-3"
text = "Age strings and the placeholder accessibility label use String(localized:comment:)"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "commit"
evidence = "c02cd7752 on feature/trio-155-bobble-age, folded into patch 09; tests not run (no Xcode build in this session)"
met_at = 2026-12-06
met_ts = "2026-12-06T13:52:03+01:00"
met_by = "claude-code"
met_commit = "9f92634ee56e0641a0b20cb41a927a9d50267657"

[[acceptance]]
id = "AC-4"
text = "Patch 09 regenerated with only this change added; patch-test.sh passes and patch-audit PASSES"
owner = "agent"
phase = "pre-review"
state = "met"
added_at = 2026-12-06
evidence_kind = "run"
evidence = "patch 09 regenerated with mid-stack-update --cherry-pick c02cd7752 --feature-branch hstack/09; the patch diff vs HEAD is only c02cd7752's lines plus header churn; patch-test.sh applied all patches, patch-audit PASSED (39 warnings)"
met_at = 2026-12-06
met_ts = "2026-12-06T13:52:03+01:00"
met_by = "claude-code"
met_commit = "9f92634ee56e0641a0b20cb41a927a9d50267657"

[[acceptance]]
id = "AC-5"
text = "On build 245 the Bobble's age ticks every minute through the first hour without lagging"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06

[[sessions]]
host = "claude-code"
ref = "68d9e559-7012-410f-be3f-0817c4b4716c"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T12:44:23+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[sessions]]
host = "claude-code"
ref = "a51c2e81-621a-4f80-b414-ffc46de4c7ae"
model_family = "claude"
started = 2026-12-06
role = "author"
started_at = "2026-12-06T12:49:47+00:00"
orchestrator = "13f011d0-916a-4dce-a18b-c7c55ac86bd7"

[[reviews]]
run_id = "af346836-c8c4-4561-9c51-1c0343bbc4c9"
model_family = "codex"
verdict = "fail"
reviewed_commit = "feb38b34e756d7da17772707c6d1813a0d4da177"
reviewed_paths = ["Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T12:52:00+00:00"

[[reviews]]
run_id = "e848bd60-ecfc-4996-8c4f-d84605545019"
model_family = "codex"
verdict = "pass"
reviewed_commit = "feb38b34e756d7da17772707c6d1813a0d4da177"
reviewed_paths = ["Trio Watch App Extension/ComplicationState.swift", "Trio Watch App Extension/ComplicationViews.swift", "Trio Watch Complication/GlucoseBobbleComplication.swift", "Trio Watch Complication/TrioWatchComplication.swift", "Trio/Sources/Modules/WatchConfig/View/GlucoseBobbleComplicationSettingsView.swift", "TrioTests/WatchComplicationTests.swift"]
recorded_at = "2026-12-06T12:52:01+00:00"
+++

## Intent

Bring the fork's Glucose Bobble into line with upstream PR nightscout/Trio#1853, which builds, passed a fresh codex-work review, and now carries commit 2991ac0dd. A side-by-side comparison found the two visually identical, constant for constant. It also found three places where the PR is right and the fork should change:

1. **Age ticking.** The fork's timeline (TRIO-150's `ComplicationKind.timelineGridDates`) steps every minute only for 0-29 minutes, counted from the floored current minute. Between 30 and 59 minutes it steps every 5 minutes. The age text shows exact minutes up to 59, so it lags by up to 4 minutes between 30 and 59 minutes, and by up to 59 s before that, because its minutes start from the clock minute, not the reading. The PR instead adds a timeline date at each whole minute of the reading's age, minutes 1 to 60, for the Bobble only and only when the age is shown (`ComplicationState.bobbleAgeTransitionDates(after:within:)`). The fork keeps its own 4 h span, 15-minute tail and `.after` reload policy; those are its reload budget.
2. **Setting label.** The fork's "Show Minutes Since Reading" becomes the PR's "Show Reading Age", since the age also shows hours and days.
3. **Localisation.** The age strings (NOW, Nm, Nh, Nd) and the placeholder accessibility label ("No glucose data") are localised in the PR with `String(localized:comment:)`, and not in the fork.

The settings screen, the settings transport and the reading source stay as the fork's, because they rely on fork-only code. When #1853 merges, the fork's Bobble rebases onto upstream's.

Source: the bobble session's comparison, pr1853-build-review-fork-diff.md, 2026-12-06.


## Done (2026-12-06)

- **Feature commit:** c02cd7752 on feature/trio-155-bobble-age, worktree `Trio-dev/.worktrees/trio-155`. It is cut at patch 09's patched tree, so it already has TRIO-151, 153 and 154.
- **Authors:** the claude backend wrote it. The first run is 68d9e559. The second run (634c6a0d) wrote nothing because a file it hadn't been given changed under it. The third run is a51c2e81.
- **Review round 1** (codex-work af346836): FAIL.
  - **HIGH, fixed:** the Bobble uses its own `GlucoseBobbleComplicationProvider`, which the brief missed.
  - **MEDIUM, fixed:** the brief dropped the shared per-minute grid, which the stale-age and loop-age text of other complications rely on.
  - **MEDIUM, declined:** Localizable.xcstrings lacks the new keys. The old "Show Minutes Since Reading" entry is state `new` with the English value in every language, so no translation is lost, and Xcode extracts the new keys on build.
- **Re-review** (e848bd60): PASS, no findings.
- **Folded into patch 09:** with `mid-stack-update.sh --patch 09 --cherry-pick c02cd7752 --feature-branch hstack/09`. The patch gained only this commit's lines. The drift against hstack/09 is TRIO-151, 153, 154 and 155. patch-test passed, and the audit PASSED with 39 warnings.
- **Not run:** the tests (no Xcode build in this session). AC-5 is the operator's check on build 245.
