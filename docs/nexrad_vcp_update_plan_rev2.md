**DRAFT//PRE-DECISIONAL**

# NEXRAD VCP update plan

Plan, revision 2, December 3, 2026. Repository `nicklasorte/mutual_antenna_gain`, `main` at commit `be128ee`. Revision 2 replaces revision 1 (`nexrad_vcp_update_plan_rev1.md`) and addresses the red team review of December 3, 2026 (`reviews/red-team/2026-12-03-nexrad-vcp-plan.md` on branch `red-team/2026-12-03-nexrad-vcp-plan`). The table at the end shows how it addresses each finding.

## Goal

Make the repository's WSR-88D (NEXRAD) scan model consistent with every volume coverage pattern (VCP) in the NEXRAD VCP detail sample set that Nick supplied on December 3, 2026. Then rerun the mode sweep and report how the mutual antenna gain (MAG) results change, and why.

The scan model lives in three files:

- `nexrad_vcp_rev1.m`: the cut table of each VCP (elevation, waveform, azimuth rate) and the rules for SAILS, MRLE, AVSET, the Doppler rate, and a site low cut.
- `vcp_mode_cases_rev1.m`: every mode combination the radar's control software allows, 216 modes ("all") or 74 ("lowest," the pinned set).
- `nexrad_mode_scans_rev1.m`: one scan struct per mode, for the gain tables.

## What drives the MAG, and what doesn't

Every MAG path in the repository weights each elevation by its share of the volume time and ignores the order of the cuts:

- `radar_mutual_gain_cdf_rev1.m` (lines 277-279) draws each step with weight equal to its time fraction.
- `gain_dist_table_rev1.m` (line 137) sums the time at each elevation.
- `mag_exact_cdf_rev1.m` (line 220) weights each step by its duration.

So a change to the scan model can move a MAG percentile in only three ways:

1. **Rates** change how long each cut takes, and so each elevation's time share.
2. **SAILS, MRLE, and AVSET** add or remove cuts, which changes time shares.
3. **Cut order** matters only where it decides which cuts AVSET removes, for example whether a SAILS rescan falls before or after the AVSET termination.

Otherwise, cut order affects only the results that follow the scan in time: the time series, scan events, and alignment dwell (`rev6_reference_rev1.m`, `test_regression_rev6.m`, `example_asr11_drift_rev1.m`). The plan keeps these two kinds of change apart.

## What the sample set holds

| Page | Content | Volume time | SAILS update times |
| --- | --- | --- | --- |
| 1 | PRF sets A, C, and E (CS and CD frequencies for PRF numbers 1 to 8) and the SPRT set (codes 1 to 8). Sets B and D "are not currently used." A note on computing pulses per radial. | Not applicable | Not applicable |
| 2 | VCP 34, SAILS×1, SPRT off, AVSET off, PRF set C. 12 cuts, 0.5° to 4.5°. Waveforms CS/W, CD/W, BATCH, CD/WO (no SZ-2). Batch note: 11 surveillance and 63 Doppler pulses (CS PRF 3, CD PRF 1). | 10:34 (634 s) | 5:34 |
| 3 | VCP 35, SAILS×1, SPRT on, AVSET off, PRF set C. 14 cuts, 0.5° to 6.4°. Waveforms CS/SZ2, CD/SZ2, STP. | 8:22 (502 s) | 4:39 |
| 4 | VCP 212, SAILS×3, SPRT on, AVSET on. 23 cuts, 0.5° to 19.5° (full volume). Waveforms CS/SZ2, CD/SZ2, STP, CD/WO. | 5:57 (357 s) | 1:44, 1:17, 1:30 |
| 5 | Labeled VCP 212, SAILS×3, SPRT on, AVSET on. 14 cuts, 0.5° to 6.4°, one SAILS rescan. | 4:59 (299 s) | 2:38 |

Pages 3 to 5 carry the staggered PRT note: PRT2 = 1.5 PRT1, and the listed PRF is PRT1. No VCP page uses PRF set A or E.

Three facts about the sheet's numbers:

