# Glucose Bobble Apple Watch complication: history, measurements and decisions

Last updated: 2026-12-07.

Draft written 2026-12-07 by a read-only research pass. It is for the operator and future contributors who want to know what was tried, measured and decided, and why. Nothing here changes code.

Conventions in this draft:
- **[inferred]** marks a statement worked out rather than read in a source.
- **[today]** marks a fact given by the parent session from the 2026-12-07 live-watch session, not re-derived from a file.
- Commit hashes are copied from `git log` or from task files. Where a hash differs between sources, the text says so.
- Times are as the sources give them (local CET in task files, UTC `Z` on GitHub).
- "TRIO-nnn" are task keys in `Trio-dev/tasks/`. "PR 1853" is nightscout/Trio#1853.

---

## 1. Summary and current state

**What it is.** The Glucose Bobble is Trio's circular glucose indicator (a gradient ring, the glucose number, a blue trend triangle, and a small age and delta line). It started as a phone Contacts image (`GlucoseBobbleContactView`, upstream PR #1473). The operator wanted the same look as a native circular watch complication, big enough to read on the wrist.

**Where the work is now (2026-12-07).**
- **Upstream PR 1853** (`cachrisman:feat/watch-glucose-bobble-complication` into `nightscout:dev`) adds the complication as the sixth configurable complication kind from upstream #1809. It is open. Its seven commits run from `7b595f0d1` to `6944f297c` (all 2026-12-06). The reviewer, dnzxy (Deniz), has commented three times and wants the established bobble shape used in the complication (section 7).
- **The fork** (patch 09 of the patch stack) carries the PR's drawing, plus two experimental comparison complications, "Trio Glucose Bobble Classic" and "Trio Glucose Bobble Small Arrow". Those two live only on the branch `exp/glucose-bobble-classic` for comparison and are not on the PR branch.
- **Four designs were compared live on the operator's Apple Watch, side by side on one face [today]:** the contact-image bobble, Classic, Small Arrow, and the operator's improved bobble (arrow in a gap in a full-size ring). The operator intends to ship one bobble. The choice is not made.
- **Trend arrows for double and triple trends:** the operator chose the "radial" style on 2026-12-07 [today]. Overlap picked on 2026-12-07 [today]: ⅔ for the improved bobble and the Classic, ½ for the Small Arrow (section 4).
- **Rebase of PR 1853 onto upstream/dev** is on hold until Deniz confirms the direction. It conflicts after upstream PR 1842 in `CurrentGlucoseView.swift` and `project.pbxproj` [today].
- **A stale "Trio Glucose" complication** (the plain upstream kind, not the Bobble) showed one reading behind on 2026-12-07 while the Bobble kinds showed the new reading. The diagnosis is in section 6. Cause established in part; why WidgetKit had not rebuilt that kind's timeline is not established.

**Three design pressures that keep recurring** (each is expanded below):
1. Legibility on a small slot (about 45 pt measured on the operator's face from the live screenshot; 52 pt in the PR description) pulls toward a full-size ring with the arrow inside it.
2. Fidelity to Trio's established bobble (arrow outside the ring, the HUD's proportions) pulls the other way. Deniz's feedback sits here.
3. A complication cannot control when WidgetKit redraws it, so freshness features (age text, reloads) are always best-effort.

---

## 2. Timeline

### 2026-09: the idea, and the first complication

| Date | Task / commit | What happened |
|---|---|---|
| 2026-09-16 | TRIO-054 (created) | Operator asks for an upstream PR to the watch contact-image complication: drop the white ring, give it a coloured background like the Dexcom G7 complication, and make the Glucose Bobble as large as the slot allows. Also asks for a comparison of the contact-image update pipeline with the fork's WidgetKit complications (see section 5). |
| 2026-09-23 | TRIO-054 (two notes) | A first diagnosis blamed the loop-status ring (`ContactPicture` inset block). A correction the same day, from operator screenshots, found the white ring is **not drawn by Trio at all**. The preview's white circle is the settings UI's own border (`ContactImageDetailView.swift:32-35`), and on the watch face it is watchOS system chrome around a contact photo. "Drop the white ring" is therefore not achievable on the contact-image path. The only way to a ring-free look is a native WidgetKit complication. |
| 2026-09-23 | TRIO-063 (created) | New `accessoryCircular` complication: no outer ring, maximised bobble, glucose centred, delta and recency underneath. Operator decisions: add it as a **new** complication alongside the existing one, and author it so it can become a clean upstream PR. Finding: upstream's complication carried no glucose data at that time, so a working glucose complication upstream would have needed the fork's whole data pipeline. This is why the work stayed fork-only until upstream #1809 gave complications real data. |
| 2026-09-24 | TRIO-065, build 228 | First circular Glucose Bobble complication on TestFlight (patches 03, 04, 09). Operator screenshots show it on the Infograph face ("52", "6 m -1") and Modular face. |
| 2026-09-24 | TRIO-066, build 229 | "Complication v2": bigger bobble, tinted background, renamed "Trio Glucose Bobble", Phase C phone settings (Settings > Apple Watch), telemetry. Known issue found on device: "Dynamic" colour showed white in range because the watch sent its reading-bubble colour. |
| 2026-09-24 | TRIO-069, build 230 | In-range colour fix: the complication takes the chart colour. Verified from an operator screenshot (127 in range, green-teal with a matching tinted disc). |
| 2026-09-26 | TRIO-021 AC-5 | The upstream work for patches 03 (shared bobble view with inside-ring arrow placement) and 04 (circular complication, phone settings, watch-state fields) is recorded as an acceptance criterion. Moved to its own task on 2026-10-19 as **TRIO-091** ("Glucose Bobble upstream PRs (patches 03 and 04)", still `backlog`). The `project.pbxproj` target-membership edits were marked operator-owned. |

### 2026-09-27 to 2026-11-14: legibility redesign (TRIO-070)

