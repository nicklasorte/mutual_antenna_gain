**DRAFT//PRE-DECISIONAL**

# Red team review: NEXRAD VCP code

- **Date:** 2026-12-03
- **Target:** `nicklasorte/mutual_antenna_gain@da8c977`: `nexrad_vcp_rev1.m`, `vcp_mode_cases_rev1.m`, `nexrad_mode_scans_rev1.m`, their tests, and their callers
- **Reviewer:** two independent agents in parallel. One ran the code, tests, edge cases, and mutants in MATLAB R2025b. The other checked the tables against second sources: the cited Level II files, about 3,700 more Level II headers, NOAA Radar Operations Center (ROC) documents, and the VCP detail sample set Nick supplied. The drafting session then checked the main findings against the cited sources and code. All three are the same model family; a human should review before any result built on these tables goes to leadership.
- **Verdict:** ship with fixes. The cut tables are right. The insert rules and the claim that the sweep covers every mode the radar runs are not.
- **Prior review:** the methodology register `docs/redteam_register_rev1.csv` (findings A4 and R3 cover this code). The same-day plan review (`reviews/red-team/2026-12-03-nexrad-vcp-plan.md`, branch `red-team/2026-12-03-nexrad-vcp-plan`) used RT-01 to RT-12, so this review starts at RT-13.

## Summary

All eight base cut tables match the Level II files they cite, decoded independently, and every test passes. But the rule that places SAILS and MRLE rescans doesn't follow the published ROC rule. It misplaces rescans in 4 of 4 sample-set sequences and almost all decoded sequences, so every time-ordered result (time series, scan clock, alignment, MACD) uses wrong revisit times. The "every option combination the radar runs" claim also fails. The sweep leaves out the operator's Add MPDA option and the staggered-pulse-pair (SPP) cuts now running at 15 sites, both of which spend more time at low elevation than the modes the sweep has. It also mishandles sites with a low cut, which understates their MAG by 1.5 dB at the 99.9th percentile on a horizontal path.

## Prior findings

| ID | Finding | Status | Evidence |
| --- | --- | --- | --- |
| A4 | The modes are the complete set | Open | RT-15 (Add MPDA), RT-16 (SPP cuts), and RT-14 (low-cut sites) show modes the radar runs that the sweep lacks or misbuilds |
| R3 | The worst-mode envelope covers every AVSET termination | Fixed for terminations | All 216 modes build; AVSET tops run from 6.4° to the cut below the top for VCPs 12, 112, 212, and 215 (check C4). RT-21 finds one Doppler rate the sweep leaves out on the same reasoning |

## Findings

Robust means both reviewers found it independently.

### RT-13: SAILS and MRLE rescans don't follow the published ROC rule (major) — CONFIRMED, robust

- **Location:** `nexrad_vcp_rev1.m`, lines 106-109 (help) and 227-249 (`insert_groups`, target at line 236).
- **Evidence:**
  - **The ROC rule:** the SAILS Description Document, Section 3.e:
    - Time each cut as 360/rate + 0.5, truncated to whole seconds.
    - Assume this volume ends where the previous one did, and add the rescan's own duration.
    - Target half that total, and insert after the elevation whose running time is closest.
    - The VCP Info Sheet says rescans run "at equally spaced intervals."
  - **The code's rule:** it targets k/(n+1) of the base volume time, without the rescans' own time and without the previous volume's termination.
  - **The two compared:**

    | Case | Observed | Code | ROC rule |
    | --- | --- | --- | --- |
    | VCP 35, SAILS×1 (417 decoded volumes; sample set) | After 1.3° (401 of 417) | After 0.9° | After 1.3° |
    | VCP 34, SAILS×1 (18 decoded; sample set) | After 1.3° | After 0.9° | After 1.3° |
    | VCP 212, SAILS×3 (sample set) | After 1.3°, 3.1°, 8.0° | After 0.9°, 1.8°, 6.4° (sheet rates) | After 1.3°, 3.1°, 8.0° |
    | VCP 212, SAILS×2 (KDMX20240521_075535) | After 1.3°, 5.1° | After 0.9°, 4.0° | Matches when scored against the previous volume's AVSET stop |
    | VCP 212, MRLE×2 and ×3 (KIWX, KDTX, KGRR, KDMX) | After 4.0°, 2.4°, or 5.1° | After 1.8° or 2.4° | Not tested for MRLE |

  - **Scores:** over 435 decoded VCP 34 and 35 SAILS volumes, the ROC rule matched 435 and the code's rule matched 16. On decoded VCP 212 sequences scored against the previous volume's AVSET stop, the ROC rule matched 6 of 6 and the code's rule 2 of 6.
  - **The help text's claim** that the code reproduces the KLOT, KOAX, and KHGX sequences holds only if AVSET is ignored, and those volumes ran AVSET. Positions also change from volume to volume at one site as the previous termination changes: KOAX went 1.3°, 1.3°, 1.8°, 1.3°.
  - **Checked by the drafting session:** the ROC text in Section 3.e, and a hand calculation of VCP 35 (409 s base plus 97 s rescan gives a 253 s target, nearest boundary after 1.3°).
