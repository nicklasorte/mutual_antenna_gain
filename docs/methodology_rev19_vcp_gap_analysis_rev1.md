**DRAFT//PRE-DECISIONAL**

# Methodology report revision 19: WSR-88D scan-mode gap analysis and draft text

December 3, 2026. This gap analysis compares methodology report revision 18 (`docs/mutual_antenna_gain_methodology_report_rev18.md`) with the WSR-88D scan-mode code at `main` commit `4473fa2403e7ef02f3de9cd169bcbaa3bb820231`. It also covers the wrapper fix on branch `rev19-wip`, commit `d28783538d7a1d35a68b78cdc84aa53f620190f4`. It lists each gap, then gives report-ready text for the gaps that the code and the runs already made can fill.

## Scope and evidence

- **Entry points traced:** `report_vcp_modes_rev3.m` (MAG change between mode sets), `vcp_mode_cases_rev1.m` (mode sets), `nexrad_mode_scans_rev1.m`, `nexrad_vcp_rev1.m` (cut tables and options), `data/noaa_vcp_sheet_rev1.csv` (the NOAA sheet), and `nexrad_asr11_mag_rev1.m` (the wrapper that runs one mode through the time series).
- **Configured case:** the ROC specification pattern, the ASR-11, and exact CDFs, the same as revision 18. The code defaults are unchanged: `insert_rule="time_rev1"`, `low_el_mode="add"`, `table_source="level2"`, and mode set `rev1` (216 modes).
- **Results available:** three runs completed on December 3, 2026 in MATLAB R2025b on Nick's computer:
  - `docs/figures/vcp_modes_rev2_compare.csv` and `vcp_lowcut_compare.csv` (`report_vcp_modes_rev2.m`);
  - `docs/figures/vcp_modes_rev3_compare.csv` (`report_vcp_modes_rev3.m`), covering the rev1 to rev4 mode sets;
  - the test suite, 281 tests, none failed (`main` at `4473fa2`).

  These runs use ATC takeoff angles of 0°, 1°, 2°, and 4° and WSR-88D takeoff angles from −1° to 8° in 0.1° steps (364 pairs). That isn't the revision 18 surface for Table 8-1 (−1° to 3° at both ends in 0.05° steps).
- **Results not yet available:** the full rerun of the Section 8 and 9 results with the 4,256-mode set (`report_numbers_rev19.m` on `rev19-wip`). It hadn't run when the computer went offline. Every gap that needs it is marked "Missing results."

**Reproduction check.** On the 364 pairs, the rev1 set reproduces revision 18's Table 8-1 exactly: 31.05, 44.75, 50.30, and 68.70 dBi on a horizontal path, and 33.65, 48.05, 50.45, and 73.40 dBi at the largest. The WSR-88D takeoff angles where the largest values occur fall inside Table 8-1's ranges (`vcp_modes_rev3_compare.csv`, columns `*_rev1_dBi`). So the coarser grid finds the same peaks, and the differences between mode sets below can be compared with revision 18.

## Gap table

