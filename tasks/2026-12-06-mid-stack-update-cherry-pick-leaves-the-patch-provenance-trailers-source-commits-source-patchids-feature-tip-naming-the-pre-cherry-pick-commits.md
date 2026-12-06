+++
uid = "01a24baa-540c-7584-bc44-74d76a999b1a"
key = "TRIO-156"
title = "mid-stack-update --cherry-pick leaves the patch provenance trailers (Source-Commits, Source-PatchIds, Feature-Tip) naming the pre-cherry-pick commits"
status = "backlog"
kind = "code"
source = "human"
created = 2026-12-06
updated = 2026-12-06
touched = 2026-12-06
tags = ["tooling", "patches"]
+++

## Intent

`scripts/mid-stack-update.sh --patch NN --cherry-pick <sha>` regenerates a patch with the cherry-picked commits in it, but it leaves the patch's provenance trailers naming the commits from before the cherry-pick. After the regeneration, `Trio-Patch-Source-Commits`, `Trio-Patch-Source-PatchIds` and `Trio-Patch-Feature-Tip` no longer say where the patch's content came from.

Found 2026-12-06 while investigating TR-884 in task-relay (review staleness for patch-stack repos). TRIO-151's commits (`ec1b48781`, `644d9e390`, `772e4b8b3` on `feature/trio-151-bobble-stale-arrow`) were cherry-picked into patches 03 and 09, which landed on `dev` in `4e3acdc8d`. Patch 03's and patch 09's post-images match `772e4b8b3` for every TRIO-151 file. But neither the sha nor the patch-id of `772e4b8b3` appears in either patch's `Trio-Patch-Source-Commits` or `Trio-Patch-Source-PatchIds`, and `Trio-Patch-Feature-Tip` still names an older tip (patch 03: `0d209e37c`; patch 09: `8b85f14bc`).

Why it matters: the script itself reads these trailers back. `_recorded_patch_ids` and `_recorded_source_branch` feed `--cherry-pick` auto-detection, the cherry-pick-viability gate and the drift checks. Stale trailers can make the next auto-detect suggest commits that are already in the patch, and they leave no record of which commit a patch's code came from.

task-relay's fix for TR-884 does not read these trailers (it compares blobs from the patch `index` lines), so this task is not blocking it.

Expected: after a `--cherry-pick` regeneration, the trailers list every source commit and patch-id whose change the patch now carries, and `Trio-Patch-Feature-Tip` names the newest cherry-picked commit (or the branch tip that contains it).
