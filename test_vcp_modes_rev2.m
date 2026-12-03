function tests = test_vcp_modes_rev2
%TEST_VCP_MODES_REV2 Tests for Add MPDA, SPP cuts and the rev2 mode set.
%   Red team RT-15, RT-16, RT-17 and RT-21
%   (reviews/red-team/2026-12-03-nexrad-vcp-code.md). Decoded values come
%   from VCP messages (Message Type 5) in NOAA Level II files on AWS,
%   decoded with MetPy 1.7 on 2026-12-03.
%
%   DRAFT//PRE-DECISIONAL
tests = functiontests(localfunctions);
end

function testSppTablesMatchDecoded(tc)
% KFSX20260125_150707 (VCP 35), KCXX20260506_220039 (VCP 212),
% KCXX20260618_010032 (VCP 215): cuts 7-12 are SPP.
s = nexrad_vcp_rev1(35, waveform_set="spp");
verifyEqual(tc, s.cuts.rate_deg_s(7:12)', [14.810 17.238 16.633 17.303 17.809 17.809]);
verifyEqual(tc, unique(s.cuts.waveform(7:12)), "SPP");
s = nexrad_vcp_rev1(212, waveform_set="spp");
verifyEqual(tc, s.cuts.rate_deg_s(7:17)', [24.159 25.444 27.730 26.268 25.950 25.950 28.400 28.883 28.740 28.740 28.740]);
s = nexrad_vcp_rev1(215, waveform_set="spp");
verifyEqual(tc, s.cuts.rate_deg_s(7:12)', [15.831 19.797 18.787 20.083 19.171 20.182]);
% Every SPP cut is slower than its batch cut, so the volume is longer.
for v = [35 212 215]
    b = nexrad_vcp_rev1(v);
    p = nexrad_vcp_rev1(v, waveform_set="spp");
    verifyTrue(tc, all(p.cuts.rate_deg_s(7:12) < b.cuts.rate_deg_s(7:12)), "VCP " + v);
    verifyGreaterThan(tc, p.volume_s, b.volume_s);
end
verifyError(tc, @() nexrad_vcp_rev1(12, waveform_set="spp"), "radar_coupling:vcpSpp");
end

function testAddMpdaGroups(tc)
% KNQA20250216_050004 (VCP 212, Add MPDA x1): the 0.5 deg group is
% CS 21.149, CD 20.028, CD 14.458, and each SAILS rescan repeats all three.
s = nexrad_vcp_rev1(212, mpda=1, sails=3, cd_rate_deg_s=20.028);
g = s.cuts(s.cuts.el_deg == 0.5, :);
verifyEqual(tc, height(g), 4*3);
verifyEqual(tc, g.rate_deg_s(1:3)', [21.149 20.028 14.458]);
verifyEqual(tc, g.waveform(1:3)', ["CS" "CD" "CD"]);
verifyEqual(tc, sum(s.cuts.el_deg == 0.9), 2, "0.9 deg keeps its split cut");
s2 = nexrad_vcp_rev1(212, mpda=2);
verifyEqual(tc, sum(s2.cuts.el_deg == 0.9), 3, "MPDAx2 also covers 0.9 deg");
verifyError(tc, @() nexrad_vcp_rev1(35, mpda=1), "radar_coupling:vcpMpda");
end

function testAddMpdaTimeShare(tc)
% VCP 212, Add MPDA x1, SAILSx3, AVSET 6.4, other split cuts at 14.458:
% 0.5 deg group 360/21.149 + 360/20.028 + 360/14.458 = 59.897 s; base
% volume 222.83 s; 0.5 deg share = 4*59.897/(222.83 + 3*59.897) = 0.595,
% above the 0.518 of the highest rev1 mode (red team RT-15).
s = nexrad_vcp_rev1(212, mpda=1, sails=3, avset_top_deg=6.4, cd_rate_deg_s=14.458);
f = sum(s.cuts.dur_s(s.cuts.el_deg == 0.5))/s.volume_s;
verifyEqual(tc, f, 0.5952, "AbsTol", 5e-4);
end

function testRev2ModeSet(tc)
c1 = vcp_mode_cases_rev1();
c2 = vcp_mode_cases_rev1("all", set="rev2");
lab1 = cellfun(@(x) string(x.label), c1);
lab2 = cellfun(@(x) string(x.label), c2);
verifyEqual(tc, numel(lab1), 217, "rev1 unchanged: 216 modes plus the paper baseline");
verifyEqual(tc, numel(unique(lab2)), numel(lab2), "labels are unique");
verifyFalse(tc, any(startsWith(lab2, "VCP 12") & contains(lab2, "CD ")), "VCP 12 has no SZ-2 Doppler rate option");
verifyTrue(tc, any(lab2 == "VCP 212 SAILSx3 MPDAx1 AVSET 6.4"));
verifyTrue(tc, any(lab2 == "VCP 212 SAILSx3 MPDAx1 SPP AVSET 6.4, CD 20.028"));
verifyTrue(tc, any(lab2 == "VCP 215 SPP AVSET 6.4, CD 20.028"));
verifyTrue(tc, any(lab2 == "VCP 35 SAILSx1 SPP, CD 20.028"));
% Every rev2 mode builds.
[scans, names] = nexrad_mode_scans_rev1("all", set="rev2");
verifyEqual(tc, numel(scans), numel(lab2) - 1);
verifyEqual(tc, names, lab2(2:end));
end
