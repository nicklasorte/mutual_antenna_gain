**DRAFT//PRE-DECISIONAL**

# NEXRAD VCP update plan

Plan, revision 1, December 3, 2026. Repository `nicklasorte/mutual_antenna_gain`, `main` at commit `1257bb5`.

## Goal

Make the repository's WSR-88D (NEXRAD) scan model match every volume coverage pattern (VCP) in the NEXRAD VCP detail sample set that Nick supplied on December 3, 2026. Then rerun the mode sweep and report how the mutual antenna gain (MAG) results change.

The scan model lives in three files:

- `nexrad_vcp_rev1.m`: the cut table of each VCP (elevation, waveform, azimuth rate) and the rules for SAILS, MRLE, AVSET, the Doppler rate, and a site low cut.
- `vcp_mode_cases_rev1.m`: every mode combination the radar's control software allows, 216 modes.
- `nexrad_mode_scans_rev1.m`: one scan struct per mode, for the gain tables.

## What the sample set holds

The sample set is five pages:

| Page | Content | Volume time on the sheet |
| --- | --- | --- |
| 1 | PRF sets A, C, and E (CS and CD frequencies, eight PRF numbers each) and the SPRT set (eight codes). Sets B and D "are not currently used." | Not applicable |
| 2 | VCP 34, SAILS×1, SPRT off, AVSET off, PRF set C. 12 cuts, 0.5° to 4.5° | 10:34 (634 s) |
| 3 | VCP 35, SAILS×1, SPRT on, AVSET off, PRF set C. 14 cuts, 0.5° to 6.4° | 8:22 (502 s) |
| 4 | VCP 212, SAILS×3, SPRT on, AVSET on. 23 cuts, 0.5° to 19.5° | 5:57 (357 s) |
| 5 | Labeled VCP 212, SAILS×3, SPRT on, AVSET on. 14 cuts, 0.5° to 6.4°, one SAILS update | 4:59 (299 s) |

Each VCP table gives, for every cut: elevation, scan time in seconds, waveform, PRF number, maximum range, pulses per radial, and scan rate in degrees per second. On every page, the scan times add up exactly to the stated volume time. The scan rates add up to within 1 s of it. So the volume times don't include the time to move between elevations, which matches the repository.

## How the repository compares

The repository models eight VCPs: 12, 31, 32, 34, 35, 112, 212, and 215. Each was decoded from an operational Level II file (2024 to 2026). The sample set covers 34, 35, and 212, plus the page 5 table.

### What matches

- **Elevations and cut order.** Every base cut (excluding SAILS) has the same elevation and order on the sheet as in the repository, for VCPs 34, 35, and 212.
- **VCP 34 rates.** Every rate is within 1% of the repository's.
- **SAILS limits.** The sheet's SAILS counts (×1 for 34 and 35, ×3 for 212) are within the repository's limits.

### What differs

**Azimuth rates.** Table 1 gives the largest differences. The sheet's rate minus the repository's rate, as a percentage of the repository's rate:

*Table 1. Rate differences, sheet against repository.*

| VCP | Cut | Sheet (°/s) | Repository (°/s) | Difference |
| --- | --- | --- | --- | --- |
| 34 | Doppler (CD), CDX | 8.57 | 8.492 | +0.9% |
| 35 | Doppler (CD) at 0.5°, 0.9°, 1.3° | 15.65 | 14.458 | +8.2% |
| 35 | 1.8° to 6.4° | 14.98 to 17.81 | 15.491 to 18.073 | −1.5% to −4.3% |
| 212 | Doppler (CD) at 0.5°, 0.9°, 1.3° | 20.00 | 12.524 | +59.7% |
| 212 | 1.3° surveillance (CS) | 22.50 | 23.027 | −2.3% |
| 212 | 1.8° | 23.55 | 26.389 | −10.8% |
| 212 | 10° | 30.00 | 28.411 | +5.6% |
| 212 | 8°, 12.5° to 19.5° | 27.69 | 28.422 to 28.740 | −2.6% to −3.7% |

The repository already treats the split-cut Doppler rate as a site setting (`cd_rate_deg_s`). It knows four decoded values: 12.524, 14.458, 15.831, and 17.106°/s. The sheet adds two: 15.65°/s (VCP 35) and 20.00°/s (VCP 212). The base volume (no SAILS) is 251.8 s on the sheet against 279.3 s in the repository for VCP 212, and 407.2 s against 410.0 s for VCP 35.