- **Scan times are rounded from the rates.** Every one of the 63 scan times equals round(360/rate). So the stated volume times are derived from the rates and exclude elevation transitions. That is a fact about the sheet. The VCP 112 Theory and ConOps (2019) gives 322 s for a volume that adds up to 320 s.
- **SAILS update times are time from volume start to the first rescan, then between rescans.** Checked: 334 s (VCP 34), 279 s (VCP 35), 104, 77, and 90 s (VCP 212), and 158 s (page 5).
- **VCP 34's waveforms lack SZ-2.** The repository's "CD" label means SZ-2, so VCP 34's Doppler cuts need their own label.

## How the repository compares

### What matches

- **Elevations and cut order.** Every base cut has the same elevation and order on the sheet as in the repository, for VCPs 34, 35, and 212.
- **VCP 34 rates.** Every rate is within 1%.
- **SAILS limits.** The sheet's SAILS counts are within the repository's limits.

### Rates

The appendix lists every cut. The largest differences, as the sheet's rate minus the repository's, in percent of the repository's:

*Table 1. Largest rate differences, sheet against repository.*

| VCP | Cut | Sheet (°/s) | Repository (°/s) | Difference |
| --- | --- | --- | --- | --- |
| 35 | Doppler (CD) at 0.5°, 0.9°, 1.3° | 15.65 | 14.458 | +8.2% |
| 35 | 4.0° | 17.30 | 18.073 | −4.3% |
| 212 | Doppler (CD) at 0.5°, 0.9°, 1.3° | 20.00 | 12.524 | +59.7% |
| 212 | 1.8° | 23.55 | 26.389 | −10.8% |
| 212 | 2.4° | 25.49 | 27.334 | −6.7% |
| 212 | 10° | 30.00 | 28.411 | +5.6% |
| 212 | 12.5° to 19.5° | 27.69 | 28.740 | −3.7% |

The Doppler rate of the split cuts is already a site setting in the repository (`cd_rate_deg_s`), with four decoded values: 12.524, 14.458, 15.831, and 17.106°/s. The sheet adds 15.65 and 20.00°/s.

### Waveform

For the 1.8° to 6.4° cuts of VCPs 35 and 212, the sheet gives staggered PRT (STP); the repository says batch (B). The waveform doesn't change the MAG. It matters for radar-to-radar I/N work that depends on pulse timing.

### SAILS placement

The repository places each rescan at the elevation-group boundary nearest k/(n+1) of the base volume time. Run in MATLAB, that rule disagrees with the sheet:

*Table 2. Where each SAILS rescan goes: after which elevation.*

| Case | Observed | Repository rule |
| --- | --- | --- |
| VCP 34, SAILS×1 (sheet, page 2) | 1.3° | 0.9° |
| VCP 35, SAILS×1 (sheet, page 3) | 1.3° | 0.9° |
| VCP 212, SAILS×3 (sheet, page 4) | 1.3°, 3.1°, 8.0° | 0.9°, 1.3°, 5.1° |
| Page 5, SAILS×1 | 1.8° | 1.3° (as VCP 215, AVSET at 6.4°) |
| VCP 212, SAILS×1, Doppler 12.524°/s (Level II, KLOT) | 1.3° | 1.3° |
| VCP 212, SAILS×1, Doppler 17.106 and 14.458°/s (Level II, KOAX and KHGX) | 1.8° | 1.8° |

Two things follow:

- **The radar moves the rescan when the rates change.** The Level II rows show the same VCP and SAILS count landing after 1.3° or 1.8° depending on the Doppler rate. So placement is a timing rule, not a fixed position, and a fixed table can't match all the data.
- **No rule tested so far fits every row.** The repository rule fits the Level II rows but not the sheet. Run on the sheet's own rates, it still misses. A rule that targets k·T/(n+1) of the total volume, including rescans, applied after AVSET, fits all four sheet pages but misses KLOT (2.4° instead of 1.3°).

### The page 5 table

Its title says VCP 212 with SAILS×3. The evidence:

