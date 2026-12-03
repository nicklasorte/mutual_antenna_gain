function tests = test_vcp_noaa_sheet_rev1
%TEST_VCP_NOAA_SHEET_REV1 Tests that hold the WSR-88D model to the NOAA VCP sheet.
%   The NOAA "NEXRAD WSR-88D VCP Detail" sample set (December 2026) is
%   transcribed to data/noaa_vcp_sheet_rev1.csv and
%   data/noaa_vcp_sheet_meta_rev1.csv. These tests check that
%   nexrad_vcp_rev1(..., table_source="noaa_sheet", insert_rule="roc")
%   prints the same volumes as the sheet: every cut in order, every rate
%   and waveform, every scan time, the SAILS update times and the totals.
%
%   Page 5 is printed as "VCP 212"; it is modeled as VCP 215 (vcp_model in
%   the CSV), see the help of nexrad_vcp_rev1.
%
%   DRAFT//PRE-DECISIONAL
tests = functiontests(localfunctions);
end

function setupOnce(tc)
d = fullfile(fileparts(mfilename("fullpath")), "data");
o = detectImportOptions(fullfile(d, "noaa_vcp_sheet_rev1.csv"), "TextType", "string");
o = setvartype(o, ["vcp_label", "waveform_printed", "waveform_code", "kind"], "string");
tc.TestData.S = readtable(fullfile(d, "noaa_vcp_sheet_rev1.csv"), o);
o = detectImportOptions(fullfile(d, "noaa_vcp_sheet_meta_rev1.csv"), "TextType", "string");
o = setvartype(o, ["vcp_label", "sprt", "avset", "prf_set", "sails_update_s", "note"], "string");
tc.TestData.M = readtable(fullfile(d, "noaa_vcp_sheet_meta_rev1.csv"), o);
end

function testSheetTranscription(tc)
% Every printed scan time is round(360/rate), and each page's scan times
% add up to its printed total: VCP 34 10:34, VCP 35 8:22, VCP 212 5:57,
% page 5 4:59.
S = tc.TestData.S;  M = tc.TestData.M;
verifyEqual(tc, S.scan_s, round(360./S.rate_deg_s));
verifyEqual(tc, M.total_scan_s', [634 502 357 299]);
for k = 1:height(M)
    verifyEqual(tc, sum(S.scan_s(S.page == M.page(k))), M.total_scan_s(k), "page " + M.page(k));
end
end

function testSheetTables(tc)
% Base tables are the sheet's rows without the SAILS rescans.
s = nexrad_vcp_rev1(212, table_source="noaa_sheet");
verifyEqual(tc, s.cuts.rate_deg_s', [21.18 20.00 21.18 20.00 22.50 20.00 ...
    23.55 25.49 27.79 26.36 25.96 25.96 27.69 30.00 27.69 27.69 27.69]);