- **Failure scenario:** in the pinned worst mode (VCP 212 SAILS×3, AVSET 6.4°), the code puts a rescan right after the base 0.5° group. Time shares, and so every MAG percentile and envelope, don't change. Every time-ordered result does: `scan_clock_rev1.m` (line 44), the time series in `test_regression_rev6`, run statistics, lock and drift numbers, and MACD alignment.
- **Suggested fix:** implement the ROC rule, with the previous volume's termination as an input (default: same as this volume). Extend it to SAILS×2 and ×3 per the MESO-SAILS description, and test MRLE against decoded files. Cite the SAILS Description Document. Remove the "reproduces decoded sequences" claim.
- **Failing test:** draft `test_rt_vcp_decoded_inserts.m` (`testSails2KDMX`, `testSails3KDMX`, `testMrle2KIWXandKDTX`, `testMrle3KDMX`), each failing on `verifyEqual` of `tilt_deg`. Not committed.

### RT-14: At a site with a low cut, SAILS and MRLE rescan the wrong elevation, and MAG is understated (major) — CONFIRMED, robust

- **Location:** `nexrad_vcp_rev1.m`, lines 189-207. `els(1)` is fixed before the low cut is added.
- **Evidence:**
  - **Decoded files:** in all 113 headers that have both a site low cut and SAILS (low cuts −0.18° to 0.40°), SAILS rescans the low cut and the 0.5° group stays in the volume. KPAH (0.3° low cut), VCP 212 SAILS×3, decodes as 4 groups at 0.3° and 1 at 0.5°. MRLE×4 at KPAH rescans 0.3°, 0.5°, 0.9°, and 1.3°. ROC's Technical Information says SAILS rescans "whatever the lowest elevation is for the particular site."
  - **The code:** "add" leaves the rescans at 0.5°, and "replace" removes the 0.5° group.
  - **Effect,** for VCP 212 SAILS×3, AVSET 6.4°, with a 0.3° low cut:

    | Scan built as | Time at 0.3° | Time at 0.5° |
    | --- | --- | --- |
    | Code, "add" | 11.5% | 45.8% |
    | Code, "replace" | 51.8% | 0% |
    | Decoded behaviour | 45.8% | 11.5% |

    With `gain_dist_table_rev1` and `mag_pair_cdf_rev1` and the ROC pattern, the (0°, 0°) path at the 99.9th percentile gives 45.15 dBi for "add" against 46.65 dBi for a scan built like the decoded file: 1.5 dB low.
  - **Checked by the drafting session:** the code order (line 190 sets `els` before the low-cut block at line 199).
- **Failure scenario:** a per-site gain table for a low-cut site understates MAG. The help text's "+3.1 dB for add" figure (prior A4) rests on this model.
- **Suggested fix:** add a low-cut mode that keeps the 0.5° group, rescans the low cut with SAILS, and counts MRLE groups from the low cut. Make it the default.
- **Failing test:** draft `testLowCutSailsKPAH` and `testLowCutMrleKPAH`, failing for both existing modes. Not committed.

### RT-15: The sweep leaves out Add MPDA, which spends more time at 0.5° than any mode in it (major) — omission CONFIRMED; MAG effect PLAUSIBLE

- **Location:** `vcp_mode_cases_rev1.m`, lines 6-8 and 45-53; `nexrad_vcp_rev1.m`, VCP 212 and 215 limits.
- **Evidence:**
  - **The option:** the VCP Info Sheet (Feb 2026) lists D+, Add MPDA: "Enables MPDA in VCPs 212 and 215 for the lowest one or two elevations," usable with AVSET, SAILS, and MRLE (checked by the drafting session).
  - **In operation:** 11 decoded headers show it at eight sites. The lowest elevation has three cuts (CS 21.149, CD 20.028, CD 14.458°/s), and each SAILS rescan repeats all three.
  - **Time share:** VCP 212 with Add MPDA, SAILS×3, and AVSET 6.4° spends 0.595 of the volume at 0.5°. The highest mode in the sweep spends 0.518.
  - **Derived bound:** the most this raises a percentile set by 0.5° is 10 log₁₀(0.595/0.518) = 0.60 dB.