- **For VCP 215:** its surveillance rates (11.61, 13.33, and 15.65°/s) are within 1.7% of the repository's VCP 215 rates. VCP 212's are 21.18 to 22.50°/s. It has one SAILS rescan, and VCP 215 allows at most one. Its 14 cuts match VCP 215 with SAILS×1 and AVSET at 6.4°.
- **Against VCP 215:** its Doppler rate is 20.00°/s, against 15.831°/s for VCP 215 in Level II (+26.3%). That matches the VCP 212 sheet, so the site's Doppler PRF setting (PRF 8) is likely the same in both. Its STP rates differ from the Level II VCP 215 rates by −0.2% to −5.0%.

The surveillance rates and the SAILS count make VCP 215 the most likely reading, with a copied title. Nick needs to confirm it (decision D2). The page doesn't settle whether SAILS is placed before or after AVSET (decision D5).

### What the sample set doesn't cover

- VCPs 12, 31, 32, 112, and 215 (other than, possibly, page 5).
- VCP 212 with SAILS×1 or SAILS×2, any MRLE case, and any AVSET case that ends the volume early with more than one SAILS rescan.

## Steps

### Step 1: Record the provenance of the sample set

Find its source, date, and software build, and confirm it's public or cleared. Until then, cite it as "NEXRAD WSR-88D VCP detail sample set, supplied by Nick, December 3, 2026." Don't commit the PDF until its release status is known.

**Check:** the source is a public NOAA Radar Operations Center (ROC) document or a cleared copy.

### Step 2: Put the sheet in the repository as data

- `nexrad_vcp_sheet_rev1.csv`: one row per cut of each page, as printed: VCP, page, cut, elevation, scan time, printed waveform (for example `CD/W`, `CD/SZ2`, `STP`, `BATCH`), PRF number, maximum range, pulses per radial, rate, and kind (base or sails).
- `nexrad_vcp_sheet_meta_rev1.csv`: one row per page: VCP as labeled, VCP as interpreted, SAILS count, SPRT, AVSET, PRF set, volume time, SAILS update times, and the page's notes.
- `nexrad_prf_sets_rev1.csv`: PRF sets A, C, E, and SPRT, with a column for whether any VCP page uses each.

**Check:** a test reads the files and confirms each page's scan times add up to its volume time, each scan time equals round(360/rate), and the SAILS update times equal the scan-time sums between rescans.

### Step 3: Add a table source and carry it through the sweep

Add `table_source="level2"|"sheet"` to `nexrad_vcp_rev1`, `vcp_mode_cases_rev1`, `nexrad_mode_scans_rev1`, and `nexrad_asr11_mag_rev1`.

- **`"level2"`** (default) keeps the decoded Level II tables. Every existing result reproduces.
- **`"sheet"`** uses the sheet's base rates for VCPs 34, 35, and 212, and VCP 215's base rates up to 6.4° if decision D2 confirms page 5. Other VCPs and cuts fall back to Level II, recorded in `scan.source_file`.

Add `STP` and the printed waveform to `scan.cuts`, with PRF number and pulses per radial. Label VCP 34's Doppler cuts without SZ-2.

**Check:** `nexrad_vcp_rev1(v, table_source="sheet")` returns the CSV's rate for every base cut, Doppler cuts included, within 0.005°/s.

### Step 4: Fit the SAILS timing rule to every observed sequence

Treat placement as a timing rule to fit, not a table. Add `sails_rule="time_rev1"|"fitted"`; `"time_rev1"` stays the default until decision D1.

1. Assemble the evidence: the four sheet sequences (Table 2), their SAILS update times, and the three Level II sequences (KLOT, KOAX, KHGX). Request the ROC description of how the radar places SAILS rescans, if one is public.
2. Test candidate rules against all seven sequences: the current rule, the total-volume rule, and rules that target equal update intervals.
3. Accept a rule only if it reproduces all seven cut sequences and the sheet's update times within 1 s.
4. If no rule fits, use overrides keyed on VCP, SAILS count, and Doppler rate, each tied to its source, and keep the best rule for unobserved cases, labeled unverified.

**Rules for this step:**
- MRLE keeps the current rule (`insert_groups`), labeled unverified, because no sheet covers MRLE.
- The order of SAILS and AVSET stays as it is until decision D5.
- `testVcp212SailsMatchesKOAXandKHGX` stays as a constraint. No existing test is weakened or deleted.

