**DRAFT//PRE-DECISIONAL**

# NEXRAD VCP update plan

Plan, revision 3, December 3, 2026. Repository `nicklasorte/mutual_antenna_gain`. Revision 3 builds on revision 2 (`nexrad_vcp_update_plan_rev2.md`). It adds the findings of the red team review of the VCP code (`reviews/red-team/2026-12-03-nexrad-vcp-code.md` on branch `red-team/2026-12-03-nexrad-vcp-code`), records the fixes made the same day, and gives the MAG change they cause.

## What changed since revision 2

The code review checked the cut tables against all 15 cited Level II files and about 3,700 other Level II headers, and checked the rules against NOAA Radar Operations Center (ROC) documents. Revision 2's open questions now have answers:

- **SAILS placement has a published rule.** The ROC SAILS Description Document (January 2013, Section 3.e) gives it, so revision 2's Step 4 ("fit a timing rule") becomes "implement the ROC rule." The rule depends on where the previous volume ended, which is why fixed positions failed.
- **The page 5 table is VCP 215.** Its surveillance pulse counts match the decoded VCP 215 files. Decision D2 is closed unless the sheet's owner says otherwise.
- **The sheet's STP cuts are the staggered-pulse-pair (SPP) waveform.** SPP runs at 15 operational sites in 2026, and every SPP cut is slower than the batch cut the repository models. The sheet's SPP pulse counts differ from the decoded SPP files, so the sheet looks like a pre-deployment draft. The decoded Level II tables stay the reference (decision D1, below).

The review also found three things revision 2 didn't cover:

- **Add MPDA.** An operator option for VCPs 212 and 215 that adds a second Doppler cut on the lowest one or two elevations.
- **Low-cut sites.** At a site whose lowest cut is below 0.5°, SAILS and MRLE rescan the low cut, and the 0.5° group stays. Neither existing low-cut mode did this.
- **VCP 12.** It doesn't use SZ-2, so its Doppler rate never changes, but the sweep included slow-Doppler VCP 12 modes.

## What's fixed

All fixes are options; the defaults are unchanged, so every existing result and pinned test reproduces. Switching defaults is decision D1.

| Finding | Fix | Where |
| --- | --- | --- |
| RT-13: SAILS and MRLE placement | `insert_rule="roc"`: the ROC rule, extended to n rescans at equal spacing, with `prev_avset_top_deg` for the previous volume's termination | `nexrad_vcp_rev1.m` |
| RT-14: low-cut sites | `low_el_mode="lowest"`: low cut added first, 0.5° group kept, SAILS rescans the low cut, MRLE counts groups from it | `nexrad_vcp_rev1.m` |
| RT-15: Add MPDA missing | `mpda=0|1|2` for VCPs 212 and 215, with decoded Doppler rates 20.028 and 14.458°/s | `nexrad_vcp_rev1.m` |
| RT-16: SPP cuts missing | `waveform_set="spp"` for VCPs 35, 212, and 215, from decoded files | `nexrad_vcp_rev1.m` |
| RT-17: impossible VCP 12 modes | Left out of the new mode set | `vcp_mode_cases_rev1.m` |
| RT-19: non-finite options | NaN and −Inf rejected; AVSET must stop at a cut elevation | `nexrad_vcp_rev1.m` |
| RT-21: fastest Doppler rate missing | 20.028°/s added to the new mode set | `vcp_mode_cases_rev1.m` |
| All of the above in the sweep | `set="rev2"`: 1,204 modes ("all") and 382 ("lowest"), against 216 and 74 | `vcp_mode_cases_rev1.m`, `nexrad_mode_scans_rev1.m` |

### Checks on the fixes

- **`test_vcp_insert_rule_rev1.m` (9 tests)** shows the ROC rule reproducing:
  - decoded VCP 34 and 35 (after 1.3°);
  - VCP 212 SAILS×1 at KLOT, KOAX, and KHGX (previous terminations read from the previous volumes);
  - VCP 212 SAILS×2 and ×3 and MRLE×2 and ×3 at KDMX, KIWX, KDTX, and KGRR (previous terminations chosen to fit, each a cut the radar can stop at);
  - the VCP 112 ConOps statements;
  - the KPAH low-cut sequences.

  It also checks that placement doesn't change any time share.
- **`test_vcp_modes_rev2.m` (4 tests)** pins the SPP and Add MPDA tables to the decoded files and checks the time share by hand (0.595 at 0.5° for VCP 212, Add MPDA, SAILS×3, AVSET 6.4°, Doppler 14.458°/s). It also checks that the rev2 set builds and has no VCP 12 Doppler modes.
- **The full suite** passes on MATLAB R2025b: 275 tests, 0 failed.
- **The red team's draft failing tests** (on the review branch) still fail, by design: they test the defaults, which haven't changed.

## How much the MAG moves

`report_vcp_modes_rev2.m` compares the worst-mode envelope, ASR-11 to WSR-88D with the ROC pattern, over 364 pairs of takeoff angles (ATC radar 0°, 1°, 2°, 4°; WSR-88D −1° to 8° in 0.1° steps). Values are on the gain tables' 0.05 dB grid.

*Table 1. New mode set (rev2) minus the current set (rev1), dB.*