| # | Type | Anchor | Draft says | Code does | Source | Action |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Unsupported conclusion | D.1.12, after the bound proof: "The 74 modes include every WSR-88D VCP in the 2024 to 2026 survey (Step 5) and every option combination the radar allows, so the bound holds for any mix of current operations." Same claim in Section 14 ("Scan modes" row) and Section 8.3 ("The envelope bounds any mix of whole volumes of the 216 modes") | The mode set covers every option combination | The rev1 set has no Add MPDA, no SPP cuts, and no 20.028°/s Doppler rate. The rev2 set adds them and raises the envelope by up to 1.25 dB at 99% and 99.999% | `vcp_mode_cases_rev1.m:115-131`; `vcp_modes_rev2_compare.csv` | Replace; see text 5 |
| 2 | Mismatch | Section 11.3, bullet "Sites with a supplemental low cut couple a little more (A4)": "Adding one such cut to the worst mode raises the MAG by up to 0.65 dB" | One extra elevation group at the low cut ("add") | Decoded files at a low-cut site (KPAH) show SAILS rescanning the low cut and MRLE counting from it ("lowest"). Against "add," "lowest" raises the MAG by up to 4.05 dB at 99.999% and lowers it by up to 1.15 dB on some paths | `nexrad_vcp_rev1.m:302-307`, `396-403`; `vcp_lowcut_compare.csv` | Replace; see text 4 |
| 3 | Mismatch | Section 8.3, "Which mode sets each percentile," 99.999% bullet: "VCP 12 SAILS×3 AVSET 6.4 with a CD cut at 12.524° sets it alone" (also the 99% bullet and D.1.10's table) | VCP 12 has a slow-Doppler mode | VCP 12 doesn't use SZ-2, so its Doppler rate is always 24.994°/s. The rev2 to rev4 sets leave out VCP 12 rate variants | `vcp_mode_cases_rev1.m:115`; `nexrad_vcp_rev1.m:509-516` | Add a note; see text 6 |
| 4 | Obsolete version | D.1.6, paragraph starting "The cut tables in `nexrad_vcp_rev1` come from the VCP messages" | Level II tables only; four Doppler rates | A second table source, the NOAA VCP detail sample set, for VCPs 34, 35, 212, and 215; six decoded Doppler rates | `nexrad_vcp_rev1.m:229`, `568-588`; `vcp_mode_cases_rev1.m:79` | Replace; see text 1 |
| 5 | Missing explanation | D.1.6, paragraph starting "SAILS adds rescans of the 0.5° cuts during the volume" | Where rescans go isn't stated | ROC placement rule (option), Add MPDA, SPP cuts, low-cut handling | `nexrad_vcp_rev1.m:309-336`, `369-394`, `406-450`, `549-566` | Replace; see text 2 |
| 6 | Missing explanation | Section 8.1, Table "Inputs," row "WSR-88D scan modes" | 216 modes | Mode sets rev2, rev3 (sheet only), and rev4 (sheet plus extras); 1,204, 526, and 4,256 modes in the December 3 runs (derived) | `vcp_mode_cases_rev1.m:64`, `82-135` | Add a row and a new Section 8.4; see texts 3 and 7 |
| 7 | Missing validation | Section 15.14, bullet "The VCP tables reproduce the decoded Level II sequences. VCP 212 with SAILS×1 matches…" | Placement matches three files | The default placement rule matches those files only when AVSET is ignored, and misplaces VCP 34 and 35 rescans; the ROC rule matches all four printed sheet volumes cut by cut | `nexrad_vcp_rev1.m` help (insert_rule); `test_vcp_noaa_sheet_rev1.m:66-101`; `test_vcp_insert_rule_rev1.m` | Add Section 15.1 entry; see text 8 |
| 8 | Missing validation | Appendix A (code traceability) | n/a | The wrapper used for time series dropped the new VCP options without an error. Fixed on `rev19-wip`; no published number used those options | `nexrad_asr11_mag_rev1.m` at `d287835`, lines 565 and 1135 | Add Appendix A.1 entry; see text 9 |
| 9 | Missing results | Summary (bullets 3 and 9), Tables 8-1, 8-2, 8-3, 8-4, 9-1, 9-2, 11-1, and "Which mode sets each percentile" | 216-mode results | Interim values exist on the 364-pair grid only (text 7); the full surface, worst modes, time series, and NOAA case need `report_numbers_rev19.m` | `report_numbers_rev19.m` (`rev19-wip`) | Run, then update; see "Evidence still needed" |
| 10 | Missing explanation | Section 16, Open items | No VCP decisions | Decisions D1 (default mode set), D2 (page 5 label), D6 (Add MPDA in the worst case), D7 (sheet coverage) | `docs/nexrad_vcp_update_plan_rev4.md` | Add items; see text 10 |
| 11 | Missing explanation | Appendix C, References | No NOAA sheet or ROC SAILS document | Both cited in the code | `nexrad_vcp_rev1.m` help | Add; see text 11 |

Section 9.3's lock and periodic-recurrence studies (revisions 10 to 14) aren't rerun by `report_numbers_rev19.m`. Revision 19 should say they stay on the 216 modes.

## Draft text

The passages match the report's voice and terms. Footnotes link to code pinned to the commits above. Reviewer notes are outside the passages.

### Text 1. D.1.6: replace the paragraph on where the cut tables come from

> The cut tables have two sources. The first is the VCP messages in operational Level II files on the NOAA archive, decoded with MetPy; each table names its file in `scan.source_file`. The second is the NOAA "NEXRAD WSR-88D VCP Detail" sample set, which NOAA supplied in December 2026. It prints every cut of VCPs 34, 35, and 212, and of a fourth page labeled VCP 212 whose cuts match VCP 215 up to 6.4°.[^t1] With the sheet as the source, the model uses the sheet's elevations, waveforms, and rates for those VCPs, keeps the Level II cuts of VCP 215 above 6.4°, and keeps the Level II tables of VCPs 12, 31, 32, and 112, which the sheet doesn't cover. It records which in `scan.table_source`.[^t2] The rate of the Doppler cuts of the 0.5° to 1.3° split cuts follows the site's Doppler PRF. The decoded files show six rates: 12.524, 14.458, 15.831, 17.106, 18.446, and 20.028 degrees per second.[^t3] The option `cd_rate_deg_s` sets it for VCPs 35, 212, and 215. VCP 12 doesn't use the SZ-2 waveform, so its Doppler rate doesn't change.

[^t1]: Transcription of the sheet: `data/noaa_vcp_sheet_rev1.csv` (every printed cut) and `data/noaa_vcp_sheet_meta_rev1.csv` (totals, SAILS update times, notes), commit `4473fa2`.

[^t2]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/nexrad_vcp_rev1.m#L568-L588

[^t3]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/vcp_mode_cases_rev1.m#L79

Coordinated edit: Step 9 (D.1.10), sentence "Where a VCP's default Doppler-cut rate is faster than 12.524 degrees per second…" stays true for the 74- and 216-mode sets; add "Revision 19's mode sets add the other decoded rates (Section 8.4)."

### Text 2. D.1.6: replace the paragraph on SAILS, MRLE, and AVSET

> SAILS adds rescans of the lowest elevation during the volume. MRLE rescans the lowest two to four elevations once. AVSET ends the volume at 6.4° or above when no significant echoes lie above that elevation. SAILS and MRLE can't be combined; either can run with AVSET.
>
> Where a rescan goes doesn't change any elevation's share of the volume, so it doesn't change a CDF percentile. It changes the time-ordered results of Section 9. Through revision 18, the model put rescan k at the elevation boundary nearest k/(n + 1) of the base volume time. The ROC SAILS Description Document gives the radar's own rule. Each cut lasts its revolution time rounded to whole seconds. The total is the previous volume's time plus the rescans. Rescan k goes after the elevation whose running time, counting the rescans already placed, is nearest k/(n + 1) of that total. If the rescans don't all fit before this volume's last elevation, they're placed again with this volume's own time.[^t4] The option `insert_rule="roc"` applies this rule, and `prev_avset_top_deg` sets where the previous volume ended.
>
> Three more options match how operational radars scan:
>
> - **Add MPDA** (`mpda`, VCPs 212 and 215). The lowest one or two elevations each get a surveillance cut and two Doppler cuts, at 20.028 and 14.458 degrees per second, in place of the split cut. SAILS and MRLE repeat the whole group.[^t5]
> - **Staggered pulse pair cuts** (`waveform_set="spp"`, VCPs 35, 212, and 215). The 1.8° to 6.4° cuts use the SPP waveform, decoded from files of sites that ran it in 2026. Every SPP cut is slower than the batch cut it replaces.[^t6] The NOAA sheet prints these cuts as STP.
> - **Sites with a low cut below 0.5°** (`low_el_mode="lowest"`). The low cut becomes the lowest elevation: it comes first, SAILS rescans it, and MRLE counts from it, while the 0.5° cuts stay. This is what decoded files at such a site show.[^t7] The earlier options added one extra elevation (`"add"`, the default) or moved the 0.5° cuts down (`"replace"`).

[^t4]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/nexrad_vcp_rev1.m#L406-L450. NOAA ROC, SAILS Description Document, January 2013, Section 3.e. The document describes one rescan; the code spaces n rescans equally, as the ROC VCP Info Sheet describes.

[^t5]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/nexrad_vcp_rev1.m#L369-L394

[^t6]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/nexrad_vcp_rev1.m#L549-L566

[^t7]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/nexrad_vcp_rev1.m#L302-L307

### Text 3. Section 8.1: add a row to the Inputs table

> | WSR-88D scan modes, revision 19 | 216 | 4,256: the NOAA sheet's tables plus every Level II mode outside the sheet, with Add MPDA, SPP cuts, every decoded Doppler rate, and rescans placed by the ROC rule | The 216 modes leave out options operational radars run (Section 8.4) |

Reviewer note: whether revision 19 makes the 4,256 modes the baseline is decision D1. The text assumes it reports them as the revision 19 results with the 216-mode values beside them.

### Text 4. Section 11.3: replace the low-cut bullet (A4)

> - **Sites with a supplemental low cut couple more than revision 18 said (A4).** The NWS lists 22 sites with a supplemental cut from −0.2° to +0.4°. At such a site, decoded Level II files show SAILS rescanning the low cut, not the 0.5° cut, and MRLE counting elevations from it. Revision 18 modeled the low cut as one extra elevation, which gave it a single cut per volume. Modeled as the radar runs it (option `low_el_mode="lowest"`), the low cut gets the rescans: for VCP 212 with three SAILS rescans and AVSET at 6.4°, its share of the volume is 45.8% instead of 11.5%.[^t8] For a 0.3° low cut, that raises the MAG by up to 1.50 dB at 99%, 3.00 dB at 99.9%, 0.10 dB at 99.99%, and 4.05 dB at 99.999%, on paths near the low cut. It lowers it by up to 1.15 dB on some paths near 0.5°, which now gets less time (`docs/figures/vcp_lowcut_compare.csv`). Per-site tables for these sites should use `"lowest"`.

[^t8]: `test_vcp_insert_rule_rev1.m`, `testLowestLowCutMode`, commit `4473fa2` (expected shares 0.115 and 0.458).

### Text 5. D.1.12: replace the sentence on what the bound covers

> The bound covers only the modes in the envelope. Revision 18's 216 modes covered every VCP in the 2024 to 2026 survey and every SAILS, MRLE, and AVSET combination, but not three options operational radars run: Add MPDA, SPP cuts, and the fastest decoded Doppler rate. Adding them raises the envelope by up to 1.25 dB at 99% and 99.999% and 0.50 dB at 99.9% (Section 8.4). Revision 19's 4,256 modes include them. A future NEXRAD mode, or a Radar Next scan strategy, still needs its own run.

Coordinated edits: Section 14, "Scan modes" row, response column: replace "Revision 6 runs 216, adding every AVSET termination" with "Revision 6 runs 216, adding every AVSET termination; revision 19 runs 4,256, adding Add MPDA, SPP cuts, and every decoded Doppler rate on the NOAA sheet's tables (Section 8.4)." Section 8.3, last paragraph: "any mix of whole volumes of the 216 modes" becomes "of the modes in the set."

### Text 6. Section 8.3: note after the 99.999% bullet

> VCP 12 can't run a slow Doppler rate: it doesn't use SZ-2, and its Doppler cuts always turn at 24.994 degrees per second. The VCP 12 modes "with a CD cut at 12.524°" in the 216-mode set are therefore not operational modes, and revision 19's mode sets leave them out.[^t9] Their 0.5° to 1.3° cuts match VCP 212's at the same options, so VCP 212 modes give nearly the same values.[^t9b]

[^t9]: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/vcp_mode_cases_rev1.m#L115

[^t9b]: VCP 212 and VCP 12 cut tables: https://github.com/nicklasorte/mutual_antenna_gain/blob/4473fa2403e7ef02f3de9cd169bcbaa3bb820231/nexrad_vcp_rev1.m#L501-L516 (0.5° to 1.3° rates 21.149, 21.149, and 23.027 degrees per second in both)

Reviewer note: "nearly the same" rests on the cut tables (the 1.8° and higher cuts of VCPs 12 and 212 differ slightly). Confirm with `worst_modes_rev19.csv` which mode replaces VCP 12 where it set a percentile.

### Text 7. New Section 8.4, "Scan modes held to the NOAA VCP sheet"

> NOAA supplied a VCP detail sheet in December 2026, and revision 19 holds the WSR-88D model to it. For the four volumes the sheet prints, the model matches it cut by cut. Elevation, waveform, rate, scan time, and rescan position all agree, as do the SAILS update times (5:34, 4:39, 1:44, 1:17, 1:30, and 2:38) and the total scan times (10:34, 8:22, 5:57, and 4:59).[^t10] The ROC placement rule (Appendix D.1.6) gives every printed rescan position from the sheet's own rates.
>
> Four mode sets compare the effect of each change:
>
> | Set | Modes | Tables | Options added to the 216-mode set |
> | --- | --- | --- | --- |
> | rev1 | 216 | Level II | None (revision 6 to 18 baseline) |
> | rev2 | 1,204 | Level II | Add MPDA, SPP cuts, 20.028°/s Doppler rate, ROC placement; slow-Doppler VCP 12 modes left out |
> | rev3 | 526 | NOAA sheet (Level II where the sheet has none) | The same, without the batch-or-SPP choice the sheet fixes |
> | rev4 | 4,256 | NOAA sheet and Level II | Every rev3 mode, plus every decoded Doppler rate and the Level II batch and SPP tables of the sheet's VCPs |
>
> *Table 8-5. Envelope change between mode sets, smallest to largest over 364 pairs of takeoff angles (ATC 0°, 1°, 2°, and 4°; WSR-88D −1° to 8° in 0.1° steps), ASR-11, ROC specification. All values in dB.*
>
> | Percentile | rev2 − rev1 | rev3 − rev2 | rev4 − rev3 | rev4 − rev1 |
> | --- | --- | --- | --- | --- |
> | 99% | −0.05 to +1.25 | −0.10 to +0.05 | 0.00 to +0.10 | 0.00 to +1.25 |
> | 99.9% | 0.00 to +0.50 | −0.05 to +0.05 | 0.00 to +0.05 | 0.00 to +0.50 |
> | 99.99% | 0.00 to +0.05 | −0.05 to 0.00 | 0.00 to +0.05 | 0.00 to +0.05 |
> | 99.999% | −0.05 to +1.25 | −0.10 to +0.05 | 0.00 to +0.10 | −0.05 to +1.25 |
>
> Source: `docs/figures/vcp_modes_rev2_compare.csv` and `vcp_modes_rev3_compare.csv` (December 3, 2026).
>
> - **Add MPDA sets the new worst case.** Every largest rise comes from VCP 212 with three SAILS rescans, Add MPDA on the lowest elevation, and AVSET at 6.4°. That mode spends 61.6% of its time at 0.5° (derived), against 51.8% for revision 18's worst mode, because each of its four 0.5° groups holds two Doppler cuts.
> - **The rises sit at WSR-88D takeoff angles from −0.9° to 1.5°** at 99%, 99.9%, and 99.999%. The slower SPP cuts at 1.8° to 6.4° move no percentile by more than 0.05 dB.
> - **Holding to the sheet changes the envelope by 0.10 dB or less.** The rev1-to-rev4 change comes from the options, not from the sheet's rates.
> - **The falls of 0.05 dB** come from leaving out the VCP 12 slow-Doppler modes (Section 8.3).
>
> *Table 8-6. Envelope on the 364 pairs, ASR-11, ROC specification, 216 modes (rev1) and 4,256 modes (rev4). Values in dBi; "largest" is over the 364 pairs, all at ATC takeoff 0°.*
>
> | Percentile | Horizontal path, rev1 | Horizontal path, rev4 | Largest, rev1 | Largest, rev4 | WSR-88D takeoff of the largest, rev4 |
> | --- | --- | --- | --- | --- | --- |
> | 99% | 31.05 | 31.85 | 33.65 | 33.90 | 0.7° to 1.0° |
> | 99.9% | 44.75 | 44.95 | 48.05 | 48.35 | 0.5° |
> | 99.99% | 50.30 | 50.35 | 50.45 | 50.45 | 0.3° to 1.3° |
> | 99.999% | 68.70 | 69.90 | 73.40 | 74.00 | 0.6° |
>
> Source: `docs/figures/vcp_modes_rev3_compare.csv`. The rev1 columns equal Table 8-1. The ATC takeoff angles on this grid are 0°, 1°, 2°, and 4°, so Table 8-1's surface (−1° to 3° at both ends) can only raise the rev4 largest values.

[^t10]: `test_vcp_noaa_sheet_rev1.m`, `testPrintedVolumes` and `testSailsUpdateTimes`, lines 66-101, commit `4473fa2`.

Reviewer note: replace Table 8-6 with the full-surface values from `takeoff_worst_rev19.csv` when `report_numbers_rev19.m` runs, and update the summary bullets from it.

### Text 8. Section 15.1, Revision 19 checks

> - **The NOAA sheet.** `test_vcp_noaa_sheet_rev1.m` checks that every printed scan time equals the revolution time rounded to whole seconds, that each page's scan times add up to its printed total, and that the model reproduces each printed volume cut by cut, with its SAILS update times. VCPs the sheet doesn't cover give the Level II tables.
> - **Rescan placement.** `test_vcp_insert_rule_rev1.m` checks the ROC rule against decoded VCP 34, 35, 112, and 212 sequences and the VCP 112 ConOps statements. For KDMX, KIWX, KDTX, and KGRR, the previous volume's termination is the one the rule needs, not one read from the previous file.
> - **New options.** `test_vcp_modes_rev2.m` pins the SPP and Add MPDA tables to decoded files and checks one time share by hand (0.595 at 0.5°).
> - **Reproduction.** On the 364-pair grid, the 216-mode set reproduces Table 8-1's horizontal-path and largest values exactly.
> - **Suite.** All 281 tests passed in MATLAB R2025b on December 3, 2026.

### Text 9. Appendix A.1, Added in revision 19

> - `nexrad_vcp_rev1.m`: options `insert_rule`, `prev_avset_top_deg`, `mpda`, `mpda_cd_deg_s`, `waveform_set`, `table_source`, and `low_el_mode="lowest"`.
> - `data/noaa_vcp_sheet_rev1.csv`, `data/noaa_vcp_sheet_meta_rev1.csv`, `data/noaa_vcp_sheet_prf_rev1.csv`: the NOAA VCP detail sheet.
> - `vcp_mode_cases_rev1.m`, `nexrad_mode_scans_rev1.m`: mode sets `rev2`, `rev3`, and `rev4`.
> - `report_vcp_modes_rev2.m`, `report_vcp_modes_rev3.m`: Tables 8-5 and 8-6 and the low-cut comparison.
> - `nexrad_asr11_mag_rev1.m`: passes the new VCP options on to the cut tables. Before this fix, a revision 19 mode run through the wrapper built the 216-mode version of its scan without an error. No published number used those options.[^t11]
> - `report_numbers_rev19.m`: the Section 8 and 9 results with the 4,256 modes.

[^t11]: https://github.com/nicklasorte/mutual_antenna_gain/blob/d28783538d7a1d35a68b78cdc84aa53f620190f4/nexrad_asr11_mag_rev1.m#L565 (branch `rev19-wip`).

### Text 10. Section 16, new open items

> 14. **Default mode set (D1).** Whether the 4,256-mode set replaces the 216 modes as the baseline, and the rescan rule and low-cut mode with it. Switching changes the pinned references.
> 15. **Page 5 of the NOAA sheet (D2).** It's printed as VCP 212, but its rates, pulse counts, single SAILS rescan, and 6.4° AVSET stop match VCP 215. The model treats it as VCP 215. NOAA should confirm.
> 16. **Add MPDA in the worst case (D6).** It sets the new worst case. Whether a protection study keeps it in the envelope or reports it separately.
> 17. **Sheet coverage (D7).** NOAA sheets for VCPs 12, 31, 32, and 112, and for VCP 215 above 6.4°, would replace the remaining Level II tables.

### Text 11. Appendix C, new references

> - NOAA, "NEXRAD WSR-88D VCP Detail" sample set, five pages, December 2026 (supplied by NOAA).
> - NOAA Radar Operations Center, "[Supplemental Adaptive Intra-Volume Low-Level Scan (SAILS) Description Document](https://www.weather.gov/media/roc/NewScience/Supplemental_Adaptive_Intra_Volume_Low_Level_Scan_Description_Document_Final.pdf)," January 2013.

## Evidence still needed

| For | Run | Writes |
| --- | --- | --- |
| Summary bullets 2, 3, and 9; Tables 8-1 and 8-4; "Which mode sets each percentile" | `report_numbers_rev19.m`, Part A | `takeoff_worst_rev19.csv`, `worst_modes_rev19.csv`, `takeoff_diag_rev19.csv`, Figure 16 |
| Table 11-1 (NOAA case), with the low cut as "lowest" | Part D | `noaa_case_rev19.csv` |
| Summary bullets 6 and 8; Tables 9-1 and 9-2 | Part B (120 h at every one of the 4,256 modes, about one to two hours on six workers) | `ts_all_modes_rev19.csv`, `ts_envelope_rev19.csv` |
| Section 9.3 seed spread; Tables 8-2 and 8-3 | Parts C and E | `seeds_summary_rev19.csv`, `worked_example_rev19.csv`, `ref_levels_rev19.csv` |

Revision 19's summary and Section 8 tables should wait for these files. Texts 1 to 6 and 8 to 11 don't depend on them.

**DRAFT//PRE-DECISIONAL**