**Check:** the fitted rule (or rule plus overrides) reproduces all seven sequences and the update times. With `sails_rule="time_rev1"`, every existing test passes unchanged.

### Step 5: Decide the Doppler rates in the sweep

Add 15.65 and 20.00°/s to the known Doppler rates. Keep 12.524°/s as the slowest, because it gives the longest dwell at low elevation.

With `table_source="sheet"`, VCP 212's default Doppler rate becomes 20.00°/s, so the current sweep logic adds a 12.524°/s case for it. If decision D4 keeps "default and slowest," the mode count becomes 258 ("all") and 88 ("lowest"). Under `"sheet"` only, two expectations in `test_scripts_rev1.m` change: line 56 (75 cases) and line 65 (no VCP 212 case with "CD 12.524"). Add sheet-specific versions of those tests rather than editing the Level II ones.

Pairing the sheet's rates with 12.524°/s is a combination no file shows. Label those modes "sheet rates, slowest Doppler (not observed)."

**Check:** mode counts equal 258 and 88 under `"sheet"` (or the counts decision D4 sets), and 216 and 74 under `"level2"`.

### Step 6: State the expected effect before rerunning

The worst case is set by the longest dwell at low elevation:

- **The +59.7% Doppler difference can't raise the VCP 212 worst case.** The slowest rate (12.524°/s) stays in the sweep. The sheet's 20.00°/s only adds faster, less severe modes.
- **Slower non-Doppler cuts can raise it.** The 1.8° cut takes 12% longer on the sheet (26.389/23.55). That bounds the rise at about 10 log₁₀(1.12) = 0.49 dB for a percentile set by that elevation. The 2.4° cut bounds it at 0.30 dB. In VCP 35, the 4.0° cut bounds it at 0.19 dB.
- **Faster cuts lower a time share** (10°, VCP 212), but the volume total changes too. Each share has to be recomputed, not read from the rate alone.

Takeoff angles near 1.8° (about 1.7° to 2.0°) are where a change is most likely.

### Step 7: Rerun and compare, one change at a time

Run four configurations so each change has its own cause:

1. `level2`, current sweep: the reference.
2. `level2` with the sheet's mode set (adds 15.65 and 20.00°/s): the mode-set effect alone.
3. `sheet` rates, mode set held to configuration 2: the rate effect alone.
4. `sheet` rates with `sails_rule="fitted"`: the placement effect. It changes MAG only through AVSET.

Report the MAG percentiles from 99.9% to 99.9999% and the worst mode at each, for each configuration. Also report the MACD paper's VCP 212 case (99.999%: 68.87 dBi).

**Deliverable:** `report_numbers_vcp_sheet_rev1.m`, a table of values by configuration, and a figure of the change by mode.

**Checks:**
- Configuration 1 reproduces every pinned reference.
- Every change larger than 0.1 dB is traced to a change in an elevation's time share or to an added or removed cut.
- No change from configuration 3 to 4 unless AVSET removed a different set of cuts.

### Step 8: Update references and documents only on purpose

- If decision D1 makes the sheet or the fitted rule the default, regenerate these references in a separate commit that names the cause:
  - `test_data/rev6_ts_reference_rev1.csv`, used by `test_regression_rev6.m` (the time series depends on cut order).
  - The lookup references from `make_mag_lookup_reference_rev1.m`.
- These files read fixed values and stay unchanged by design:
  - `simple_mag_nexrad_asr11_rev1.m` (21.149°/s; sheet 21.18°/s, +0.15%).
  - `example_asr11_drift_rev1.m` (12.524°/s, still the slowest rate).
- Update the methodology report and the MACD paper with the new numbers, cite the sample set, and say which configuration produced each number.

### Step 9: Get the rest of the VCP sheets

Ask for the full set, especially:
- VCPs 12, 31, 32, 112, and 215.
- VCP 212 with SAILS×2.
- MRLE cases.
- AVSET cases that end the volume early with more than one SAILS rescan.
- The corrected page 5.

Each new sheet goes into the Step 2 files and the Step 4 evidence.

## Decisions for Nick

