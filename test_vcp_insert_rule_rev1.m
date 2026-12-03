function tests = test_vcp_insert_rule_rev1
%TEST_VCP_INSERT_RULE_REV1 Tests for the ROC SAILS/MRLE rule and the "lowest" low-cut mode.
%   Red team RT-13, RT-14 and RT-19 (reviews/red-team/2026-12-03-nexrad-vcp-code.md).
%   Observed sequences come from VCP messages (Message Type 5) decoded with
%   MetPy 1.7 from NOAA Level II files on AWS (unidata-nexrad-level2),
%   decoded 2026-12-03, and from ROC documents. "after X" means the rescan
%   follows the last cut at X deg.
%
%   Previous-volume terminations: KLOT, KOAX and KHGX were read from the
%   previous volume's files. For KDMX, KIWX, KDTX and KGRR the termination
%   is the cut the rule needs; it is a cut the radar can stop at, but it
%   was not read from the previous file.
%
%   DRAFT//PRE-DECISIONAL
tests = functiontests(localfunctions);
end

function testVcp34and35AfterLowGroups(tc)
% ROC rule: VCP 35 base 409 s (rounded) + 97 s rescan -> target 253 s;
% the 1.3 deg group ends at 285 s (delta 32), the 0.9 deg group at 194 s
% (delta 59): after 1.3. Decoded: 435 of 435 VCP 34/35 SAILS volumes.
verifyEqual(tc, after(nexrad_vcp_rev1(35, sails=1, insert_rule="roc")), 1.3);
verifyEqual(tc, after(nexrad_vcp_rev1(35, sails=1, cd_rate_deg_s=15.831, insert_rule="roc")), 1.3);
verifyEqual(tc, after(nexrad_vcp_rev1(34, sails=1, insert_rule="roc")), 1.3);
% The default rule places them after 0.9 (kept for existing results).
verifyEqual(tc, after(nexrad_vcp_rev1(35, sails=1)), 0.9);
end

function testVcp212Sails1DecodedSites(tc)
% KLOT 2024-05-07 (CD 12.524, previous volume stopped at 6.4): after 1.3.
% KOAX 2024-04-26 15:05 (CD 17.106, previous stopped at 8.0): after 1.8.
% KHGX 2024-07-08 (CD 14.458, previous stopped at 10.0): after 1.8.
verifyEqual(tc, after(nexrad_vcp_rev1(212, sails=1, cd_rate_deg_s=12.524, avset_top_deg=6.4, ...
    insert_rule="roc", prev_avset_top_deg=6.4)), 1.3);
verifyEqual(tc, after(nexrad_vcp_rev1(212, sails=1, cd_rate_deg_s=17.106, ...
    insert_rule="roc", prev_avset_top_deg=8.0)), 1.8);
verifyEqual(tc, after(nexrad_vcp_rev1(212, sails=1, cd_rate_deg_s=14.458, ...
    insert_rule="roc", prev_avset_top_deg=10.0)), 1.8);
end

function testVcp212Sails2and3(tc)
% KDMX20240521_075535 (CD 14.458, SAILSx2): after 1.3 and 5.1.
% KDMX20240521_113239 (CD 20.028, SAILSx3): after 0.9, 2.4 and 6.4.
verifyEqual(tc, after(nexrad_vcp_rev1(212, sails=2, cd_rate_deg_s=14.458, ...
    insert_rule="roc", prev_avset_top_deg=15.6)), [1.3 5.1]);
verifyEqual(tc, after(nexrad_vcp_rev1(212, sails=3, cd_rate_deg_s=20.028, ...
    insert_rule="roc", prev_avset_top_deg=15.6)), [0.9 2.4 6.4]);
end

function testMrleDecoded(tc)
% KIWX20240507_204455 (VCP 212, CD 17.106) and KDTX20240507_225527 (VCP 12):
% MRLEx2 after 4.0. KDMX20240521_213224 (VCP 212, CD 17.106): MRLEx3
% after 5.1. KGRR20240507_200418 (VCP 212, CD 18.446): MRLEx2 after 2.4.
verifyEqual(tc, after(nexrad_vcp_rev1(212, mrle=2, cd_rate_deg_s=17.106, insert_rule="roc")), 4.0);
verifyEqual(tc, after(nexrad_vcp_rev1(12, mrle=2, insert_rule="roc")), 4.0);
verifyEqual(tc, after(nexrad_vcp_rev1(212, mrle=3, cd_rate_deg_s=17.106, insert_rule="roc")), 5.1);
verifyEqual(tc, after(nexrad_vcp_rev1(212, mrle=2, cd_rate_deg_s=18.446, ...
    insert_rule="roc", prev_avset_top_deg=6.4)), 2.4);
end

function testVcp112ConOps(tc)
% ROC VCP 112 Theory and ConOps: SAILS at the midpoint by time, after 1.8
% deg for the full volume and after 1.3 deg when AVSET stops at 6.4.
verifyEqual(tc, after(nexrad_vcp_rev1(112, sails=1, insert_rule="roc")), 1.8);
verifyEqual(tc, after(nexrad_vcp_rev1(112, sails=1, avset_top_deg=6.4, insert_rule="roc")), 1.3);
end

