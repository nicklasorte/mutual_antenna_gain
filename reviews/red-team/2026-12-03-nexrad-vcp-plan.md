**DRAFT//PRE-DECISIONAL**

# Red team review: NEXRAD VCP update plan, revision 1

- **Date:** 2026-12-03
- **Target:** `docs/nexrad_vcp_update_plan_rev1.md` at `nicklasorte/mutual_antenna_gain@be128ee`, against the NEXRAD WSR-88D VCP detail sample set (five pages, supplied by Nick on December 3, 2026) and `nexrad_vcp_rev1.m` and `vcp_mode_cases_rev1.m`
- **Reviewer:** independent agent, a fresh agent that saw the plan, its sources, and the code, but not the drafting. Its findings were then checked by the drafting session against the cited files. Both are the same model family, so a human reviewer should also look at the revised plan before results go to leadership.
- **Verdict:** don't ship revision 1. It is replaced by revision 2 (`docs/nexrad_vcp_update_plan_rev2.md`).
- **Prior review:** none

## Summary

The plan reads the PDF and the code correctly: every quoted sheet value and repository value checks out. Its design doesn't hold. A fixed table of SAILS positions contradicts the repository's own decoded Level II data, which shows the radar moving the rescan when the Doppler rate changes. The plan also never says that MAG percentiles depend only on how long the radar spends at each elevation, so reordering cuts can't change them but does break pinned time-series tests.

## Pass conditions

| # | Pass condition | Result |
| --- | --- | --- |
| P1 | Every sample-set number quoted matches the PDF | Pass |
| P2 | Every repository number quoted matches the code | Pass (the plan's commit label, `1257bb5`, is one commit behind; `nexrad_vcp_rev1.m` is the same in both) |
| P3 | Table 2 reproduces in MATLAB, including with the sheet's rates | Pass |
| P4 | The page 5 reinterpretation is supported, with complete evidence | Partial (RT-03) |
| P5 | Every step has a check that would catch its failure | Fail (RT-01, RT-04, RT-05, RT-09) |
| P6 | The plan covers the whole sample set and every dependency | Fail (RT-05, RT-06, RT-07, RT-10, RT-12) |
| P7 | The reasoning about what changes the MAG is correct | Fail (RT-02, RT-08) |

## Findings

### RT-01: A fixed SAILS position table contradicts the decoded Level II data (critical) — CONFIRMED

- **Location:** Plan Step 4 table and check; Table 2, row "VCP 212, SAILS×1."
- **Evidence:** `test_nexrad_asr11_rev1.m`, `testVcp212SailsMatchesKOAXandKHGX` (lines 30-38), pins the VCP 212 SAILS×1 rescan after 1.8° at Doppler rates of 17.106 and 14.458°/s (KOAX and KHGX). At KLOT (12.524°/s) it comes after 1.3°. The plan cites only the 1.3° case.
- **Failure scenario:** The Step 4 check fails, or the KOAX and KHGX test gets deleted to make it pass.
- **Suggested fix:** Fit a timing rule to every observed sequence; use fixed overrides only where no rule fits; keep the KOAX and KHGX test.

### RT-02: SAILS order can't change any MAG percentile, but it breaks the pinned time-series test (critical) — CONFIRMED (test break inferred from code)

- **Location:** Plan Steps 4 and 6.
- **Evidence:** Each MAG path weights an elevation by its share of the volume time and ignores cut order: `radar_mutual_gain_cdf_rev1.m` lines 277-279, `gain_dist_table_rev1.m` line 137, `mag_exact_cdf_rev1.m` line 220. Cut order matters only to time-series, scan-event, and alignment results. `test_regression_rev6.m` (`testTimeSeriesUnchanged`) compares the time series of VCP 212 SAILS×3 with AVSET at 6.4° against `test_data/rev6_ts_reference_rev1.csv`. The plan's Step 6 check ("every pinned reference test still passes unchanged") contradicts its own Step 4.
- **Failure scenario:** References get regenerated without review to clear failures.
- **Suggested fix:** State that order changes MAG percentiles only through which cuts AVSET removes; put the new placement behind an option; list the references that change.

### RT-03: The page 5 evidence list is circular and incomplete (major) — CONFIRMED

- **Location:** "The page 5 table," decision D2.
- **Evidence:** The fourth bullet uses the rule the plan just called wrong. Run on page 5's own rates (with the Level II VCP 215 rates above 6.4°), that rule puts the rescan after 2.4°, not 1.8°. The list leaves out evidence against VCP 215: page 5's Doppler rate is 20.00°/s (VCP 215 in Level II: 15.831°/s, +26.3%), and its STP rates differ by −0.2% to −5.0%. The conclusion survives on the surveillance rates.
- **Suggested fix:** Drop the circular bullet and add the evidence against.

### RT-04: Page 5 doesn't show that SAILS goes in before AVSET (major) — CONFIRMED by the reviewer

- **Location:** Plan Step 4, "Place the rescans in the full volume first, then apply AVSET."
- **Evidence:** A different time rule (rescan k nearest k·T/(n+1) of the total volume including rescans, applied after AVSET) reproduces all four sheet pages, including page 5, but fails the KLOT Level II case. So page 5 doesn't settle the order. Page 4 runs the full volume despite "AVSET: ON," so it doesn't either.
- **Failure scenario:** The pinned worst mode (VCP 212 SAILS×3, AVSET at 6.4°) loses its third rescan for an unestablished reason.
- **Suggested fix:** Make the order an open decision until a sheet or Level II file shows SAILS×2 or ×3 with early AVSET termination.

### RT-05: The sweep can't run the sheet tables, and doing so changes the mode count (major) — CONFIRMED

- **Location:** Plan Steps 3, 5, and 6.
- **Evidence:** `vcp_mode_cases_rev1`, `nexrad_mode_scans_rev1`, and `nexrad_asr11_mag_rev1` (line 559) don't pass a table source. With a sheet default Doppler rate of 20.00°/s, line 65 of `vcp_mode_cases_rev1.m` adds a 12.524°/s case for VCP 212: 216 → 258 modes ("all") and 74 → 88 ("lowest"). That breaks `test_scripts_rev1.m` line 56 (expects 75 cases) and line 65 (no VCP 212 case may have "CD 12.524"). The Step 5 check gives no expected count.
- **Suggested fix:** Pass the option through all three files; state the expected counts; separate the mode-set change from the rate change.

### RT-06: The sheet's SAILS update times aren't used (major) — CONFIRMED

- **Location:** "What the sample set holds," Step 2.
- **Evidence:** The pages give SAILS update times of 5:34 (VCP 34), 4:39 (VCP 35), 1:44, 1:17, and 1:30 (VCP 212), and 2:38 (page 5). Checked: each equals the scan time from volume start to the first rescan, then between rescans (334, 279, 104, 77, 90, and 158 s).
- **Suggested fix:** Store them and test against them.

### RT-07: Changing the shared insert function changes MRLE without saying so (major) — CONFIRMED

- **Location:** Plan Step 4; `nexrad_vcp_rev1.m` lines 192-194 and 227-249.
- **Evidence:** MRLE uses the same `insert_groups` rule. The sample set has no MRLE case.
- **Suggested fix:** Keep MRLE on the current rule, labeled unverified.

### RT-08: The plan doesn't say which rate changes can move the worst case (major) — PLAUSIBLE

- **Location:** Table 1, Steps 5 and 6.
- **Evidence:** Keeping 12.524°/s as the slowest Doppler rate means the +59.7% headline can't raise the VCP 212 worst case. Slower non-Doppler cuts can: the 1.8° cut gets 12% more time (about +0.5 dB at most where that elevation dominates). The sweep would also pair sheet rates with 12.524°/s, a combination no file shows.
- **Suggested fix:** Add an expected-effect note before the rerun.

### RT-09: The Step 3 and Step 6 checks don't test what the steps do (minor) — CONFIRMED

- **Evidence:** All 63 sheet scan times equal round(360/rate), so the volume-time check only re-checks transcription. "Volume times don't include elevation transitions" is a fact about the sheet only (the VCP 112 Theory and ConOps gives 322 s against 320 s modeled). Step 6 has no check on the new numbers.
- **Suggested fix:** Check the function's cut-by-cut rates against the CSV; trace every change above 0.1 dB to a time-share change.

### RT-10: Some dependent files don't read the cut tables (minor) — CONFIRMED

- **Evidence:** `simple_mag_nexrad_asr11_rev1.m` line 100 hard-codes 21.149°/s (sheet: 21.18°/s, +0.15%). `example_asr11_drift_rev1.m` hard-codes 12.524°/s.
- **Suggested fix:** List them as unchanged by design or updated.

### RT-11: Table 1 leaves out a large VCP 212 difference (minor) — CONFIRMED

- **Evidence:** The 2.4° cut is 25.49 against 27.334°/s (−6.7%), larger than four listed rows.
- **Suggested fix:** Add the row, or give every cut in an appendix.

### RT-12: Sheet notes and waveform details are missing (minor) — CONFIRMED

- **Evidence:** Missing: the pulse-count note (page 1), the batch note (11 surveillance and 63 Doppler pulses; CS PRF 3, CD PRF 1), the STP note (PRT2 = 1.5 PRT1), VCP 34's CS/W and CD/W waveforms without SZ-2 (the repository's "CD" label means SZ-2), and that no VCP page uses PRF sets A or E. None changes the MAG; they matter for radar-to-radar I/N work.
- **Suggested fix:** Store the printed waveform and the notes.