- **Failure scenario:** the worst-mode envelope that the methodology report treats as covering every operational mode is low by up to about 0.6 dB at percentiles set by the 0.5° cut.
- **Suggested fix:** add an `mpda` option (0, 1, or 2 elevations) for VCPs 212 and 215 and include it in the sweep; compute the MAG change.

### RT-16: SPP cuts run in VCPs 35, 212, and 215 at 15 sites, and are slower than the code's batch cuts (major) — CONFIRMED

- **Location:** `nexrad_vcp_rev1.m`, VCP 35, 212, and 215 tables.
- **Evidence:**
  - **Rollout:** the SPP waveform appears in decoded 2026 headers at KATX, KBHX, KBIS, KBUF, KCRI, KCXX, KFFC, KFSX, KICT, KILX, KLGX, KMHX, KMPX, KRIW, and TJUA, and at the FOP1 and NOP3 test radars. None appear through 2025. The drafting session confirmed the site list from the survey file.
  - **Rates:** every SPP cut is slower than the matching batch cut. For example, VCP 212 at 1.8° runs at 24.159 against 26.389°/s, and VCP 215 at 1.8° at 15.831 against 16.776°/s.
  - **The sample set's 1.8° to 6.4° cuts are this waveform** (labeled STP).
- **Failure scenario:** the slowest-Doppler-rate bound covers only the split cuts. SPP sites get longer dwell at 1.8° to 6.4°, the band prior finding R3 already found sensitive.
- **Suggested fix:** add SPP versions of VCPs 35, 212, and 215 from decoded files (for example, KFSX20260125_150707 or KCXX20260506_220039) as a waveform option in the sweep.

### RT-17: The sweep includes VCP 12 modes the radar doesn't run (minor; conservative) — CONFIRMED

- **Location:** `nexrad_vcp_rev1.m`, VCP 12 limits (`cd_rate` true); `vcp_mode_cases_rev1.m`, line 65.
- **Evidence:**
  - **The source:** ROC's Technical Information says SZ-2, the waveform that sets the split-cut Doppler rate, is used "in all VCPs but 31, 34*, and 12" (checked by the drafting session).
  - **The data:** all 60 decoded VCP 12 Doppler cuts run at 24.994°/s.
  - **The sweep** still adds "VCP 12 ... CD 12.524" modes, which tie for the highest 0.5° share.
- **Suggested fix:** set `cd_rate` false for VCP 12.

### RT-18: Test gaps: one table, the 6.4° boundary, and the mode set are barely pinned (minor) — CONFIRMED

- **Location:** `test_nexrad_asr11_rev1.m`, lines 52-102; `test_mag_lookup_rev1.m`, lines 84-87.
- **Evidence:** of 14 mutants, the tests caught 12, missed 2, and 1 more was equivalent:
  - **Missed:** a VCP 215 rate change (20.654 to 20.564°/s).
  - **Missed:** AVSET tops that include the top cut, which add 33 duplicate modes under new labels.
  - **Caught by only one regression reference:** moving the AVSET limit from 6.4° to 6.0°.
- **Suggested fix:** pin every table to its decoded values, test that 6.39° errors, and assert 216 modes with unique time shares.
- **Failing test:** draft `test_rt_vcp_tables.m`, which passes at `da8c977` and fails on six mutants. Not committed.

### RT-19: Non-finite option values pass silently (minor) — CONFIRMED

- **Location:** `nexrad_vcp_rev1.m`, `arguments` block and lines 163, 175, and 180.
- **Evidence:**
  - `avset_top_deg=NaN` returns a scan with no cuts, even on VCP 35, which has no AVSET.
  - `cd_rate_deg_s=NaN` gives a NaN volume time, and `gain_dist_table_rev1` then returns NaN weights without error.
  - `low_el_deg=NaN` gives cuts at NaN elevation.
  - `avset_top_deg=7.0` is accepted and labeled 7.0, but builds the AVSET 6.4° scan.
- **Suggested fix:** add `mustBeFinite` and `mustBeNonNaN`, and reject or snap AVSET values that aren't cut elevations.
- **Failing test:** draft `test_rt_vcp_nonfinite.m`; all four tests fail. Not committed.

### RT-20: The help text cites ROC's Technical Information for VCPs it doesn't list (minor) — CONFIRMED

- **Location:** `nexrad_vcp_rev1.m`, lines 14-16.
- **Evidence:** the current Technical Information (November 10, 2026) lists VCPs 12, 34, 35, 112, 212, and 215, not 31 or 32. VCP 31 still runs (63 headers, some in 2026).
- **Suggested fix:** say that VCPs 31 and 32 come from Level II data only.

### RT-21: The sweep leaves out a faster VCP 215 Doppler rate that raises upper-elevation time shares (minor) — CONFIRMED