function testFinalInsertionRecompute(tc)
% A previous full volume puts the third VCP 212 rescan after 8.0 deg; with
% this volume stopping at 6.4 the rescans are placed again on this volume
% (ROC Section 3.e.ii), so all three stay in it.
s = nexrad_vcp_rev1(212, sails=3, avset_top_deg=6.4, insert_rule="roc", prev_avset_top_deg=Inf);
verifyEqual(tc, sum(s.cuts.kind == "sails"), 3*2);
verifyLessThanOrEqual(tc, max(s.cuts.el_deg), 6.4 + 1e-9);
end

function testTimeShareUnchangedByRule(tc)
% Position does not change the time at each elevation, so MAG percentiles
% (which weight elevations by time share) cannot change with the rule.
for c = {{212, 3, Inf}, {212, 2, 6.4}, {35, 1, Inf}, {112, 1, 6.4}}
    v = c{1};
    a = share(nexrad_vcp_rev1(v{1}, sails=v{2}, avset_top_deg=v{3}));
    b = share(nexrad_vcp_rev1(v{1}, sails=v{2}, avset_top_deg=v{3}, insert_rule="roc"));
    verifyEqual(tc, b, a, "AbsTol", 1e-12);
end
end

function testLowestLowCutMode(tc)
% KPAH20240526_230613 (VCP 212, CD 15.831, 0.3 deg low cut, SAILSx3):
% 4 groups at 0.3 deg and 1 at 0.5 deg. KPAH20240526_121139 (MRLEx4):
% rescans 0.3, 0.5, 0.9 and 1.3, not 1.8.
s = nexrad_vcp_rev1(212, sails=3, cd_rate_deg_s=15.831, low_el_deg=0.3, low_el_mode="lowest", insert_rule="roc");
verifyEqual(tc, sum(s.cuts.el_deg == 0.3), 4*2);
verifyEqual(tc, sum(s.cuts.el_deg == 0.5), 1*2);
m = nexrad_vcp_rev1(212, mrle=4, cd_rate_deg_s=17.106, low_el_deg=0.3, low_el_mode="lowest");
r = m.cuts(m.cuts.kind == "mrle", :);
verifyEqual(tc, unique(r.el_deg)', [0.3 0.5 0.9 1.3]);
% Time share at 0.3 deg, VCP 212 SAILSx3 AVSET 6.4, CD 12.524: "add" gives
% the low cut one group (11.5%), "lowest" four (45.8%, red team RT-14).
a = nexrad_vcp_rev1(212, sails=3, avset_top_deg=6.4, low_el_deg=0.3);
l = nexrad_vcp_rev1(212, sails=3, avset_top_deg=6.4, low_el_deg=0.3, low_el_mode="lowest");
fa = sum(a.cuts.dur_s(a.cuts.el_deg == 0.3))/a.volume_s;
fl = sum(l.cuts.dur_s(l.cuts.el_deg == 0.3))/l.volume_s;
verifyEqual(tc, fa, 0.115, "AbsTol", 0.002);
verifyEqual(tc, fl, 0.458, "AbsTol", 0.002);
verifyEqual(tc, l.volume_s, a.volume_s, "AbsTol", 1e-9);
end

function testOptionValidation(tc)
% Red team RT-19: non-finite and non-cut values fail loudly.
verifyError(tc, @() nexrad_vcp_rev1(212, avset_top_deg=NaN), "radar_coupling:vcpAvset");
verifyError(tc, @() nexrad_vcp_rev1(35, avset_top_deg=-Inf), "radar_coupling:vcpAvset");
verifyError(tc, @() nexrad_vcp_rev1(212, avset_top_deg=7.0), "radar_coupling:vcpAvset");
verifyError(tc, @() nexrad_vcp_rev1(212, cd_rate_deg_s=NaN), "radar_coupling:vcpCdRate");
verifyError(tc, @() nexrad_vcp_rev1(212, low_el_deg=NaN), "radar_coupling:vcpLowEl");
verifyError(tc, @() nexrad_vcp_rev1(212, sails=1, prev_avset_top_deg=8), "radar_coupling:vcpPrevAvset");
verifyError(tc, @() nexrad_vcp_rev1(212, sails=1, insert_rule="roc", prev_avset_top_deg=7), "radar_coupling:vcpAvset");
end

% -------------------------------------------------------------------------
function e = after(s)
% Elevation of the cut just before each inserted group.
c = s.cuts;
start = find(c.kind ~= "base" & c.kind ~= "low_el" & [true; c.kind(1:end-1) ~= c.kind(2:end)]);
e = round(c.el_deg(start - 1)', 6);
end

function f = share(s)
[g, el] = findgroups(s.cuts.el_deg);
f = [el, splitapply(@sum, s.cuts.dur_s, g)/s.volume_s];
end
