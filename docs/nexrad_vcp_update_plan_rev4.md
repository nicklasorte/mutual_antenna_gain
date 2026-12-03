**DRAFT//PRE-DECISIONAL**

# NEXRAD VCP update plan

Plan, revision 4, December 3, 2026. Repository `nicklasorte/mutual_antenna_gain`. Revision 4 builds on revision 3 (`nexrad_vcp_update_plan_rev3.md`). Nick confirmed that the VCP detail sample set comes from NOAA and asked that the model hold to it. This revision records how the model now does that and what it changes.

## What changed since revision 3

- **Provenance is settled.** The sample set is NOAA's. Revision 2's Step 1 is closed.
- **The sheet is a table source.** `nexrad_vcp_rev1(..., table_source="noaa_sheet")` uses the sheet's cut tables (elevations, waveforms, and rates) for the VCPs the sheet covers. Revision 3 kept the sheet "for comparison only"; it now governs those VCPs wherever it's used.
- **The sheet is data in the repository**, transcribed from the PDF:
  - `data/noaa_vcp_sheet_rev1.csv`: every printed cut, with page, elevation, scan time, printed waveform, waveform code, PRF number, maximum range, pulses per radial, rate, and whether the row is a base cut or a SAILS rescan.
  - `data/noaa_vcp_sheet_meta_rev1.csv`: per page, the SAILS, SPRT, AVSET, and PRF-set settings, total scan time, SAILS update times, and notes.
  - `data/noaa_vcp_sheet_prf_rev1.csv`: PRF sets A, C, and E and the SPRT codes.
- **A mode set holds to the sheet.** `vcp_mode_cases_rev1(avset, set="rev3")` has the revision 2 options (Add MPDA, ROC rescan rule) on the sheet's tables: 526 modes with every AVSET termination.
- **A second set adds everything outside the sheet.** Nick asked that anything beyond the NOAA tables also be included. `set="rev4"` is the rev3 set plus:
  - every decoded split-cut Doppler rate (12.524, 14.458, 15.831, 17.106, 18.446, and 20.028°/s) for VCPs 35, 212, and 215, leaving out any within 0.05°/s of the table's own rate;
  - the Level II tables of VCPs 34, 35, 212, and 215 next to the sheet's, batch and SPP, with the same options (labels "L2" and "L2 SPP").

  The sheet's modes keep their rev3 labels and tables. That's 4,256 modes with every AVSET termination, and 1,358 with AVSET at 6.4° only.

## How the model holds to the sheet

| Sheet page | Printed as | Modeled as | Source of each cut |
| --- | --- | --- | --- |
| 1 | VCP 34 | VCP 34 | Sheet |
| 2 | VCP 35 | VCP 35 | Sheet |
| 3 | VCP 212 | VCP 212 | Sheet |
| 5 | VCP 212 | VCP 215 | Sheet to 6.4°; Level II above 6.4° (`table_source="noaa_sheet+level2"`) |
| None | Not covered | VCPs 12, 31, 32, 112 | Level II |

Waveform codes map one to one: CS/W and CS/SZ2 to CS, CD/W and CD/SZ2 to CD, CD/WO to CDX, BATCH to B, and STP to SPP. The sheet prints STP for VCPs 35, 212, and 215, so the sheet tables have no batch-or-SPP choice; `waveform_set="spp"` with the sheet is an error.

### Checks against the PDF

`test_vcp_noaa_sheet_rev1.m` (6 tests) builds each printed volume with `table_source="noaa_sheet"` and `insert_rule="roc"` and compares it with the CSV:

- **Transcription:** every printed scan time equals round(360/rate), and each page's scan times add up to its printed total (10:34, 8:22, 5:57, and 4:59).
- **Cut by cut:** elevation, waveform, rate, scan time, and rescan position all match the printed volume, SAILS rescans included: VCPs 34 and 35 after 1.3°, VCP 212 after 1.3°, 3.1°, and 8.0°, and page 5 (AVSET at 6.4°) after 1.8°.
- **SAILS update times:** the times between the starts of successive 0.5° surveillance cuts are 5:34, 4:39, 1:44, 1:17, 1:30, and 2:38, as printed.
- **Fallback:** VCPs 12, 31, 32, and 112 give the same tables as Level II.
- **Mode sets:** the rev3 set builds, has no SPP variants, and uses the sheet's rates. The rev4 set contains every rev3 mode with its sheet table, adds the Level II modes only for the sheet VCPs, and builds.

So the ROC rule from revision 3, which needed no change, reproduces every printed rescan position with the sheet's own rates.

## How much the MAG moves

`report_vcp_modes_rev3.m` compares the worst-mode envelope, ASR-11 to WSR-88D with the ROC pattern, over the same 364 pairs of takeoff angles as revision 3. Values are on the gain tables' 0.05 dB grid.

*Table 1. Differences between the mode sets, smallest to largest over the 364 pairs, dB.*

