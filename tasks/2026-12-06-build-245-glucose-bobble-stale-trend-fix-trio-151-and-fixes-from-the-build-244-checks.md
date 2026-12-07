+++
uid = "01a24ad6-9045-7044-8144-bfe2ff65f580"
key = "TRIO-152"
title = "Build 245: Glucose Bobble stale-trend fix (TRIO-151) and fixes from the build 244 checks"
status = "open"
kind = "project"
source = "human"
created = 2026-12-06
updated = 2026-12-07
touched = 2026-12-07
tags = ["build", "testflight", "watch"]

[[acceptance]]
id = "AC-1"
text = "Every child task is at review with its pre-review ACs met; patch-test.sh clean on dev (all patches apply, patch-audit PASS, sentinel present)"
owner = "agent"
phase = "pre-review"
state = "open"
added_at = 2026-12-06

[[acceptance]]
id = "AC-2"
text = "Build 245 uploaded to TestFlight and release recorded (ci/local-build.sh, run on the operator request)"
owner = "operator"
phase = "pre-review"
state = "open"
added_at = 2026-12-06

[[acceptance]]
id = "AC-3"
text = "Installed on the operator phone and watch; phone and watch telemetry flowing on build 245 in BetterStack"
owner = "operator"
phase = "post-deploy"
state = "open"
added_at = 2026-12-06
+++

## Intent

The next fork build after build 244 (`23f0f7ca9`, on TestFlight 2026-12-06 10:15). It bundles TRIO-151 (Glucose Bobble: no arrow and a closed ring when the reading is stale or the trend is unknown) with whatever fixes come out of the build 244 on-device checks. Children join this project as they are filed.

Nothing here builds or deploys until the operator asks. The build 244 checks finish first, and the operator decides then whether build 245 ships.


## Build 245 (2026-12-06)

Trio 1.0.2 (245) was built from dev fe94925b2 (16 patches), uploaded to TestFlight, and recorded as release trio-v1.0.2-245-localCI. The build took 14m 23s, the upload 7m 15s. It carries:

- **TRIO-151:** the Bobble draws no arrow and a closed ring when stale or the trend is unknown.
- **TRIO-153:** honest labels on the watch debug screen.
- **TRIO-154:** a grey Bobble placeholder.
- **TRIO-155:** PR #1853's reading-aligned age ticks, the "Show Reading Age" label and localised age strings.

Each task's on-watch AC is the operator's to check on this build.


## Build 246 (2026-12-06)

Trio 1.0.2 (246) was built from dev 556ee3eac, uploaded to TestFlight, and recorded as release trio-v1.0.2-246-localCI. The build and upload took 21m 39s. The build merged upstream/dev into dev as f2d1896db, which brought in the DanaKit pump-state fix (#1852) and the version bump to 1.0.2.111. It carries:

- **TRIO-157:** the Bobble's delta hides for a placeholder, and the watch debug screen's log row drops the kept size.
- **TRIO-158:** the Glucose Bobble draws exactly as upstream PR #1853 at 03cf563b8, and the Background and Ring options are removed.

Each task's on-watch AC is the operator's to check on this build.


## Build 247 (2026-12-07)

Trio 1.0.2 (247) was built from dev 1cec50290, uploaded to TestFlight, and recorded as release trio-v1.0.2-247-localCI. The first attempt failed at codesign (errSecInternalComponent on 7 of 25 signs, mid-archive); the retry succeeded in 37m 18s. The upstream/dev merge was skipped: an uncommitted project.pbxproj change from testing the PR blocked it, and the operator then had it discarded. Upstream's #1842, #1822 and #1694 come with the next build.

It carries TRIO-159: the Glucose Bobble Classic (HUD arrow) and Small Arrow complications, and the VoiceOver HUD sentence. Build 247 predates 89911b3dd, so its Classic arrow can run past the slot's edge.