verifyEqual(tc, unique(s.cuts.waveform(7:12)), "SPP");
verifyEqual(tc, s.table_source, "noaa_sheet");
s = nexrad_vcp_rev1(34, table_source="noaa_sheet");
verifyEqual(tc, s.cuts.rate_deg_s', [5.07 8.57 5.07 8.57 5.45 8.57 5.90 8.57 8.57 8.57]);
verifyEqual(tc, s.cuts.waveform(7:10)', ["B" "CDX" "CDX" "CDX"]);
% VCP 215: page 5 to 6.4 deg, Level II above (flagged).
s = nexrad_vcp_rev1(215, table_source="noaa_sheet");
l = nexrad_vcp_rev1(215);
verifyEqual(tc, s.cuts.rate_deg_s(1:12)', [11.61 20.00 13.33 20.00 15.65 20.00 ...
    15.95 19.83 18.82 20.12 19.23 20.19]);
verifyEqual(tc, s.cuts(13:end, :), l.cuts(13:end, :));
verifyEqual(tc, s.table_source, "noaa_sheet+level2");
% VCPs the sheet does not cover keep the Level II tables.
for v = [12 31 32 112]
    a = nexrad_vcp_rev1(v, table_source="noaa_sheet");
    b = nexrad_vcp_rev1(v);
    verifyEqual(tc, a.cuts, b.cuts, "VCP " + v);
    verifyEqual(tc, a.table_source, "level2");
end
verifyError(tc, @() nexrad_vcp_rev1(212, table_source="noaa_sheet", waveform_set="spp"), "radar_coupling:vcpSheet");
end

function testPrintedVolumes(tc)
% The model volume equals the printed volume, cut by cut, SAILS rescans
% included: VCP 34 and 35 after 1.3 deg, VCP 212 after 1.3, 3.1 and 8.0
% deg, page 5 (AVSET at 6.4 deg) after 1.8 deg.
S = tc.TestData.S;
for c = {{1, 34, 1, Inf}, {2, 35, 1, Inf}, {3, 212, 3, Inf}, {5, 215, 1, 6.4}}
    [pg, v, n, top] = c{1}{:};
    s = nexrad_vcp_rev1(v, table_source="noaa_sheet", insert_rule="roc", sails=n, avset_top_deg=top);
    p = S(S.page == pg, :);
    lab = "page " + pg;
    verifyEqual(tc, s.cuts.el_deg, p.el_deg, "AbsTol", 1e-9, lab);
    verifyEqual(tc, s.cuts.waveform, p.waveform_code, lab);
    verifyEqual(tc, s.cuts.rate_deg_s, p.rate_deg_s, "AbsTol", 1e-12, lab);
    verifyEqual(tc, s.cuts.kind == "sails", p.kind == "sails", lab);
    verifyEqual(tc, round(s.cuts.dur_s), p.scan_s, lab);
end
end

function testSailsUpdateTimes(tc)
% Printed SAILS update times are the times between the starts of
% successive 0.5 deg surveillance cuts, in whole seconds: 5:34 (VCP 34),
% 4:39 (VCP 35), 1:44, 1:17 and 1:30 (VCP 212), 2:38 (page 5).
M = tc.TestData.M;
model = [34 35 212 215];
sails = [1 1 3 1];
top = [Inf Inf Inf 6.4];
for k = 1:4
    s = nexrad_vcp_rev1(model(k), table_source="noaa_sheet", insert_rule="roc", ...
        sails=sails(k), avset_top_deg=top(k));
    t0 = [0; cumsum(round(s.cuts.dur_s))];
    st = t0(s.cuts.el_deg == 0.5 & s.cuts.waveform == "CS");
    want = double(split(M.sails_update_s(k), ";"))';
    verifyEqual(tc, diff(st)', want, "VCP " + model(k));
    verifyEqual(tc, t0(end), M.total_scan_s(k), "total, VCP " + model(k));
end
end

function testRev3ModeSet(tc)
% set="rev3": rev2 options on the sheet tables; no batch/SPP choice for
% the sheet VCPs; 20.028 deg/s dropped next to the sheet's 20.00.
c3 = vcp_mode_cases_rev1("all", set="rev3");
lab = cellfun(@(x) string(x.label), c3);
verifyEqual(tc, numel(unique(lab)), numel(lab), "labels are unique");
verifyFalse(tc, any(contains(lab, " SPP")), "the sheet fixes the waveforms");
verifyFalse(tc, any(startsWith(lab, ["VCP 212", "VCP 215"]) & contains(lab, "CD 20.028")));
verifyTrue(tc, any(lab == "VCP 35 SAILSx1, CD 20.028"));
verifyTrue(tc, any(lab == "VCP 212 SAILSx3 MPDAx1 AVSET 6.4, CD 12.524"));
[scans, names] = nexrad_mode_scans_rev1("all", set="rev3");
verifyEqual(tc, names, lab(2:end));
k = find(names == "VCP 212 SAILSx3 AVSET 6.4", 1);
verifyEqual(tc, scans{k}.table_source, "noaa_sheet");
verifyEqual(tc, scans{k}.cuts.rate_deg_s(1), 21.18);
verifyEqual(tc, string(scans{k}.options.insert_rule), "roc");
end

function testRev4ModeSet(tc)
% set="rev4": the sheet-held modes (rev3, same labels and tables) plus the
% Level II extras: every decoded Doppler rate, and the Level II batch and
% SPP tables of the sheet VCPs ("L2", "L2 SPP").
c3 = vcp_mode_cases_rev1("all", set="rev3");
c4 = vcp_mode_cases_rev1("all", set="rev4");
l3 = cellfun(@(x) string(x.label), c3);
l4 = cellfun(@(x) string(x.label), c4);
verifyEqual(tc, numel(unique(l4)), numel(l4), "labels are unique");
[tf, i] = ismember(l3, l4);
verifyTrue(tc, all(tf), "every rev3 mode is in rev4");
src4 = cellfun(@(x) string(x.table_source), c4(i(2:end)));
src3 = cellfun(@(x) string(x.table_source), c3(2:end));
verifyEqual(tc, src4, src3, "rev3 modes keep their tables");
verifyTrue(tc, all(ismember(["VCP 212 SAILSx3 L2 AVSET 6.4", ...
    "VCP 212 SAILSx3 MPDAx1 L2 SPP AVSET 6.4, CD 20.028", ...
    "VCP 215 SAILSx1 AVSET 6.4, CD 14.458", "VCP 35 SAILSx1 L2 SPP, CD 18.446", ...
    "VCP 34 SAILSx1 L2"], l4)));
verifyFalse(tc, any(startsWith(l4, ["VCP 12 ", "VCP 31", "VCP 32", "VCP 112"]) & contains(l4, " L2")), ...
    "Level II is already the only table for VCPs the sheet does not cover");
verifyFalse(tc, any(contains(l4, " SPP") & ~contains(l4, " L2 SPP")), "SPP choice only on Level II tables");
[scans, names] = nexrad_mode_scans_rev1("all", set="rev4");
verifyEqual(tc, names, l4(2:end));
k = find(names == "VCP 212 SAILSx3 L2 AVSET 6.4", 1);
verifyEqual(tc, scans{k}.table_source, "level2");
verifyEqual(tc, scans{k}.cuts.rate_deg_s(1), 21.149);
end

function testWrapperPassesVcpOptions(tc)
% nexrad_asr11_mag_rev1 passes the rev2-rev4 VCP options to
% nexrad_vcp_rev1, so the time series runs the mode the label names.
o = struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1, "vcp", 212, "sails", 3, ...
    "avset_top_deg", 6.4, "mpda", 1, "waveform_set", "batch", "insert_rule", "roc", "table_source", "noaa_sheet");
w = nexrad_asr11_mag_rev1(o);
s = nexrad_vcp_rev1(212, sails=3, avset_top_deg=6.4, mpda=1, insert_rule="roc", table_source="noaa_sheet");
verifyEqual(tc, w.sys_nexrad.scan.rate_deg_s, s.rate_deg_s);
verifyEqual(tc, w.sys_nexrad.scan.tilt_deg, s.tilt_deg);
verifyEqual(tc, w.sys_nexrad.scan.table_source, "noaa_sheet");
end