| Percentile | rev3 minus rev2 | rev3 minus rev1 | rev4 minus rev3 | rev4 minus rev2 |
| --- | --- | --- | --- | --- |
| 99% | −0.10 to +0.05 | 0.00 to +1.20 | 0.00 to +0.10 | 0.00 to +0.05 |
| 99.9% | −0.05 to +0.05 | −0.05 to +0.45 | 0.00 to +0.05 | 0.00 to +0.05 |
| 99.99% | −0.05 to 0.00 | 0.00 to +0.05 | 0.00 to +0.05 | 0.00 |
| 99.999% | −0.10 to +0.05 | −0.05 to +1.20 | 0.00 to +0.10 | 0.00 to +0.05 |

- **Holding to the sheet moves the envelope by 0.1 dB at most** against revision 3's Level II set (rev2). The larger change from rev1 comes from the options added in revision 3, not from the sheet.
- **The worst mode is the same kind:** VCP 212 with SAILS×3, Add MPDA on the lowest elevation, and AVSET at 6.4°, now on the sheet's rates. The 0.10 dB falls sit at WSR-88D takeoff angles near 0°, where rev2's worst mode used the Level II rates (surveillance 21.149°/s at 0.5° against the sheet's 21.18°/s, Doppler 20.028°/s against 20.00°/s), which give 0.5° a slightly larger time share.
- **Dropping the batch tables for VCPs 35, 212, and 215 lowers no envelope value by more than 0.1 dB.** The batch cuts are faster than the sheet's SPP cuts, but they're at 1.8° and above.
- **The sheet-plus-extras set (rev4) is never below either set, and no more than 0.1 dB above.** It contains both, so it can't be lower. Where it's higher, the worst mode is the Level II version of the same VCP 212 mode (SAILS×3, Add MPDA, AVSET 6.4°, Doppler 20.028 or 18.446°/s). The other decoded Doppler rates set no part of the envelope.

The comparison is in `docs/figures/vcp_modes_rev3_compare.csv` and `docs/figures/fig_vcp_modes_rev3_delta.png`, which `report_vcp_modes_rev3.m` writes for all four sets.

## Remaining steps

These replace revision 3's remaining steps.

1. **Decide the defaults (D1).** Options are now: the sheet-held set (`set="rev3"`, `table_source="noaa_sheet"`), the Level II set (`set="rev2"`), or the current defaults. Switching changes pinned references; regenerate them in one commit that names the cause (`test_data/rev6_ts_reference_rev1.csv`, the lookup references, the Rev 5 two-part references, and the mode-count tests).
2. **Rerun the published numbers** with the chosen set: the methodology report's percentiles, the MACD paper's VCP 212 case, and the per-site low-cut tables (with `low_el_mode="lowest"`).
3. **Measure the effect on time-ordered results** (time series, scan clock, alignment, MACD) with `insert_rule="roc"`.
4. **Confirm previous terminations** for the KDMX, KIWX, KDTX, and KGRR cases by decoding the volumes before them.
5. **Update the help text** for RT-20 and RT-22.
6. **Strengthen the tests** found weak by the mutation check (RT-18).

## Decisions for Nick

| # | Decision | Options |
| --- | --- | --- |
| D1 | Defaults | Sheet plus extras (rev4, the worst case over everything known), sheet only (rev3), Level II only (rev2), or keep the current defaults and run the new sets as cases |
| D2 | Page 5 label | The page prints "VCP 212," but its surveillance rates, pulse counts, SAILS×1 limit, and 6.4° AVSET stop match VCP 215, and its cuts differ from page 3's VCP 212. The model treats it as VCP 215. Confirm with NOAA, or model it as a second VCP 212 variant |
| D3 | VCP 212 SAILS×2 | Placed by the ROC rule and checked against one decoded file; accept, or wait for more files |
| D5 | SAILS and AVSET order | The ROC rule matches every printed sheet sequence; accept it as the model, or ask ROC to confirm |
| D6 | Add MPDA in the worst case | It sets the worst case in both rev2 and rev3. Keep it in the envelope or report it separately |
| D7 | Sheet coverage | The sheet covers four VCPs, and VCP 215 only to 6.4°. Ask NOAA for sheets for VCPs 12, 31, 32, 112, and VCP 215's full volume, or keep Level II for those |

Decision D4 (Doppler rates in the sweep) is settled: rev4 includes every decoded rate. The sheet-only set (rev3) keeps the sheet's rate plus 12.524°/s and 20.028°/s where they differ from it by more than 0.05°/s.

## Sources

- NOAA, "NEXRAD WSR-88D VCP Detail" sample set (five pages), supplied by NOAA through Nick, December 2026. Transcribed to `data/noaa_vcp_sheet_*_rev1.csv`.
- NOAA ROC, "[Supplemental Adaptive Intra-Volume Low-Level Scan (SAILS) Description Document](https://www.weather.gov/media/roc/NewScience/Supplemental_Adaptive_Intra_Volume_Low_Level_Scan_Description_Document_Final.pdf)," January 2013, Section 3.e.
- NOAA ROC, "[Convective VCP Decision Matrix](https://www.roc.noaa.gov/public-documents/operations-branch/VCP_Info_Sheet.pdf)" (VCP Info Sheet), February 2026.
- NOAA ROC, "[NEXRAD Technical Information](https://roc.noaa.gov/public-documents/wsr88d/NEXRAD-Technical-Information.pdf)," November 2026.
- NOAA NEXRAD Level II archive on AWS (`unidata-nexrad-level2`), decoded with MetPy 1.7.

**DRAFT//PRE-DECISIONAL**