## Checks run

| Check | Result |
| --- | --- |
| `nexrad_vcp_rev1` for VCPs 34, 35, 212 (SAILS×1 to ×3), 215 (full and AVSET 6.4°), 112; base volumes; mode counts (MATLAB R2025b) | Table 2 reproduced; base volumes 524.44, 410.02, 279.30, 344.51 s; 216 and 74 modes |
| Sheet sums, base volumes, rate differences, rounding (Python) | Plan values match; every scan time equals round(360/rate) |
| Repository rule on sheet rates; alternative time rules (Python port of `insert_groups`) | As in RT-03 and RT-04 |
| Page 5 against the page image | Match |
| MAG weighting, pinned tests, sweep logic, callers (code reading) | As in RT-02, RT-05, RT-07, RT-10 |
| Drafting session's check of RT-01, RT-02, RT-03, RT-05, RT-06 against the cited lines and sheet | Confirmed |

## Not run

- The full test suite and a MAG rerun: testing Step 4 would mean changing repository code.
- The `test_regression_rev6` break is inferred from code, not observed.
- The KOAX and KHGX positions weren't re-decoded from Level II; the repository's test was taken as the record.
- No reviewer calibration with planted errors.

## Refuted

Three candidate findings dropped: the base volume figures (they match), the PRF set of pages 4 and 5 (the plan doesn't claim one), and the VCP 34 Doppler rate as a site setting (the plan doesn't treat it as one).

**DRAFT//PRE-DECISIONAL**