**Waveform.** For the 1.8° to 6.4° cuts of VCPs 35 and 212, the sheet gives staggered PRT (STP). The repository labels them batch (B). The waveform doesn't change the antenna pattern or the scan, so it doesn't change the MAG. It does matter for radar-to-radar I/N work that depends on pulse timing.

**SAILS placement.** The repository places each SAILS rescan at the elevation-group boundary nearest k/(n+1) of the base volume time. That rule doesn't reproduce the sheet. These results come from `nexrad_vcp_rev1` run in MATLAB:

*Table 2. Where each SAILS rescan goes: after which elevation.*

| Case | Sheet | Repository rule |
| --- | --- | --- |
| VCP 34, SAILS×1 | 1.3° | 0.9° |
| VCP 35, SAILS×1 | 1.3° | 0.9° |
| VCP 212, SAILS×1 | No sheet (Level II files: 1.3°) | 1.3° |
| VCP 212, SAILS×3 | 1.3°, 3.1°, and 8.0° | 0.9°, 1.3°, and 5.1° |
| Page 5 table, SAILS×1 | 1.8° | 1.3° if read as VCP 215 with AVSET at 6.4° |

The sheet puts each SAILS rescan after a complete low-elevation group, never between the 0.9° and 1.3° groups. Running the same rule on the sheet's own rates still misplaces them, so the rule is wrong, not just the rates.

**The page 5 table.** Its title says VCP 212 with SAILS×3, but the evidence says otherwise:

- Its surveillance rates (11.61, 13.33, and 15.65°/s) are within 1.7% of the repository's VCP 215 rates (11.470, 13.370, and 15.919°/s). VCP 212's are 21.18 to 22.50°/s.
- It has one SAILS rescan, and VCP 215 allows at most one.
- Its 14 cuts match VCP 215 with SAILS×1 and AVSET ending the volume at 6.4°.
- Its SAILS rescan comes after 1.8°, where the repository's rule puts the VCP 215 rescan in the full volume.

So the page 5 table is most likely VCP 215 with SAILS×1 and AVSET at 6.4°, with a copied title. Nick needs to confirm this (decision D2).

### What the sample set doesn't cover

- VCPs 12, 31, 32, 112, and 215 (except possibly page 5).
- VCP 212 with SAILS×1 or SAILS×2, MRLE, and the AVSET terminations other than page 5.
- Where SAILS rescans go when AVSET ends the volume before the place a rescan would go (for example, the third VCP 212 rescan after 8.0° with AVSET at 6.4°).

## Steps

### Step 1: Record the provenance of the sample set

Find the sample set's source, date, and software build, and confirm it's public or cleared. Until then, the repository cites it as "NEXRAD WSR-88D VCP detail sample set, supplied by Nick, December 3, 2026." The PDF isn't committed until its release status is known.

**Check:** the source is a public NOAA Radar Operations Center (ROC) document or a cleared copy of one.

### Step 2: Put the sheet's tables in the repository as data

Add `nexrad_vcp_sheet_rev1.csv` with one row per cut of each sheet table, as printed: VCP, page, cut number, elevation, scan time, waveform, PRF number, maximum range, pulses per radial, rate, and a `kind` column (base or sails). Add `nexrad_prf_sets_rev1.csv` with PRF sets A, C, E, and SPRT.

**Check:** a test reads the CSV and confirms that each VCP's scan times add up to the sheet's volume time exactly, and the rates to within 1.5 s.

### Step 3: Give the cut tables a source option

Add `table_source="level2"|"sheet"` to `nexrad_vcp_rev1`.

- **`"level2"`** keeps the tables decoded from Level II files, so existing results reproduce.
- **`"sheet"`** uses the sheet's rates for VCPs 34, 35, and 212. For VCPs the sheet doesn't cover, it falls back to the Level II table and says so in `scan.source_file`.

Add the waveform label `STP` and new columns for PRF number and pulses per radial in `scan.cuts`. Record each table's source in `scan.source_file`.

**Check:** with `table_source="sheet"`, the base volume times are 521.1 s (VCP 34), 407.2 s (VCP 35), and 251.8 s (VCP 212), each within 0.1 s.