| # | Decision | Options |
| --- | --- | --- |
| D1 | Defaults | Keep `level2` and `time_rev1` as defaults and run the sheet as a case, or switch defaults after Step 1 confirms the source and Step 4 finds a rule |
| D2 | The page 5 table | Treat it as VCP 215, SAILS×1, AVSET at 6.4°, or get the corrected sheet |
| D3 | VCP 212 with SAILS×2 | Keep the current rule, labeled unverified, or leave it out until a sheet gives positions |
| D4 | Doppler rates in the sweep | Default and slowest only (258 and 88 modes under `"sheet"`), or every known rate |
| D5 | SAILS and AVSET order | Keep the current order (AVSET first, then SAILS placed in what's left), or place SAILS in the full volume first. Either needs a sheet or Level II file with early AVSET termination and SAILS×2 or ×3 before it's treated as verified |

## Order

1. Steps 1 and 2 first. Step 1 can run alongside the code work.
2. Step 3, then Steps 4 and 5.
3. Step 6 before Step 7.
4. Step 8 only after decision D1.
5. Step 9 is ongoing; each new sheet reruns Steps 2 and 4.

## How the red team findings are addressed

| Finding | Severity | How revision 2 addresses it |
| --- | --- | --- |
| RT-01: a fixed SAILS table contradicts the Level II data | Critical | Step 4 fits a timing rule to all seven sequences, with keyed overrides only where no rule fits; the KOAX and KHGX test stays |
| RT-02: SAILS order can't change MAG percentiles but breaks pinned tests | Critical | New section "What drives the MAG"; Step 4 behind `sails_rule`; Step 7 configuration 4 isolates placement; Step 8 lists the references |
| RT-03: page 5 evidence circular and incomplete | Major | Circular bullet dropped; evidence against added |
| RT-04: page 5 doesn't settle SAILS-AVSET order | Major | Order is decision D5; Step 4 keeps the current order |
| RT-05: the sweep can't run sheet tables; mode count changes | Major | Step 3 carries `table_source` through three more files; Step 5 states 258 and 88 and the affected tests; Step 7 separates mode-set and rate effects |
| RT-06: SAILS update times not used | Major | Stored in Step 2 and tested in Steps 2 and 4 |
| RT-07: MRLE changes silently | Major | Step 4: MRLE keeps the current rule, labeled unverified |
| RT-08: no statement of which changes can move the worst case | Major | Step 6, with bounds of 0.49, 0.30, and 0.19 dB |
| RT-09: weak checks in Steps 3 and 6 | Minor | Step 3 checks cut-by-cut rates from the function; Step 7 traces each change above 0.1 dB; transition-time wording limited to the sheet |
| RT-10: dependent files with fixed values | Minor | Step 8 lists them as unchanged by design |
| RT-11: Table 1 left out the 2.4° row | Minor | Row added; appendix lists every cut |
| RT-12: sheet notes and waveforms missing | Minor | Step 2 stores printed waveforms and notes; Step 3 labels VCP 34's non-SZ-2 Doppler cuts; PRF set use recorded |

## Appendix: every base cut, sheet against repository

Rates in °/s. Difference is the sheet minus the repository, in percent of the repository.

*VCP 34*

| Elevation | Waveform (sheet) | Sheet | Repository | Difference |
| --- | --- | --- | --- | --- |
| 0.5° | CS/W | 5.07 | 5.043 | +0.5% |
| 0.5° | CD/W | 8.57 | 8.492 | +0.9% |
| 0.9° | CS/W | 5.07 | 5.043 | +0.5% |
| 0.9° | CD/W | 8.57 | 8.492 | +0.9% |
| 1.3° | CS/W | 5.45 | 5.449 | 0.0% |
| 1.3° | CD/W | 8.57 | 8.492 | +0.9% |
| 1.8° | BATCH | 5.90 | 5.878 | +0.4% |
| 2.4° | CD/WO | 8.57 | 8.492 | +0.9% |
| 3.1° | CD/WO | 8.57 | 8.492 | +0.9% |
| 4.5° | CD/WO | 8.57 | 8.492 | +0.9% |

*VCP 35*

| Elevation | Waveform (sheet) | Sheet | Repository | Difference |
| --- | --- | --- | --- | --- |
| 0.5° | CS/SZ2 | 5.00 | 4.966 | +0.7% |
| 0.5° | CD/SZ2 | 15.65 | 14.458 | +8.2% |
| 0.9° | CS/SZ2 | 5.00 | 4.966 | +0.7% |
| 0.9° | CD/SZ2 | 15.65 | 14.458 | +8.2% |
| 1.3° | CS/SZ2 | 5.45 | 5.471 | −0.4% |
| 1.3° | CD/SZ2 | 15.65 | 14.458 | +8.2% |
| 1.8° | STP | 14.98 | 15.491 | −3.3% |
| 2.4° | STP | 17.27 | 17.754 | −2.7% |
| 3.1° | STP | 16.36 | 16.930 | −3.4% |
| 4.0° | STP | 17.30 | 18.073 | −4.3% |
| 5.1° | STP | 17.81 | 18.073 | −1.5% |
| 6.4° | STP | 17.81 | 18.073 | −1.5% |

*VCP 212*

| Elevation | Waveform (sheet) | Sheet | Repository | Difference |
| --- | --- | --- | --- | --- |
| 0.5° | CS/SZ2 | 21.18 | 21.149 | +0.1% |
| 0.5° | CD/SZ2 | 20.00 | 12.524 | +59.7% |
| 0.9° | CS/SZ2 | 21.18 | 21.149 | +0.1% |
| 0.9° | CD/SZ2 | 20.00 | 12.524 | +59.7% |
| 1.3° | CS/SZ2 | 22.50 | 23.027 | −2.3% |
| 1.3° | CD/SZ2 | 20.00 | 12.524 | +59.7% |
| 1.8° | STP | 23.55 | 26.389 | −10.8% |
| 2.4° | STP | 25.49 | 27.334 | −6.7% |
| 3.1° | STP | 27.79 | 28.224 | −1.5% |
| 4.0° | STP | 26.36 | 26.400 | −0.2% |
| 5.1° | STP | 25.96 | 26.400 | −1.7% |
| 6.4° | STP | 25.96 | 26.400 | −1.7% |
| 8.0° | CD/WO | 27.69 | 28.422 | −2.6% |
| 10° | CD/WO | 30.00 | 28.411 | +5.6% |
| 12.5° | CD/WO | 27.69 | 28.740 | −3.7% |
| 15.6° | CD/WO | 27.69 | 28.740 | −3.7% |
| 19.5° | CD/WO | 27.69 | 28.740 | −3.7% |

*Page 5, against the repository's VCP 215*

| Elevation | Waveform (sheet) | Sheet | Repository (VCP 215) | Difference |
| --- | --- | --- | --- | --- |
| 0.5° | CS/SZ2 | 11.61 | 11.470 | +1.2% |
| 0.5° | CD/SZ2 | 20.00 | 15.831 | +26.3% |
| 0.9° | CS/SZ2 | 13.33 | 13.370 | −0.3% |
| 0.9° | CD/SZ2 | 20.00 | 15.831 | +26.3% |
| 1.3° | CS/SZ2 | 15.65 | 15.919 | −1.7% |
| 1.3° | CD/SZ2 | 20.00 | 15.831 | +26.3% |
| 1.8° | STP | 15.95 | 16.776 | −4.9% |
| 2.4° | STP | 19.83 | 20.654 | −4.0% |
| 3.1° | STP | 18.82 | 19.534 | −3.7% |
| 4.0° | STP | 20.12 | 20.237 | −0.6% |
| 5.1° | STP | 19.23 | 20.237 | −5.0% |
| 6.4° | STP | 20.19 | 20.237 | −0.2% |

## How the numbers in this plan were checked

- Sheet values were read from the PDF pages and checked against each page's volume time and SAILS update times.
- Repository values come from `nexrad_vcp_rev1.m` at commit `be128ee`.
- Table 2's repository column comes from running `nexrad_vcp_rev1` in MATLAB R2025b; the Level II rows come from `test_nexrad_asr11_rev1.m`.
- An independent reviewer reproduced Tables 1 and 2 and the base volumes; see the red team review.

**DRAFT//PRE-DECISIONAL**