- **Location:** `vcp_mode_cases_rev1.m`, lines 63-67; `nexrad_vcp_rev1.m`, lines 69-70.
- **Evidence:**
  - **The missing rate:** VCP 215 runs with a Doppler rate of 17.106°/s at KIWX and KOHX. A faster split-cut rate shortens the low cuts, so the cuts at 12°, 14°, and 16.7° get a larger share: 4.72% against 4.64% at 12°, which is +0.07 dB above every mode in the sweep.
  - **The help text's list of decoded Doppler rates** also leaves out 18.446°/s (KGRR, KPAH) and 20.028°/s (KDMX).
- **Suggested fix:** add the fastest decoded rate per VCP to the sweep, on the same reasoning as prior finding R3, and update the list.

### RT-22: Modeled rates are commanded, not achieved, and the commanded 1.3° and 3.1° cuts are now 1.27° and 3.08° (minor) — CONFIRMED

- **Location:** `nexrad_vcp_rev1.m`, help text on elevations and volume time.
- **Evidence:**
  - **Achieved rates:** radial timestamps show the antenna turning 0 to 8% faster than the commanded rate. About 1 s per cut goes to transitions. The two nearly cancel in volume time (KTBW: 382 s modeled against 390 s measured). But the 0.5° share is overstated by 2 to 7% relative, which is conservative.
  - **Elevations:** 1,453 of 1,696 headers from 2026 command 1.2744° and 3.0762°, against 1.3184° and 3.1201° before 2025. That is one quantization step below nominal, not rounding.
- **Suggested fix:** state both in the help text. No change is needed for the worst case.

## Checks run

| Check | Result |
| --- | --- |
| MD5 of the three target files, cloud against the Mac copy | Identical |
| 10 test files on a copy of the repository (MATLAB R2025b, batch jobs) | All pass; 3 parallel-pool tests incomplete (no pool) |
| Decode of all 15 cited Level II files (MetPy 1.7.1) | All 8 base tables match: rates within 0.0005°/s, elevations within one quantization step |
| Header survey: 3,694 files, 165 sites, 24 date-hours, February 2024 to December 2026, plus 345 files from 2024 severe-weather days | VCP list complete (VCP 216 only at the NOP3 test radar); evidence for RT-13 to RT-17, RT-21, RT-22 |
| Option matrix (34 cases) and all 216 modes, with and without a low cut | All emitted modes build; disallowed cases error, except RT-19 |
| Mode count, label uniqueness, duplicate scans | 216 and 74; unique labels; no duplicate time shares |
| Internal consistency across all 216 modes | Volume time, indices, kinds, AVSET tops, and SAILS copies correct |
| Mutation check (14 mutants plus 1 equivalent, 8 test files) | 12 caught, 2 missed (RT-18) |
| ROC rule against the sample set and decoded sequences | RT-13 |
| Drafting session's check of RT-13, RT-14, RT-15, RT-16, RT-17 against the ROC text, code lines, and survey file | Confirmed |

## Not run

- **MAG for the missing modes** (Add MPDA, SPP, decoded-style low cut beyond the one path in RT-14). It would put a dB figure on RT-15 and RT-16; RT-15 gives only a time-share bound.
- **Size of RT-13 on time-series results.** It needs the time-series and lock-and-drift code rerun with the ROC rule.
- **MRLE placement against the previous volume's termination.** It needs pairs of consecutive full files.
- **Decoded SAILS files for VCP 215.** None turned up, so its insert position is unchecked.
- **The three parallel-pool tests.** Batch workers have no pool.
- **Reviewer calibration with planted errors.** Not run; the mutation check partly stands in for it.
- **The VCP 112 Theory and ConOps at the URL the code cites** returns HTTP 404. The same document is at the ROC engineering-branch path, and its Table 3 matches the code's 322 s.

## Refuted

Four candidate findings were dropped:
- The six-date VCP survey as an overclaim: 24 date-hours found the same VCP set.
- A ConOps Table 3 volume-time mismatch: the table is inconsistent with itself.
- The VCP 112 SAILS position: the help text already documents it.
- A mutant that removed the AVSET tolerance: it is equivalent (the values compared are identical doubles), not a missed mutant.

## Next steps that need approval

- Push this branch.
- Commit the four draft failing tests to the repository's test folder, in a separate commit on this branch.
- Fix the findings: RT-13 and RT-14 first, then RT-15 and RT-16 with a MAG rerun.
- Update the VCP update plan, revision 2, Step 4: the published ROC rule is the rule to implement, with the previous volume's termination as an input, not a rule to fit.

**DRAFT//PRE-DECISIONAL**