| Percentile | Largest rise | Where (ATC / WSR-88D takeoff) | Largest fall |
| --- | --- | --- | --- |
| 99% | +1.25 | 4.0° / −0.5° | −0.05 |
| 99.9% | +0.50 | 4.0° / 0.0° | 0.00 |
| 99.99% | +0.05 | 1.0° / −0.7° | 0.00 |
| 99.999% | +1.25 | 0.0° / −0.7° | −0.05 |

- **Every largest rise comes from one mode:** VCP 212 with SAILS×3, Add MPDA on the lowest elevation, AVSET at 6.4°, and a Doppler rate of 20.028°/s. That mode spends 61.6% of its time at 0.5°, against 51.8% for the busiest rev1 mode.
- **The rises sit at WSR-88D takeoff angles from −0.8° to 1.1°.** Nothing changes above 1.6°, so the slower SPP cuts don't move the worst case at their own elevations.
- **The 0.05 dB falls** come from leaving out the VCP 12 slow-Doppler modes, which the radar can't run.

*Table 2. Site with a 0.3° low cut: "lowest" minus "add," dB (rev1 modes).*

| Percentile | Largest rise | Largest fall |
| --- | --- | --- |
| 99% | +1.50 | −0.70 |
| 99.9% | +3.00 | −0.45 |
| 99.99% | +0.10 | −0.05 |
| 99.999% | +4.05 | −1.15 |

At low-cut sites, the current "add" mode understates the MAG on paths near the low cut by up to 4 dB at 99.999%, and overstates it on some paths near 0.5°. Per-site tables for those sites need rebuilding with "lowest."

## Remaining steps

The steps below replace revision 2's Steps 3 to 9. Steps 1 and 2 (provenance and sheet data files) stand as written there.

1. **Decide the defaults (D1).** Switching `insert_rule`, `low_el_mode`, and the sweep set to the new values changes pinned references. Regenerate them in one commit that names the cause:
   - `test_data/rev6_ts_reference_rev1.csv` (time series; depends on order);
   - the lookup references from `make_mag_lookup_reference_rev1.m` (mode set);
   - the Rev 5 two-part references (mode set);
   - the mode-count tests (216 and 74 become 1,204 and 382).
2. **Rerun the published numbers** with the rev2 set: the methodology report's percentiles, the MACD paper's VCP 212 case, and the per-site low-cut tables (`report_numbers_rev8.m`). Trace each change above 0.1 dB to a time-share change, as revision 2 required.
3. **Measure RT-13's effect on time-ordered results** (time series, scan clock, alignment, MACD) with `insert_rule="roc"`. Positions don't change MAG percentiles, but they do change revisit times.
4. **Confirm previous terminations** for the KDMX, KIWX, KDTX, and KGRR cases by decoding the volumes before them. The tests now use terminations chosen to fit.
5. **Add the sheet as a table source** (revision 2, Step 3), labeled as a draft, for comparison only.
6. **Update the help text** for the remaining minor findings: rates are commanded, not achieved (RT-22); 1.3° and 3.1° are now commanded as 1.27° and 3.08°; VCPs 31 and 32 come from data only (RT-20).
7. **Strengthen the tests** found weak by the mutation check (RT-18): pin every table to decoded values and test the 6.4° boundary.

## Decisions for Nick

| # | Decision | Options |
| --- | --- | --- |
| D1 | Defaults | Switch to `insert_rule="roc"`, `low_el_mode="lowest"`, and `set="rev2"`, and regenerate references in one commit, or keep the current defaults and run the new ones as cases |
| D3 | VCP 212 SAILS×2 | Now placed by the ROC rule and checked against one decoded file; accept, or wait for more files |
| D4 | Doppler rates in the sweep | Default, slowest, and fastest (now in rev2), or every decoded rate |
| D5 | SAILS and AVSET order | The ROC rule places rescans on the previous volume and places them again if this volume ends earlier (Section 3.e.ii). Accept it as the model, or ask ROC to confirm |
| D6 | Add MPDA in the worst case | It sets the new worst case. Keep it in the envelope (it's an operator option seen at seven operational sites and one test radar in the decoded sample) or report it separately |

Decision D2 (page 5) is closed: VCP 215.

## Sources

- NOAA ROC, "[Supplemental Adaptive Intra-Volume Low-Level Scan (SAILS) Description Document](https://www.weather.gov/media/roc/NewScience/Supplemental_Adaptive_Intra_Volume_Low_Level_Scan_Description_Document_Final.pdf)," January 2013, Section 3.e.
- NOAA ROC, "[Convective VCP Decision Matrix](https://www.roc.noaa.gov/public-documents/operations-branch/VCP_Info_Sheet.pdf)" (VCP Info Sheet), February 2026.
- NOAA ROC, "[NEXRAD Technical Information](https://roc.noaa.gov/public-documents/wsr88d/NEXRAD-Technical-Information.pdf)," November 2026.
- NOAA ROC, "Theory and Concept of Operations for VCP 112," March 2019.
- NOAA NEXRAD Level II archive on AWS (`unidata-nexrad-level2`), decoded with MetPy 1.7.
- NEXRAD WSR-88D VCP detail sample set, supplied by Nick, December 3, 2026 (provenance to confirm).

**DRAFT//PRE-DECISIONAL**