### Step 4: Replace the SAILS rule with explicit positions

Replace the time-based placement with a per-VCP table of insert positions: the elevation after which each rescan goes, for each SAILS count:

| VCP | SAILS×1 | SAILS×2 | SAILS×3 | Source |
| --- | --- | --- | --- | --- |
| 34 | 1.3° | Not allowed | Not allowed | Sheet, page 2 |
| 35 | 1.3° | Not allowed | Not allowed | Sheet, page 3 |
| 212 | 1.3° | Open (decision D3) | 1.3°, 3.1°, 8.0° | Level II files (×1); sheet, page 4 (×3) |
| 12 | Same as 212 | Same as 212 | Same as 212 | Assumed; needs a source |
| 215 | 1.8° | Not allowed | Not allowed | Sheet, page 5 (if D2 confirms); repository rule |
| 112 | 1.8° | Not allowed | Not allowed | The repository's note on the Level II file |

Place the rescans in the full volume first, then apply AVSET. This matches page 5 (rescan after 1.8°, volume ending at 6.4°). The repository now does it the other way around, which puts the page 5 rescan after 1.3°.

**Check:** `nexrad_vcp_rev1` reproduces every sheet sequence cut for cut (Table 2) and the decoded Level II sequences of VCP 212 and VCP 112 with SAILS×1.

### Step 5: Add the sheet's Doppler rates to the mode sweep

Add 15.65°/s and 20.00°/s to the known Doppler rates. Keep 12.524°/s as the slowest value, because it gives the longest dwell at low elevation. Decide whether the sweep runs every known rate or only the default and the slowest (decision D4).

**Check:** the mode count after the change matches a hand count of the new combinations.

### Step 6: Rerun the results and compare

Rerun the mode sweep with `table_source="sheet"`, then compare against the current results:

- The MAG percentiles across all modes (99.9% to 99.9999%), and the worst mode at each.
- The MACD paper's VCP 212 case (99.999% value of 68.87 dBi).
- The simple function's `nexrad_rate="vcp212"` option.

**Deliverable:** `report_numbers_vcp_sheet_rev1.m`, a table of old and new values with the change in dB, and a figure of the change by mode.

**Check:** with `table_source="level2"`, every pinned reference test still passes unchanged.

### Step 7: Update the tests and documents

- Add tests for Steps 2 to 5. Keep the Level II tests as they are.
- Update the methodology report (next revision) and the MACD paper with the new numbers, and cite the sample set.
- Add a short section to the antenna patterns working paper on which VCPs reach the horizon (every VCP has its lowest cut at 0.5° unless the site has a lower cut).

### Step 8: Get the rest of the VCP sheets

The file is called a sample set. Ask for the full set, especially VCPs 12, 31, 32, 112, and 215, VCP 212 with SAILS×2, MRLE, and AVSET cases. Each new sheet goes into the CSV from Step 2 and the position table from Step 4.

## Decisions for Nick

| # | Decision | Options |
| --- | --- | --- |
| D1 | Which tables are the default | Keep the Level II tables as default and run the sheet as a case, or make the sheet the default once Step 1 confirms its source |
| D2 | The page 5 table | Treat it as VCP 215 with SAILS×1 and AVSET at 6.4°, or get the corrected sheet |
| D3 | VCP 212 with SAILS×2 | Leave it out of the sweep until a sheet gives the positions, or assume positions (for example, 1.3° and 4.0°) and label them assumed |
| D4 | Doppler rates in the sweep | Default and slowest only (as now), or every known rate |

## Order

1. Steps 1 and 2 come first; Step 1 can run alongside the code work, but the PDF isn't committed until it's done.
2. Steps 3 and 4 follow, because they need the CSV.
3. Steps 5 to 7 follow Steps 3 and 4.
4. Step 8 is ongoing; each new sheet reruns Steps 2 and 4.

## How the numbers in this plan were checked

- The sheet values were read from the PDF and checked by adding up the scan times against each page's stated volume time.
- The repository values come from `nexrad_vcp_rev1.m` at commit `1257bb5`.
- The SAILS positions under the repository rule (Table 2) come from running `nexrad_vcp_rev1` in MATLAB R2025b.

**DRAFT//PRE-DECISIONAL**