| Date | Task / commit | What happened |
|---|---|---|
| 2026-09-27 | TRIO-070 (created) | From an on-wrist screenshot (Apple Watch Ultra, 422x514 px, 2x): the primary number is only about 12% smaller than Dexcom's, but the second line is about half the size of the same text on Trio's corner complication, and the arrow is a 6 x 3.5 pt nub that reads as a thickening of the ring. Detailed measurements are in section 3.4. |
| 2026-09-27 | TRIO-070 notes | Found and recorded: `Triangle.swift` puts the tip 15 pt from the frame top whatever the frame size, so the arrow must be scaled (`scaleEffect` on a fixed 30x30 frame), not drawn in a bigger frame. Dexcom's arrow is about 0.81 of its digit cap height against Trio's 0.30. Digits are bold rounded (stroke/cap 0.24 against Dexcom's 0.115). The phone preview was hardcoded green (a bug). A mockup (`docs/in-progress/watch-glucose-bobble-complication/arrow-placement-mockup.html`) showed variants A (current), B (bigger arrow inside a continuous ring), C (bigger arrow with a gap cut in the ring), D (no ring). |
| 2026-10-09 | TRIO-070 note | Open design question recorded: DoubleUp/TripleUp draw exactly like SingleUp. Only VoiceOver tells them apart. |
| 2026-11-13 | TRIO-070 decisions | Operator settled the design in chat after mockups v1 to v3 (section 3.3 lists every decision). TRIO-116 split out so build 239 could ship without phone settings. |
| 2026-11-13 | TRIO-114, build 239 | Shipped the redesign ("Glucose Bobble redesign (TRIO-070)" is in its title). |
| 2026-11-14 | TRIO-123, commit `0d209e37c`, patch 03 at `11a3db134` | On-wrist build 239 screenshot showed the text block about 10 canvas units too high (about 18 px above the number against about 24.5 px below the second line on a 100 px ring). Operator chose "9": number baseline -4 to 5, second line 50 to 59 on the 256-unit canvas. Accepted trade-off: a 45-degree falling arrow now just touches a normal second line and overlaps a long one such as "59m -0.6". Codex review passed. Shipped in build 240 (TRIO-117). |
| 2026-11-14 | TRIO-117/120, build 240 | Complication freshness work (section 6.1). |
| 2026-11-13 | TRIO-116 (backlog) | Phone settings for font size, secondary font size, weight and ring width. Deferred; the operator chose fixed sizes for now. |

### 2026-12-05 to 2026-12-07: reconcile with upstream, and PR 1853

| Date | Task / commit | What happened |
|---|---|---|
| 2026-12-05 | TRIO-136 / TRIO-142 | The fork reconciles its watch G7 and complications with upstream #1809. The Bobble becomes the **sixth `ComplicationKind`**, and patch 04 is folded into patch 09. Fork-only reload gates (content key, trailing reload, servicing check, open and close refresh) were kept for the Bobble only; the five upstream kinds are left to upstream's reloader. The fork's own settings model and screen, ring style, background style, show-minutes option and the fixed 12-minute stale threshold were dropped in favour of upstream's slot settings (Color Mode, Small Line, Mark Stale After, default 15). |
| 2026-12-06 08:22Z | PR 1853 opened | "Add Trio Glucose Bobble watch complication". First commit `7b595f0d1` (authored 2026-12-06 09:09 +0100). A planning note from the same session refers to the same commit as `d5d7dcf35` (12 files, +602/-8, codex review PASS, run b5f3eabd); the hash differs, so it was presumably rewritten before push **[inferred]**. The PR was a draft until about 13:44Z, when Codex's review was triggered by "Draft marked ready" **[inferred from the Codex comment]**. |
| 2026-12-06 11:07Z | `fe759bec3` | Draws the placeholder in grey (it drew pink digits because `#ffffff` went through `lighterSameHueColor`, which kept hue 0 at saturation 0.45). Same bug fixed in the fork as TRIO-154 (`8cc770814`). |
| 2026-12-06 12:32Z | `2991ac0dd` | "Keep the reading age on time": a timeline date at each whole minute of the reading's age, 1 to 60 minutes, found by a fresh codex-work review (MEDIUM: the old timeline stepped every minute only for 30 minutes and counted from `now`, so the age lagged up to 4 minutes between 30 and 59 minutes). |
| 2026-12-06 13:48Z | Codex bot review | P2 on `ComplicationViews.swift`: the VoiceOver label omitted the trend. |
| 2026-12-06 15:03Z | dnzxy comment 1 | See section 7. |
| 2026-12-06 15:08Z | `14924d1ae` | VoiceOver trend added. |
| 2026-12-06 18:13Z | `340998466` | "Make the Glucose Bobble look like Trio's glucose bobble". First response to dnzxy: rounded bold type, one blue arrow, black inside, no Background and Ring options. |
| 2026-12-06 20:52Z | `03cf563b8` | "Draw the Glucose Bobble with Trio's glucose bobble view": `GlucoseBobbleContactView` gains an `.insideRing` placement. Triangle moves to `GlucoseTrendTriangle.swift`. |
| 2026-12-06 22:21Z | `6944f297c` | VoiceOver speaks the same sentence as the HUD bobble. |
| 2026-12-06 (day) | Fork tasks | TRIO-151 (no arrow, closed ring when stale or unknown trend; commit `4e3acdc8d`), TRIO-154 (grey placeholder), TRIO-155 (reading-aligned age ticks, "Show Reading Age", localised strings; `c02cd7752`), TRIO-157 (placeholder hides its delta), TRIO-158 (fork Bobble matches PR 1853 at `03cf563b8`; Background and Ring options removed; commit `133d05465`). |
| 2026-12-06 | Builds | 244 on TestFlight 2026-12-06 10:15 (`23f0f7ca9`). **245** (from `fe94925b2`): TRIO-151, 153, 154, 155. **246** (from `556ee3eac`): TRIO-157, 158, plus an upstream/dev merge (`f2d1896db`). |
| 2026-12-06 23:40Z | Upstream PR 1842 merged | Double and triple trend arrows for the phone bobble (section 4.1). |
| 2026-12-06 23:29Z | dnzxy comment 3 | See section 7. |
| 2026-12-07 | TRIO-159 | Fork gets the Classic and Small Arrow complications, ported from `exp/glucose-bobble-classic` (`c95ac9268`, `ebae14590`, `7f3c46030`) as feature commit `d869b0c37`, plus the HUD VoiceOver sentence. **Build 247** (from `1cec50290`; first attempt failed at codesign, retry succeeded in 37m 18s). Build 247 predates `89911b3dd`, so its Classic arrow can run past the slot's edge. |
| 2026-12-07 09:19 +0100 | `89911b3dd` (exp), `a701eea1f` (fork feature commit) | Keeps the Classic and Small Arrow arrows inside the slot (section 3.5). Codex review passed. Folded into patch 09 (`922de16b8`). Not in build 247. |
| 2026-12-07 | Live comparison | Four bobbles compared on the wrist (section 3). Radial trend arrows chosen (section 4). |
| 2026-12-07 | `2fbce5e59` (PR 1853 branch, not yet pushed), `d0320b900` (`exp/glucose-bobble-classic`) | Age text: the watch Glucose Bobble now shows "<1m" instead of "NOW" for a reading under a minute old, matching Trio's app (`Formatters.swift`, `formattedTimeSpan`) and the phone bobble. VoiceOver already said "less than a minute ago". Not yet in fork patch 09. |

Branch heads at the time of writing: `feat/watch-glucose-bobble-complication` tip `6944f297c`; `exp/glucose-bobble-classic` tip `89911b3dd`. Later on 2026-12-07 the age-text commits `2fbce5e59` (PR 1853 branch, not yet pushed) and `d0320b900` (`exp/glucose-bobble-classic`) were added on top.

---

## 3. Designs compared

### 3.1 The four designs [today]

1. **Contact-image bobble.** The phone renders the image; Contacts syncs it to the watch; watchOS draws a white 2 pt ring around it. The arrow sits outside the ring.
2. **Classic.** The phone app's bobble proportions (35 pt arrow on a 130 pt ring), scaled to fill the slot, with the arrow outside the ring.
3. **Small Arrow.** The Classic's shape with the contact image's shorter arrow (30 on a 184 ring).
4. **The operator's improved bobble** (what PR 1853 draws): the arrow sits in a gap in a full-size ring.

Classic and Small Arrow exist only on `exp/glucose-bobble-classic` (and, in the fork, as extra complication kinds in patch 09 for this comparison). The operator intends to ship one.

### 3.2 Measurements (live watch screenshot)

Screenshot 422 x 514 px at 2x. The circular slot is about 90.5 px, about 45 pt on this face (measured ≈45 pt on the operator's face from the live screenshot). Ring outer diameter relative to the slot:

| Bobble | Measured | Render harness design value |
|---|---|---|
| Contact | 76% | 75% |
| Classic | 76% | 77% |
| Small Arrow | 85% | 85% |
| Improved | 100% | 100% |

Text sizes from the design geometry. The first figure is for a 51 pt slot (design assumption 51 pt); the figure in brackets is scaled to this face's about 45 pt slot (measured ≈45 pt).

| Bobble | Glucose text | Age + delta line |
|---|---|---|
| Contact | 13.1 pt (11.6) | 5.2 pt (4.6) |
| Classic | 14.3 pt (12.7) | 7.2 pt (6.4) |
| Small Arrow | 15.5 pt (13.8) | 7.8 pt (6.9) |
| Improved | 20.7 pt (18.4) | 10.8 pt (9.6) |

Observations:
- The improved bobble's age and delta line is about 2.1 times the contact bobble's.
- On the wrist, the operator could only read the age and delta on the improved bobble.
- The PR description quotes 13.4 / 5.3 pt (contact) and 21.1 / 11.0 pt (improved) for a 52 pt slot (PR description's basis). The table above differs slightly because it uses the 51 pt design assumption.
- **Slot size depends on the watch face (resolved 2026-12-07).** The two screenshots are from the same watch, both 422 x 514 px. On the Infograph face (2026-09-27, TRIO-070) the circular slots measured 102 px = 51 pt; that is where the PR's "52 pt" came from. On Modular Ultra (2026-12-07) they measured about 90.5 px = 45 pt. Apple's HIG gives 50 x 50 pt for a circular complication on 45 mm and 49 mm watches, says nothing about sizes per face, and has no Ultra 3 or Ultra 4 column.
- The white Contacts ring is 2 pt and sits over the contact image's empty margin, so it costs almost nothing. The contact bobble's ring is 75% of the slot because of its arrow plus margin, not because of the white ring.

Earlier, from the 2026-09-27 on-wrist capture (before the redesign): ring 102 px = 51 pt; number cap height 23 px; second-line cap height 9 px (4.5 pt, a 6.3 pt font); arrow 12 x 7 px. Dexcom's circular complication: digits 26 px cap, arrow 22 x 21 px.

### 3.3 Decisions behind the improved bobble (TRIO-070, 2026-11-13 and 2026-11-14)

Operator decisions, in the order they were settled:
- **Arrow placement: variant C.** A bigger arrow seated on the ring, with a 30-degree gap cut in the ring (two thirds of the first mockup's 45 degrees; 16 was too small), centred on the arrow, with rounded ring ends.
- **Arrow colour:** white with a thin outline in the dark background colour, so it stays distinct over the number or the delta line at 45-degree up and down. (TRIO-070 said white; the PR now draws the bobble's own blue, see 3.6.)
- **Double and triple trends: nested wedges**, the inner one covering half of the outer one's height, with an outline.
- **Font:** medium weight, non-rounded SF ("the medium plus non-rounded SF, like Dexcom, actually looks the best", as the task records it). Bold did not help.
- **Digit colour:** lighter same hue, HSB(hue, 0.45, 1.0). WCAG contrast at least 4.5:1 at every glucose value (minimum 5.72 at 199) on the 0.30 tint. Bold glucose-colour digits had a minimum of 3.23 at 199.
- **Background tint:** stays at 0.30. Tint 0.60 fails contrast everywhere (2.0 to 2.7:1).
- **Right-side text padding:** tried in mockup v2 and scrapped. Text stays centred.
- **Text layout F** on the 256-unit canvas: number size 104, second line size 54, set baselines, each text shrinking to fit with `minimumScaleFactor` 0.5. After the second-line gap was found too big, "Proposal 2" was chosen (number baseline y 2 / width 200; second line baseline y 66 / width 140), which was later superseded by layout F. TRIO-123 (2026-11-14) then moved the block down 9 units (number baseline 5, second line 59).
- **Stale reading:** keep the tint and ring in the glucose colour; only the digits turn grey. The old 0.55-opacity fade goes. The recency-colour idea (TRIO-020) was dropped because it clashes with the lighter-hue digits.
- **Sizes fixed in code.** Phone settings for sizes deferred (TRIO-116).

Findings that shaped this:
- There is no "outside" the ring on a circular complication: the ring's outer edge is at radius 126 of 128 canvas units, so an outside arrow would be clipped by the complication's circular mask. "On the ring" can only mean a gap in the ring with the arrow seated in it.
- The 45-degree clearance rule from commit `b471e2292` narrowed the text box by 19% to avoid a sliver of about 5.6 x 4 px of overlap on two of nine trend directions. The operator accepted overlap.
- Matching Dexcom by ink area rather than by bounding height gives a `triangleSize` of about 56 to 70 native units, not 100 to 110 (an earlier error, corrected in the task).
- The dynamic colour scheme runs red at or below the low limit, through green near target, to purple at the high limit (`DynamicGlucoseColor.swift`), so 128 is teal and 199 is indigo. That is faithful, not a bug, but differs from Dexcom's convention.

### 3.4 What changed on the way to PR 1853

The PR's first version (7b595f0d1) copied the fork's inside-ring look, redrawn in `ComplicationViews.swift` so it needed no project-file change (planning note D4). A side-by-side comparison on 2026-12-06 found the PR and the fork visually identical "constant for constant". After Deniz's comments the PR drew the view `GlucoseBobbleContactView` itself with a new `.insideRing` placement (`03cf563b8`), dropped the Background and Ring options, and drew black inside the ring in full colour with no tint disc. The fork was then brought to match the PR exactly at `03cf563b8` (TRIO-158) so that a real-watch screenshot of the PR's drawing could be taken from a fork build.

Consequences: the fork's TRIO-070 choices that the PR no longer draws are out of the PR (glucose-tint disc, loop-status ring, white arrow, medium non-rounded type). Whether the fork keeps any of them is a decision not recorded in the sources reviewed **[inferred: TRIO-158 says the fork matches the PR exactly]**.

### 3.5 Classic and Small Arrow

- **Classic** (`c95ac9268`, 2026-12-07 07:33 +0100): a full ring with the arrow outside it, in the HUD's proportions (35 on 130).
- **Small Arrow** (`ebae14590`, `7f3c46030`): the Classic with the contact image's shorter arrow (30 on 184).
- **Arrow clipping bug** (`89911b3dd`, 2026-12-07 09:19): `GlucoseTrendTriangle` puts its tip 15 pt from the top of its frame regardless of the frame size, so drawing it in an enlarged frame lengthens the arrow. The Classic's tip ran past the slot's edge. The fix draws the triangle at its native 35 or 30 pt frame and scales it. The Small Arrow's scale also now uses the contact image's true tip position (111.5), so its ring grew from 84% to 85% of the slot.
- In the fork, the Classic and Small Arrow use the upstream `TrioGlucoseProvider` and reloader, not the Bobble's own provider and gates. A Bobble settings change reaches them through `WatchState.bobbleSettingsUpstreamKinds` (a review MEDIUM). A deferred LOW: the phone's complication preview screen draws the new kinds with default Bobble settings, so it shows the reading age even when Show Reading Age is off.

### 3.6 Trade-off summary

| | Contact | Classic | Small Arrow | Improved |
|---|---|---|---|---|
| Ring uses the slot | 76% | 76% | 85% | 100% |
| Text legible at a glance | No (age/delta about 4.6 pt on this face) | Poor | Poor | Yes (about 9.6 pt) |
| Matches the HUD / established bobble shape | Yes (it is the contact image) | Yes (HUD proportions) | Partly | No: arrow inside the ring, which is the departure Deniz flagged |
| Where the arrow sits | Outside | Outside | Outside | Inside a ring gap |
| Cost of the ring | White 2 pt Contacts ring, negligible | n/a (native) | n/a | n/a |

This table summarises the measurements above **[inferred]**; the "Yes/No" cells are judgments, not measurements.

---

## 4. Trend-arrow options for double and triple trends

DoubleUp, TripleUp, DoubleDown and TripleDown only ever point straight up or down. Single arrows can also point at 45 degrees or flat.

History of the question:
- 2026-10-09 (TRIO-070): double and triple drew like single; Dexcom draws two arrows.
- 2026-11-13 decision: two nested wedges, inner covering half the outer's height, with outlines.
- 2026-12-05 to 12-06: upstream PR **1842** (author EJM0, "Show a double arrow on the glucose for a fast rise or fall") cuts small arrows out of the phone bobble's single arrow. Double: one arrow cut out of the middle. Triple: two cut out, a narrow one under the tip and a wider one at the base. Cut-outs are transparent. Opened 2026-12-05 13:38Z, merged 2026-12-06 23:40Z.
- PR 1853 draws "two and three arrows" for double and triple. In the reply to dnzxy (comment 2, 2026-12-06 21:00Z) the operator offered to switch to a single arrow for every trend if Deniz prefers.

Four styles were explored [today]:

| Style | How it looks | Findings |
|---|---|---|
| **Cut-out** (PR 1842) | Smaller arrows cut out of the arrow | At watch size the double's hole is faint (about 2.4 pt on the improved bobble, 1.25 pt on the Small Arrow), and a triple cannot be told from a double. |
| **Side by side** | Parallel arrows overlapping by a third | A triple needs about 3.5% shrink on the Classic and Small Arrow, and the outer arrows float off the ring. The improved bobble's gap has to widen to about 50 degrees for a double and 70 for a triple. |
| **Stacked** | The current watch bobble's behaviour (nested wedges, one behind the other) | Baseline. |
| **Radial** | Each arrow points straight out from the centre, with tip and base midpoint on a radial line. Neighbours overlap at the base | **Chosen by the operator, 2026-12-07.** Needs no shrink. The improved bobble's gap becomes about 58 degrees for a double and 85 for a triple at one-third overlap. The operator wants more overlap; see "Overlap comparison (2026-12-07)" below. |

Keep the PR 1842 cut-out in mind as a candidate once the arrow design is settled [today].

### Overlap comparison (2026-12-07)

The operator chose the radial arrangement for double and triple trends: each arrow is the single arrow rotated about the centre, with its tip and base midpoint on a radius, and only straight up or down (no 45-degree variants). The operator then asked to see more overlap.

Spacing between neighbours is δ = (1 − overlap) × baseWidth / baseRadius. It was rendered at overlaps ⅓ (the current value), ½, ⅔ and ¾ on all three bobbles, for double up and triple up. The Bobble's gap in the ring is 30° + (n − 1)·δ:

| Trend | ⅓ (current) | ½ | ⅔ | ¾ |
|---|---|---|---|---|
| Double | 58° | 51° | 44° | 40° |
| Triple | 85° | 72° | 58° | 51° |

**Pick (operator, 2026-12-07):** ⅔ for the improved bobble and the Classic; ½ for the Small Arrow, because at ⅔ its small arrows bunch together and no longer read clearly as two or three. The operator expects the radial idea is unlikely to be adopted upstream, since PR 1842's cut-out was decided days earlier, and wants to show it once as an alternative, not push it.

A final page compares single, radial double and triple (at those overlaps) and the PR 1842 cut-out double and triple, on all three shapes, rising and falling (`renderFinalTrend`, `00-final-trend-zoom.png` and `00-final-trend-actual.png`). Copies are in the side-session notes, `pr1853-bobble-compare-v4/`.

Before the pick: the upstream PR 1842 cut-out arrow (one arrow with one or two holes) stays an option to compare once the double/triple design is settled; at watch size its hole is faint and a triple reads like a double. The images came from the untracked render harness `TrioTests/BobbleCompareRender.swift` (not committed; the images are not kept in the repo).

---

## 5. Contact image limitations

- **No timeline.** The image redraws only when the phone's glucose storage, its IOB, or an `OrefDetermination` changes (`ContactImageManager.swift`). So its age text is captured at render time ("<1m" right after a reading) and freezes until the next event, about every 5 minutes. That is a limit of how it works, not a bug [today]. The watch Glucose Bobble complication now also shows "<1m" for a reading under a minute old (it showed "NOW" before; see the 2026-12-07 timeline entry).
- **No stale state.** It shows the last reading until the phone next regenerates the image. A stale reading keeps its colour (a point dnzxy raised in #1473, as the planning note records). The complication instead greys the digits, draws "--" and closes the ring.
- **Unknown trend draws a steady arrow.** `rotationDegrees` falls to `default: return 0` for NONE, NOT COMPUTABLE and RATE OUT OF RANGE, so the contact image draws a flat arrow, which reads as "steady" when there is no trend. This is the defect TRIO-151 fixed in the complication, and the fork changed the shared view so the contact image also draws no arrow for an unknown trend (patch 03, `ec1b48781`). Whether that reached upstream's contact image was not verified.
- **White ring is system chrome.** Nothing in Trio draws it, and Trio cannot remove it (TRIO-054 correction, 2026-09-23). Its cost is small because it overlays the image's empty margin.
- **Single arrow for every trend.** Until PR 1842, the contact image drew one triangle for Single, Double and Triple.
- **Size ceiling.** With the arrow outside the ring the ring can use only about 75% of a 52 pt slot (the PR description's basis). The source comment in `GlucoseBobbleContactView` records that a 30 pt triangle is near the ceiling at which `ImageRenderer` clips the tip for `.outsideRing`.
- **Pipeline questions TRIO-054 raised** (trigger, transport and latency, staleness, failure modes, telemetry): the notes reviewed do not contain a written answer beyond what is above. TRIO-054 remains `ready`.

---

## 6. Complication freshness and the stale-complication diagnosis

### 6.1 Freshness work around builds 239 and 240 (November)

TRIO-117 (build 240) and its children came from a 2026-11-14 latency audit (`docs/in-progress/complication-freshness/`). Headline from `face-staleness-2026-11-14.md` (builds 238 and 239, kept log windows):
- Median reading age at a provider run: 1.6 min (p90 6.1, p99 10.2). Time-weighted, the face showed a reading older than 5 min for 37% of minutes and older than 10 min for 4.6%. The app was in the background 94% of the time.
- Causes of the over-10-minute minutes: 61% the reload was requested but WidgetKit ran the provider late; 23% no newer reading had reached the watch; 16% a debounce race (a forced reload at wake fires about 1 s before the save).
- Reload servicing: 75% of 867 requests ran within 60 s; the rest waited a median 257 s, until about 300 s after the previous provider run.

Actions: trailing reload after a debounced save (TRIO-118), reload only when face content changes (TRIO-120, with a per-kind servicing and content-key design from a codex review), log collection, sleep mode, opening the watch app refreshes complications at once (TRIO-126). In the December reconcile (TRIO-142) these gates were kept for the Bobble only, and upstream's reloader handles the five upstream kinds.

### 6.2 Diagnosis: stale plain "Trio Glucose" complication (2026-12-07, read-only)

Source: `side-session-notes/local_bbd08b0c-62ea-42ad-89ac-cdd23dc0119b/stale-glucose-complication-diagnosis.md`. Reproduced here in substance.

**Which code was on the watch.** Build 247 from the `dev` patch stack, not `exp/glucose-bobble-classic` (the Force Reload button exists only in the patch stack, and watch telemetry says `b:247`). File:line references are from `.trio-worktrees/ci-build-20261207-081330`, the failed first attempt at build 247. The shipped retry's tree was deleted. The only patch change between them that the diagnosis found is bobble arrow geometry (`patches/09`, `1cec50290..922de16b8`), so the data flow is taken to be the same.

**What happened** (Nightscout readings and watch telemetry, CET):

| Time | Event |
|---|---|
| 09:48:22 | Reading 164 (previous 157, so +7) |
| 09:52:18 | Force Reload tapped; newest reading is still 164 |
| 09:52:40 | The app saw the set of installed complications change (probably the face being edited) |
| 09:53:22 | Reading 166 (+2); watch app in the foreground; snapshot saved 09:53:28 |
| 09:53:32 | Fork Glucose Bobble provider runs with the new reading |
| about 09:54-09:55 | The operator's photo (inferred from "166, 1m"): plain Trio Glucose still shows 164 +7 |

The plain complication was exactly one reading behind, about 1 to 2 minutes after the new one arrived.

**1. Why can they differ?** They do not all read one store.

| Complication | Data source | Reloaded by |
|---|---|---|
| Contact-image bobble | Rendered on the phone, synced through Contacts | Not a watch widget |
| Trio Glucose Bobble | `TrioComplicationDataStore` first, then `ComplicationStore` (`GlucoseBobbleComplication.swift:92-112`) | `TrioComplicationDataStore`, with content gate and retry |
| Trio Glucose, Bobble Classic, Small Arrow (also Gauge, IOB, Chart, Loop) | `ComplicationStore`, UserDefaults key `ComplicationState.latest` (`TrioWatchComplication.swift:63-68`) | `ComplicationReloader` (`WatchState.swift:136-142`, `:1264-1274`) |

Both watch stores are written by the same function (`WatchState.swift:1204-1213`).

The split does not explain this incident. Plain Trio Glucose, Classic and Small Arrow share the store, the provider, the entry dates and the `.atEnd` reload policy (`TrioWatchComplication.swift:45-60`, `:153`). Classic and Small Arrow showed 166, so the store held it.

What does explain it: WidgetKit keeps a separate timeline per widget kind, and every entry carries the reading captured when that timeline was built (`TrioWatchComplication.swift:59`). The plain kind's timeline had not been rebuilt since the 09:48 reading. If it is never rebuilt, it can hold the old value for up to 2 hours. The circular glucose shows no age, so nothing gives it away until Mark Stale After passes.

**2. Why did Force Reload not fix it?** It does ask for the plain kind. The button (`WatchDiagnosticsView.swift:439-444`) calls:
- `dataStore.forceReload`, which reloads only `TrioGlucoseBobbleComplication` (`TrioComplicationDataStore.swift:1812`);
- `WatchState.shared.reloadInstalledComplications()`, which reloads every installed upstream kind, including `TrioGlucoseComplication`.

Three limits:
- It is only a request. WidgetKit decides when to run it. The 09:52:18 tap was not picked up even by the Bobble until about 28 s later, after an automatic re-request.
- It fetches nothing. At 09:52:18 the newest reading was 164, so the tap could not produce 166. This is the only tap in uploaded telemetry between 09:15 and 10:13. If the operator tapped again after the photo, it is not there.
- The debug screen reads only the Bobble's store (`WatchDiagnosticsView.swift:513-515`), so it cannot show what the other kinds hold or rendered.

**Cause.**
- **Established:** the plain kind's timeline was behind while its store was current, and the code requested its reload the same way as Classic and Small Arrow (as far as the code shows; the actual per-kind `reloadTimelines` calls are not logged).
- **Not established:** why WidgetKit had not rebuilt it. `TrioGlucoseProvider` and `ComplicationReloader` log nothing. Candidates, most likely first, all unverified:
  1. WidgetKit deferred or skipped the reload for that one kind. The fork Bobble has a "did the widget actually run?" check with a re-request; the upstream kinds have none (`TrioComplicationDataStore.swift:262` lists only the Bobble).
  2. Face editing around 09:52. If the plain complication was added or moved then, `getCurrentConfigurations` may not have listed it for the 09:53 reload (a failed or incomplete list is silently skipped, `WatchState.swift:138`), or watchOS showed a cached rendering. When the operator added each complication would help settle this.
  3. The widget process read an old UserDefaults value because the reload fired right after the write. Unlikely, since Classic and Small Arrow read the new value from the same extension.
  4. Reload budget used up. Unlikely here: the app was in the foreground when 166 arrived (Apple documents those reloads as not counted; from memory in the source, not re-checked), and the Bobble kind ran 320 times on 12-06. Budgets are per widget, so not ruled out.

If the plain complication stayed stale across several readings, that favours 1 or 4. A single missed reading should clear at the next one.

**Fixable?** Partly. No API can force WidgetKit to redraw at a given moment or keep separate kinds in step, and the contact image is a separate system. What the app can do (fork patch 09):

| Step | Change | Size |
|---|---|---|
| A. Find the cause | Pass the kind into `TrioGlucoseProvider`, log each timeline run with kind and reading age, log which kinds the reloader reloaded | Small, about 20-30 lines |
| B. Recover from misses | Extend the Bobble's generation check and re-request to the upstream kinds | Medium, about 50-100 lines plus tests; adds reload requests |
| C. Stronger button | Force Reload also calls `WidgetCenter.shared.reloadAllTimelines()`, which does not depend on the installed list | One line |

Recommendation in the source: A and C first, B only if the logs show dropped reloads.

**For the upstream PR.** The exp branch has one store and one provider for all kinds and no debug screen (exp `TrioWatchComplication.swift:47-72`, `WatchState.swift:1085-1135`, `ComplicationState.swift:283-289`). The two-store split is fork-only. Per-kind timelines can still diverge there, so one complication lagging in a side-by-side photo is not evidence about a bobble design.

Filed as TRIO-160 (backlog, priority 4): plan A (log provider runs and reloads), C (Force Reload also calls `reloadAllTimelines()`), B (generation check and retry for upstream kinds, only if A shows dropped reloads). Fork-only; not for PR 1853.

### 6.3 Implication for the design comparison

When four complications sit on one face, a lagging one may be a WidgetKit scheduling artefact, not a property of its design. The contact image additionally freezes its age text (section 5). Compare designs on geometry and legibility, and read freshness separately.

---

## 7. Upstream review and the conversation with Deniz (dnzxy)

PR 1853 description (summary): a sixth complication kind from #1809. Follows Color Mode, Small Line and Mark Stale After, plus one new setting, "Show Reading Age" (on by default). Stale reading shows "--" in grey with no arrow, no delta and a closed ring, but keeps the age. Unknown trend: no arrow, closed ring. Double and triple trends: two and three arrows. A timeline entry at each minute of the reading's first hour. VoiceOver reads glucose, trend, delta and age. `GlucoseBobbleContactView` gets `.insideRing`. `Triangle` moves to `GlucoseTrendTriangle.swift` (the watch app already has its own `Triangle`) and both files join the two watch targets: four lines in the synchronized-folder exception sets of `project.pbxproj` (done in Xcode via Target Membership). Tests added to `WatchComplicationTests`. Build and 58 unit tests passed before the first push (planning note); codex-work reviews passed with no HIGH findings.

Conversation, in order (all 2026-12-06, UTC):

1. **15:03Z, dnzxy:** thanks for the proposal. Look at the glucose bobble contact image rendering and adapt that for the complication. "The current version breaks many layout and alignment rules and does not reflect the Trio glucose bobble." No specific rule named.
2. **21:00Z, cachrisman:** done; the complication now draws with `GlucoseBobbleContactView`. Explained `.insideRing`: with the arrow outside the ring a 52 pt slot (the PR description's basis) gives the ring about 75% of the space, a number of about 13 pt and an age/delta line of about 5 pt, unreadable on the wrist; inside the ring they become about 21 pt and 11 pt. Offered to use one arrow for every trend. Removed the tint and loop-status ring options. Asked for any specific rules still missed. Attached a side-by-side render and a states image.
3. **21:45Z, dnzxy:** the 75% version "can get bigger" judging by the screenshots, but rather than the established shape with an inward-clipped arrow, little to no space between text, and losing the established shape, Deniz would prefer giving the existing Trio complication (glucose, arrow, delta) "a small, Trio-gradient-colored ring, and call it a day".
4. **22:14Z, cachrisman:** posted a real-watch comparison (contact image in a Contacts complication next to the new complication; the light ring on the left is the Contacts frame).
5. **23:29Z, dnzxy:** that screenshot "looks different again to the ones you posted earlier". Deniz understands the white ring comes from the contact image, "however what I'm suggesting is using then established bobble shape and bringing it into your complication. You lose ~3 pt."

Observations (inferred from the thread, not stated by dnzxy):
- Deniz's messages express a preference for the established shape (arrow outside the ring), which matches the Classic design. Comment 3's "~3 pt" is Deniz's estimate of what the established shape costs against the improved bobble. The measurements in section 3 (ring 76% against 100%) suggest a larger cost in ring size than 3 pt on this face **[inferred]**; this should be raised with Deniz with the live screenshot rather than assumed.
- The operator had not said explicitly that the images changed in response to Deniz's earlier feedback, which may be why comment 5 reads them as inconsistent [today].
- The planned reply will show the four options with a live screenshot and size table, list the design rules inferred so far, and ask Deniz to confirm [today].

Codex bot (non-human): 13:48Z P2 on VoiceOver trend; fixed in `14924d1ae` and `6944f297c`, replied 22:36Z.

Earlier written expectations from Deniz that the planning notes quote (verbatim sources are in the notes, checked against GitHub on 2026-12-07 for the quotes listed in section 7): #1473 (the contact bobble itself): the arrow must match the HUD and watch-app bobble proportions; #1723 (complications): "One arrow per layout, please" and ring colours that "clash with Trio's glucose colours"; #1566: font sizes must not make values "jump", centred text is hard to read, accessibility labels. Source note: `pr1853-proposal-after-dnzxy.md`.

### Design and layout rules (from Deniz's reviews)

Quotes checked against GitHub on 2026-12-07: the three PR 1853 comments, PR 1723 'One arrow per layout', the two PR 1809 comments (both by dnzxy, who pushed commits to t1dude's PR) and PR 1566 'the no from then still stands'.

Sources read: PR 1853 (all issue comments, inline comments, reviews); PR 1842 (reviews and comments); dnzxy's comments and reviews on about 250 other PRs (taken from `gh search prs --reviewed-by dnzxy` and `--commenter dnzxy`, 200 results each, so older PRs may be missing); `CONTRIBUTING.md` on `upstream/dev`; the earlier work in this conversation (the transcript and the subagent report in it).

#### Headline finding

- Deniz has never listed the "layout and alignment rules" mentioned in PR 1853. The wording is "many layout and alignment rules" and nothing more.
- No written design guide exists. `CONTRIBUTING.md` has no UI section, there is no PR template (`.github` holds only issue templates), and there is no style guide.
- Everything below is either something Deniz said in a specific review, or an inference from repeated behaviour. Both kinds are labelled.
- The strongest evidence for "the established bobble shape" is Deniz's own comparison method: placing the phone, watch-app and contact bobbles side by side and judging them on proportions (PR 1473, then PR 1853).
- The phone, watch-app and contact bobbles are not identical (Deniz's own table in PR 1473). Which one is canonical is the first thing to ask Deniz.

Link format: PR comment URLs are `https://github.com/nightscout/Trio/pull/<PR>#issuecomment-<id>` (conversation), `#discussion_r<id>` (inline), `#pullrequestreview-<id>` (review).

#### A. Rules Deniz stated explicitly

##### A1. PR 1853 itself (the bobble complication)

**A1.1 Use the contact-image bobble rendering as the template.**
- Evidence: [PR 1853 comment, 2026-12-06 15:03Z](https://github.com/nightscout/Trio/pull/1853#issuecomment-7459518092): "Please have a look at the glucose bobble contact image rendering and adapt that"
- Confidence: stated explicitly.
- Bears on the bobble: the reference is `GlucoseBobbleContactView`. On `upstream/dev` it has a 184 ring (9 stroke) and a 30 triangle outside the ring, on a 256 canvas. The type is bold rounded, 66 and 26. The ring is a purple-to-blue angular gradient, the arrow is a fixed blue (#43BBE9), and the number takes the glucose colour. Deniz did not state any of these numbers. They are read from the code.

**A1.2 The complication must not break "layout and alignment rules" (not enumerated).**
- Evidence: same comment: "The current version breaks many layout and alignment rules"
- Confidence: stated explicitly that rules exist. The content of the rules is not stated.
- Bears on the bobble: this is the sentence to ask about. See the "Ambiguities" section.

**A1.3 Keep the established bobble shape. Do not clip the arrow inward, and do not squeeze the text together.**
- Evidence: [PR 1853 comment, 2026-12-06 21:45Z](https://github.com/nightscout/Trio/pull/1853#issuecomment-7465530273): "inwards clipped arrow, little to no space between text" (listed as the things wrong with the shape, next to "losing the actual, established shape").
- Confidence: stated explicitly.
- Bears on the bobble: this directly rejects the `.insideRing` placement (arrow seated in a gap in the ring) and the tight number-to-delta spacing in that version. The user's later Classic and Small Arrow options (arrow outside the ring) answer the first point. The second point (space between text lines) still needs a check.

**A1.4 Take the established bobble shape and bring it into the complication.**
- Evidence: [PR 1853 comment, 2026-12-06 23:29Z](https://github.com/nightscout/Trio/pull/1853#issuecomment-7467048235): "established bobble shape and bringing it into your complication" followed by "You lose ~3 pt."
- Confidence: stated explicitly.
- Bears on the bobble: Deniz accepts a small size loss (about 3 pt, unit and baseline unclear) to keep the shape. Shape fidelity outranks maximum text size. That is the opposite of the argument in the earlier draft reply (the ring should fill the slot).

**A1.5 The outside-arrow version "can get bigger".**
- Evidence: [PR 1853 comment, 21:45Z](https://github.com/nightscout/Trio/pull/1853#issuecomment-7465530273): "The 75% version as you call it can get bigger"
- Confidence: stated explicitly, as a judgment from the user's screenshots. No method given.
- Bears on the bobble: Deniz thinks the 75% figure comes from the contact image's inset and is not a hard limit of the shape.

**A1.6 The white ring in the real-watch screenshot belongs to the Contacts complication, not to the bobble shape.**
- Evidence: [PR 1853 comment, 23:29Z](https://github.com/nightscout/Trio/pull/1853#issuecomment-7467048235): "I understand that the white ring is added by the contact image"
- Confidence: stated explicitly (Deniz acknowledges the point, then says) the right-hand screenshot "looks different again to the ones you posted earlier".
- Bears on the bobble: compare shapes with the Contacts frame set aside. Deniz is also watching for screenshots that change between posts.

**A1.7 Fallback Deniz proposes: the existing Trio complication plus a small ring.**
- Evidence: [same 21:45Z comment](https://github.com/nightscout/Trio/pull/1853#issuecomment-7465530273): "small, Trio-gradient-colored ring, and call it a day"
- Confidence: stated explicitly, as a suggestion and not a rule.
- Bears on the bobble: it is Deniz's stated alternative if the full bobble shape does not fit the slot.

##### A2. Earlier bobble work (PR 1473, contact-image bobble by t1dude, merged)

**A2.1 The bobble's proportions on the watch must match the phone and watch-app bobble. The triangle is the item Deniz flagged.**
- Evidence: [review, 2026-09-11](https://github.com/nightscout/Trio/pull/1473#pullrequestreview-5183754419): the contact triangle "just looks a little odd" next to a Phone App | Watch App | Watch Contact table. Approved after enlargement: ["Triangle is better now, thanks for changing that."](https://github.com/nightscout/Trio/pull/1473#pullrequestreview-5188271760)
- Confidence: stated explicitly for that PR. Treating it as a general rule is an inference.
- Bears on the bobble: t1dude's reply said the arrow was kept "a bit smaller" than the phone HUD's aspect ratio to keep the circle large ([comment](https://github.com/nightscout/Trio/pull/1473#issuecomment-5644696071)). Deniz accepted that enlarged-but-not-full-size arrow. So a triangle smaller than the HUD's has precedent. Deniz's question about how small is "too small" is open.

**A2.2 A stale reading must not render in full glucose colour.**
- Evidence: [inline, PR 1473](https://github.com/nightscout/Trio/pull/1473#discussion_r3997809198): "keep(s) rendering a stale value in full glucose color"
- Confidence: stated explicitly.
- Bears on the bobble: the PR's stale handling (grey, no arrow, closed ring) is consistent with this.

##### A3. Watch complications (PR 1723, closed unmerged, and PR 1809, merged with Deniz's own commits)

**A3.1 One arrow per layout.**
- Evidence: [PR 1723 inline, ComplicationViews.swift](https://github.com/nightscout/Trio/pull/1723#discussion_r4534900471): "One arrow per layout, please." The case was two arrows on screen at once (one from the glucose text, one from the delta text).
- Confidence: stated explicitly, for that case.
- Bears on the bobble: the PR draws two and three arrows for double and triple trends. Whether "one arrow" meant "one arrow glyph" or "no duplicated arrows" is unclear. See PR 1842 in section B.

**A3.2 Colours must match Trio's glucose colours.**
- Evidence: [PR 1723 inline](https://github.com/nightscout/Trio/pull/1723#discussion_r4534900461): "These bands clash with Trio's glucose colours." Deniz suggested reusing the phone's `getDynamicGlucoseColor`, or dropping the gauge.
- Confidence: stated explicitly.
- Bears on the bobble: the contact bobble's gradient ring is a fixed purple-to-blue, which is the established look and not a glucose-colour ring. The old loop-status ring and tinted-disc options are already removed from the PR.

**A3.3 In complications, small texts (delta, arrow, small line, labels) use the primary colour, not a dimmed grey or half-translucent white.**
- Evidence: [PR 1809 comment](https://github.com/nightscout/Trio/pull/1809#issuecomment-7137724448): "use primary color, not a shaded gray or half translucent white"
- Confidence: stated explicitly. Deniz then made the change in PR 1809 ([follow-up](https://github.com/nightscout/Trio/pull/1809#issuecomment-7146083721): small text "is now primary instead of dimmed gray").
- Bears on the bobble: check the age/delta line. The contact bobble draws it plain white (`.foregroundStyle(.white)`) at 26 of 256. The complication should not dim it.

**A3.4 The glucose number in a complication uses the dynamic/static glucose colour always, not only when low or high.**
- Evidence: [PR 1809 comment](https://github.com/nightscout/Trio/pull/1809#issuecomment-7137724448): "use the dynamic/static glucose color always, not just when low or high"
- Confidence: stated explicitly, for the Trio Glucose complication.
- Bears on the bobble: the contact bobble's number takes the glucose colour (`glucoseColor`). Confirm the complication does the same on a coloured face, and decide what happens on tinted faces (see ambiguities).

**A3.5 Stale data in a complication stays grey, on purpose. Deniz also asked how monochrome faces handle "grey out".**
- Evidence: [PR 1809 follow-up](https://github.com/nightscout/Trio/pull/1809#issuecomment-7146083721): "Stale data stays gray on purpose." And [PR 1723 comment](https://github.com/nightscout/Trio/pull/1723#issuecomment-6589392892): how does a monochrome face "handle the "grey out" of stale values?"
- Confidence: stated explicitly (both). They pull in different directions: grey kept in PR 1809; PR 1723 moved to `--`.
- Bears on the bobble: the PR's grey-out plus no arrow plus closed ring is within what Deniz accepted, but Deniz has raised the monochrome-face question and it was never answered.

**A3.6 Age text in a complication: Deniz chose clock time over "x min", because watchOS throttles complication refreshes.**
- Evidence: [PR 1809 follow-up](https://github.com/nightscout/Trio/pull/1809#issuecomment-7146083721): "Clock time rather than "x min", because watchOS throttles complication refreshes"
- Confidence: stated explicitly, for the new Trio Loop complication. Not stated for glucose complications.
- Bears on the bobble: the bobble shows "1m" style age. A "minutes ago" label cannot tick on its own between timeline entries. Worth asking whether Deniz wants the same clock-time treatment.

**A3.7 Copy must match what the face actually shows.**
- Evidence: [PR 1723 inline](https://github.com/nightscout/Trio/pull/1723#discussion_r4515247043): "The copy should match what people will see."
- Confidence: stated explicitly.
- Bears on the bobble: the PR's settings text and description must match the shipped look (the PR description's screenshots were out of date after the redesign).

**A3.8 Provide screenshots of the settings, the preview and the complications on different faces.**
- Evidence: [PR 1723 comment](https://github.com/nightscout/Trio/pull/1723#issuecomment-6564291256): "screenshots of the new settings, the preview and the four complications on different watch faces"
- Confidence: stated explicitly.
- Bears on the bobble: the user already has real-watch photos; add one on a tinted or monochrome face.

##### A4. Watch app and Apple guidance

**A4.1 The watch app follows Apple's design guidelines: single core content per view, crown and swipe to move between views.**
- Evidence: [PR 1306 comment](https://github.com/nightscout/Trio/pull/1306#issuecomment-4962466276): "We designed the watch app following Apple's design guidelines"
- Confidence: stated explicitly (about the watch app, not complications).
- Bears on the bobble: Deniz appeals to the HIG, but never names a page. Ask which part.

**A4.2 Prefer what Apple natively supports for text formats.**
- Evidence: [PR 1818 comment](https://github.com/nightscout/Trio/pull/1818#issuecomment-7254337664): "what Apple natively supports here for now" (about duration text, not layout).
- Confidence: stated explicitly, narrow scope.
- Bears on the bobble: the "<1m" age convention in upstream is the closest relevant fact. It came from earlier work in this session.

##### A5. Spacing, padding and alignment (all from phone UI, but they show how Deniz reads "layout and alignment")

**A5.1 Padding and spacing must be balanced and visibly consistent.**
- Evidence: [PR 1455](https://github.com/nightscout/Trio/pull/1455#issuecomment-5500761758): "Spacing between elements in the popover is off." And [later](https://github.com/nightscout/Trio/pull/1455#issuecomment-5641095723): "There is no left pad, massive right pad". Deniz also named inconsistent spacing between IOB, COB and glucose.
- Confidence: stated explicitly (for that popover).
- Bears on the bobble: this is the most concrete reading of "alignment" Deniz has given. It matches the A1.3 complaint, "little to no space between text".

**A5.2 Vertical-to-horizontal padding of pill shapes should be about 1:2.**
- Evidence: [PR 1248 comment](https://github.com/nightscout/Trio/pull/1248#issuecomment-4848590307): "Ideally, the relation between vertical and horizontal padding is 1:2"
- Confidence: stated explicitly (for pills in a sheet).
- Bears on the bobble: probably not applicable to a circular complication. It shows Deniz states numeric ratios, so Deniz may have numbers in mind for the bobble.

**A5.3 Do not hard-code sizes that break with Dynamic Type or long translations.**
- Evidence: [PR 1336 inline](https://github.com/nightscout/Trio/pull/1336#discussion_r3652897906): "This hardcodes 320/380 by row count." (explained as clipping with Dynamic Type and long German labels).
- Confidence: stated explicitly (phone).
- Bears on the bobble: the earlier version used fixed offsets (`offset(y: 5)`, `offset(y: 59)`). Complications do not take Dynamic Type, but number width does vary (e.g. "-7" versus "+12").

**A5.4 Do not let a changing number "jump" because of font-size changes.**
- Evidence: [PR 1566 inline](https://github.com/nightscout/Trio/pull/1566#discussion_r4071737817): 'keep font size identical to glucose so delta value does not visually "jump"'
- Confidence: stated explicitly (Live Activity).
- Bears on the bobble: the contact bobble uses two sizes (66 and 26) in a fixed layout, which Deniz approved. The point is that the same field keeps one size.

**A5.5 Centred text in a list is hard to read. Left-align text in settings; justified text is worse.**
- Evidence: [PR 1566](https://github.com/nightscout/Trio/pull/1566#issuecomment-5822794755): "Anything that is centered text is hard to read." And [PR 1248](https://github.com/nightscout/Trio/pull/1248#issuecomment-4848590307): "Justified text is very hard to read"
- Confidence: stated explicitly, about settings screens.
- Bears on the bobble: it does not apply to the centred number in a ring, which is the established shape. Do not read it as a ban on centring.

##### A6. Consistency with existing Trio elements

**A6.1 Reuse the colours, SF Symbols and controls Trio already uses.**
- Evidence: [PR 1180](https://github.com/nightscout/Trio/pull/1180#issuecomment-4579008744): "same green we use for all TT related UI elements throughout Trio". [PR 1180 again](https://github.com/nightscout/Trio/pull/1180#issuecomment-4582917098): "the SF Symbols that we use for Overrides and Temp Targets". [PR 1327](https://github.com/nightscout/Trio/pull/1327#discussion_r3609356808): "We should use the same color codes throughout". [PR 1248](https://github.com/nightscout/Trio/pull/1248#issuecomment-4848590307): help icon "should be a `(?)` icon, to be consistent with all other views".
- Confidence: stated explicitly, repeatedly.
- Bears on the bobble: reusing `GlucoseBobbleContactView` (the user's current direction) is the strongest form of this.

**A6.2 Do not add new settings unless clearly needed.**
- Evidence: [PR 1694](https://github.com/nightscout/Trio/pull/1694#issuecomment-6500401265): 'adding settings at a "if really needed and warranted" basis'. [PR 1566 review](https://github.com/nightscout/Trio/pull/1566#pullrequestreview-5278205642): "Less config overhead, more automated UI adaptation"
- Confidence: stated explicitly.
- Bears on the bobble: the PR already dropped the tint and ring options. "Show Reading Age" is the one remaining setting. Expect a question about it.

**A6.3 Settings pattern: previews behind a NavigationLink or a (?) sheet, a one-line hint, no long footers.**
- Evidence: [PR 1723 inline](https://github.com/nightscout/Trio/pull/1723#discussion_r4534900425): "The previews push the actual settings a long way down." And [inline](https://github.com/nightscout/Trio/pull/1723#discussion_r4534900437): "each setting gets a one-line hint plus a (?)".
- Confidence: stated explicitly (phone settings).
- Bears on the bobble: applies to the PR's in-app settings preview, not to the complication.

##### A7. Accessibility, copy and localisation

**A7.1 Accessibility labels must exist and must match what is visible.**
- Evidence: [PR 1566](https://github.com/nightscout/Trio/pull/1566#issuecomment-6002048119): "please bear accessibility labels and readability in mind". [PR 1580 inline](https://github.com/nightscout/Trio/pull/1580#discussion_r4143822150): "please also add accessibility label for this icon". [PR 1743 inline](https://github.com/nightscout/Trio/pull/1743#discussion_r4504973930): "so VoiceOver drops the minutes the caption shows"
- Confidence: stated explicitly.
- Bears on the bobble: the PR's VoiceOver sentence (glucose, range, trend, delta, age) is in line. Check that the spoken age matches the drawn age.

**A7.2 Copy is for low-literacy, non-technical users: short sentences, no tech terms, under three lines.**
- Evidence: [PR 1832 inline](https://github.com/nightscout/Trio/pull/1832#discussion_r4815237406): "We are aiming for low literacy language"; [PR 1825 review](https://github.com/nightscout/Trio/pull/1825#pullrequestreview-6158098011): "short sentences, no tech terms"; [PR 1809](https://github.com/nightscout/Trio/pull/1809#issuecomment-7137724448): "< 3 lines is preferred for low literacy users".
- Confidence: stated explicitly.
- Bears on the bobble: applies to the setting's hint text and the PR description.

**A7.3 User-facing strings are localised and the string catalog is synced. Do not re-key strings in a way that drops translations.**
- Evidence: [PR 1566](https://github.com/nightscout/Trio/pull/1566#issuecomment-5822847311): "This branch is missing a synced and updated String catalog". [PR 1727 inline](https://github.com/nightscout/Trio/pull/1727#discussion_r4504971805): re-keying "drops all existing translations".
- Confidence: stated explicitly.
- Bears on the bobble: new VoiceOver strings (trend words, "in range") should come from the existing HUD keys, as the PR already does.

**A7.4 Shown numbers must agree with each other, and glucose formatting should use the shared locale-aware formatter.**
- Evidence: [PR 1715 inline](https://github.com/nightscout/Trio/pull/1715#discussion_r4433583407): "the shown numbers should agree with each other"; [another inline](https://github.com/nightscout/Trio/pull/1715#discussion_r4433583413): "The row shows `3,9` while the wheel lists `3.9`".
- Confidence: stated explicitly (phone).
- Bears on the bobble: confirm the number and delta use the same formatter as the other surfaces.

##### A8. Process and documentation

**A8.1 Follow existing patterns. Discuss larger features with the contributor core first. Keep PRs small.**
- Evidence: [CONTRIBUTING.md](https://github.com/nightscout/Trio/blob/dev/CONTRIBUTING.md): "follow the existing formatting and style used throughout the codebase"; "discuss it with the community first"; "alignment with Trio's existing patterns" (this last phrase sits in the paragraph on AI-generated PRs, so it is not a layout rule).
- Confidence: stated in the repo docs. There is no UI or layout section.
- Bears on the bobble: the new-feature route is Discord first. Deniz has said the same in PR 1723 ([comment](https://github.com/nightscout/Trio/pull/1723#issuecomment-6589392892): "Many things are best quickly discussed via chat").

#### B. Rules inferred from repeated behaviour (not stated as rules)

**B1. "Established shape" means visual parity with the phone and watch bobble, judged by side-by-side screenshots.**
- Evidence: Deniz built a Phone App | Watch App | Watch Contact table in [PR 1473](https://github.com/nightscout/Trio/pull/1473#pullrequestreview-5183754419), then in PR 1853 judged screenshots against the contact image and said one "looks different again" ([comment](https://github.com/nightscout/Trio/pull/1853#issuecomment-7467048235)).
- Confidence: inferred from repeated behaviour (two PRs).
- Bears on the bobble: send a same-scale, same-state side-by-side with the contact bobble and the phone bobble in the reply. Compare ring-to-triangle ratio and text-to-ring ratio.

**B2. Shape fidelity outranks text size.**
- Evidence: A1.3 and A1.4 together: Deniz asks to keep the shape and accepts a loss of "~3 pt". Also accepted the t1dude PR 1473 compromise (arrow kept smaller than the HUD).
- Confidence: inferred, but close to explicit.
- Bears on the bobble: the "bigger text" argument is unlikely to persuade Deniz if it changes the shape.

**B3. Multi-arrow trend marks: unclear. A cut-out inside one arrow was accepted on the phone bobble.**
- Evidence: PR 1842 (double/triple trend arrows on the phone bobble, merged 2026-12-06, author EJM0) was approved by dnzxy with [no comment and no inline notes](https://github.com/nightscout/Trio/pull/1842#pullrequestreview-6213931516). The PR drew a single arrow with one or two cut-outs. It did not add extra arrows.
- Confidence: inferred from a silent approval. This is thin evidence.
- Bears on the bobble: it supports "one arrow shape per trend", which fits A3.1. It does not say whether two or three separate arrows (the PR's current Classic/Small Arrow render) are acceptable. Ask.

**B4. Prefers reuse over a parallel implementation.**
- Evidence: PR 1598 ("why we'd be re-computing all these things when they have already been computed on the phone"), PR 1825 and 1694 (asks to centralise), A6.1.
- Confidence: inferred (these are logic reviews, not drawing reviews).
- Bears on the bobble: drawing with `GlucoseBobbleContactView` itself, and not a copy, is likelier to read as "the established shape".

**B5. Wants real-device evidence, not only simulator renders.**
- Evidence: Deniz writes "Tested in simulator and on real watch (Ultra 4)" on PR 1809, "Tested in-vivo" on PR 1598, and asks about "a real device" on PR 1306.
- Confidence: inferred.
- Bears on the bobble: the user's wrist photo already covers this.

#### C. Facts about the reference, from code and not from Deniz

These are listed so they are not mistaken for Deniz's rules.
- `GlucoseBobbleContactView` (upstream/dev): ring 184 wide, 9 stroke; triangle 30, placed outside the ring at the ring's outer radius plus half the triangle; text frame is 74% of the ring width; glucose 66 bold rounded in the glucose colour; the line below 26 bold rounded in white with 4 spacing and 8 between age and delta; minimum scale 0.4 and 0.5.
- Deniz's phrase "You lose ~3 pt" has no stated reference: it could be ring diameter, text size, or slot margin.

#### D. Ambiguities to ask Deniz about

1. **Which rules?** "The current version breaks many layout and alignment rules." Could you name the top two or three, or point to a PR or screenshot where they are applied?
2. **Which bobble is "established"?** The phone HUD, the watch-app bobble and the contact image differ (Deniz's own table in PR 1473). Is the contact image the reference for proportions, or should the complication follow the HUD bobble?
3. **"You lose ~3 pt."** Three points of what: ring diameter, text size, or margin? And how does the outside-arrow shape "get bigger" than 75% in a 52 pt slot (the PR description's basis)?
4. **Arrow placement.** If the arrow must stay outside the ring, is it fine for the ring to be scaled down so the arrow's tip touches the slot edge? Is it acceptable for the arrow to be smaller than the HUD's, as in PR 1473?
5. **Double and triple trends.** One arrow per layout (PR 1723) and a cut-out arrow (PR 1842) are different from two or three separate arrows. Which does Deniz want in the complication, or should it stay a single arrow for every trend?
6. **Stale.** Grey-out (kept "on purpose" in PR 1809), `--` (PR 1723) or no arrow and a closed ring (this PR)? And what should happen on monochrome or tinted faces, which Deniz asked about in PR 1723 but did not resolve?
7. **Age text.** "1m" relative age or clock time (as Deniz chose for the Trio Loop complication because of watchOS throttling)? And does "<1m" match Deniz's convention?
8. **Colour.** Should the number follow the glucose colour always (A3.4) while the ring stays the fixed purple-to-blue gradient? Or should anything on the ring track glucose colour (A3.2)?
9. **Deniz's fallback.** Is "existing Trio complication plus a small Trio-gradient ring" a preference Deniz would like us to take, or only an option if the bobble shape cannot fit?
10. **"The no from then still stands."** On PR 1566 Deniz told t1dude a glucose bobble in the Live Activity was already ruled out ([comment](https://github.com/nightscout/Trio/pull/1566#issuecomment-5776918302): "the no from then still stands"). The earlier discussion is not on GitHub. What did it cover, and does it affect a bobble complication?
11. **Settings.** Is "Show Reading Age" one setting too many (A6.2)?
12. **Venue.** CONTRIBUTING asks for Discord discussion first. Should the shape question move to Discord?

#### E. How thin the evidence is

- PR 1853: Deniz wrote three comments, no inline notes, no review. The only specifics are A1.3 to A1.7.
- Most of what is listed in A3 to A7 comes from other PRs (phone settings, Live Activity, other complications) and does not talk about the bobble.
- B3 (PR 1842) rests on a silent approval.
- The search was capped at 200 results per query. Older Home Layout and Live Activity threads were skimmed by keyword, not read in full. Discord and trio-docs were not read.
- Nothing here was verified on a device. The code facts in section C were read from `upstream/dev`.

---

## 8. Open questions and next steps

Open questions:
1. **Which bobble ships?** Contact image, Classic, Small Arrow, or the improved bobble. The operator intends one. Deniz's stated preference points to the established shape (Classic-like), but Deniz has not seen the live four-way comparison or the size table.
2. **Double and triple arrows:** radial style chosen, with ⅔ overlap on the improved bobble and the Classic and ½ on the Small Arrow (section 4); whether PR 1842's cut-out replaces or complements it. How wide the ring gap must grow for the improved bobble (58 / 85 degrees for double / triple at one-third overlap, down to 40 / 51 at three-quarters).
3. **Arrow colour:** the PR draws the bobble's blue; TRIO-070 chose white with an outline for contrast on the tint. The fork now follows the PR.
4. **Age text on the contact image:** the PR's complication showed "NOW" and the contact image shows "<1m", which is upstream's convention (`Formatters.swift`, `formattedTimeSpan`). Changed on 2026-12-07: the complication now shows "<1m" (`2fbce5e59` on the PR branch, not yet pushed; `d0320b900` on `exp/glucose-bobble-classic`). Not yet in fork patch 09. Whether Deniz wants clock time instead remains a question for Deniz (see the rules above).
5. **Fork-only extras:** whether the fork keeps any TRIO-070 choices the PR dropped (tint, loop ring, medium type, white arrow). TRIO-158 removed Background and Ring.
6. **Stale plain Trio Glucose:** cause not established. Next step A and C from section 6.2 (log per kind; make Force Reload call `reloadAllTimelines()`), then B if the logs show dropped reloads. Confirm whether the plain complication stayed stale across several readings.
7. **TRIO-054's pipeline comparison** (contact image vs fork complications) has no written answer in the notes reviewed for this doc. TRIO-116 (phone size settings) stays in backlog.

Next steps (as the operator gave them):
- Done 2026-12-07: radial overlap chosen, and the comparison with the PR 1842 cut-out rendered (section 4).
- Post the reply to Deniz (draft: `pr1853-reply-v4.md` in the side-session notes; not posted): the live screenshot, the size table, the rules list with a request to confirm them, and an acknowledgement that the PR and its images changed in response to the earlier feedback.
- Rebase PR 1853 onto upstream/dev (on top of PR 1842), resolving the conflicts in `CurrentGlucoseView.swift` and `project.pbxproj`, only after Deniz confirms the direction.
- Carry "<1m" into fork patch 09 (the age-text change is on the PR branch and `exp/glucose-bobble-classic`, not in patch 09).
- TRIO-160: log provider runs and reloads, make Force Reload call `reloadAllTimelines()`, then the generation check only if the logs show dropped reloads (section 6.2).
- Build the next fork build with `89911b3dd` (not in 247) and with upstream's #1842, #1822 and #1694 (skipped from 247 because an uncommitted `project.pbxproj` change blocked the upstream merge, which was then discarded).
- Pending operator on-watch checks recorded in tasks: TRIO-151 (stale reading shows closed ring), TRIO-154 (grey gallery placeholder), TRIO-155 (age ticks each minute without lagging on build 245), TRIO-157, TRIO-158 (looks like the PR), TRIO-159 (Classic and Small Arrow offered and rendering).
- TRIO-091 (patches 03 and 04 as separate upstream PRs) is superseded in practice by PR 1853 and the fold of patch 04 into 09 **[inferred]**; the task is still `backlog`.

---

## 9. References

**Upstream**
- PR 1853, "Add Trio Glucose Bobble watch complication": https://github.com/nightscout/Trio/pull/1853 (opened 2026-12-06 08:22Z, open; head `feat/watch-glucose-bobble-complication`, commits `7b595f0d1`, `fe759bec3`, `2991ac0dd`, `14924d1ae`, `340998466`, `03cf563b8`, `6944f297c`)
- PR 1842, "feat/glucose-double-arrow: Show a double arrow on the glucose for a fast rise or fall" (EJM0): https://github.com/nightscout/Trio/pull/1842 (merged 2026-12-06 23:40Z)
- PR 1473 (contact-image Glucose Bobble, merged between 0.8.4.78 and .106 per TRIO-054); PR 1809 (configurable complications); issues/PRs 1723 and 1566 as quoted in `pr1853-proposal-after-dnzxy.md`

**Branches (repo `Trio`)**: `feat/watch-glucose-bobble-complication` (tip `6944f297c`), `exp/glucose-bobble-classic` (tip `89911b3dd`; adds `c95ac9268`, `ebae14590`, `7f3c46030`, `89911b3dd` after `6944f297c`). PR worktree: `.claude/worktrees/glucose-bobble-upstream-421054`.

**Tasks** (`Trio-dev/tasks/`): TRIO-021 (project), TRIO-054, TRIO-063 (archived), TRIO-065, 066, 069 (builds 228 to 230, archived), TRIO-070, TRIO-091, TRIO-114 (build 239), TRIO-116, TRIO-117 (build 240), TRIO-120, TRIO-123, TRIO-136, TRIO-142, TRIO-151, TRIO-152 (builds 245 to 247), TRIO-154, TRIO-155, TRIO-156, TRIO-157, TRIO-158, TRIO-159, TRIO-160. Fork commits cited: `0d209e37c`, `11a3db134`, `4e3acdc8d`, `8cc770814`, `c02cd7752`, `133d05465`, `d869b0c37`, `a701eea1f`, `922de16b8`, `1cec50290`.

**Docs in repo**: `docs/in-progress/watch-glucose-bobble-complication/arrow-placement-mockup.html`; `docs/in-progress/complication-freshness/` (`face-staleness-2026-11-14.md`, `latency-audit-2026-11-14.md`, `reload-trace-2026-11-14.md`, others); `docs/superpowers/specs/2026-12-05-watch-g7-hybrid-reconciliation-design.md`.

**Side-session notes** (`~/Library/Application Support/Claude/side-session-notes/`):
- `local_bbd08b0c-62ea-42ad-89ac-cdd23dc0119b/stale-glucose-complication-diagnosis.md`
- `local_0304b2af-b51e-4357-9752-35dd4e2a6ee8/`: `glucose-bobble-report.md`, `glucose-bobble-pr-description.md`, `pr1853-build-review-fork-diff.md`, `pr1853-dnzxy-response.md`, `pr1853-proposal-after-dnzxy.md`, `pr1853-body-and-reply-v3.md`, `pr1853-pbxproj-findings.md`, `pr1853-real-watch-addition.md`, `trio-151-hstack-handover.md`

**Not read or not verified:** the Better Stack telemetry behind the stale-complication diagnosis (taken from the diagnosis note); the live-watch measurements and the arrow-style numbers in sections 3.2 and 4 (taken from the parent session's brief); the contents of the 2026-12-07 reply drafts to Deniz; whether builds 241 to 243 touched the Bobble (not looked at).
