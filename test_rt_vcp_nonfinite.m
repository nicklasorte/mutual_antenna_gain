function tests = test_rt_vcp_nonfinite
%TEST_RT_VCP_NONFINITE Red team draft: nexrad_vcp_rev1 must reject
%   non-finite or non-cut option values instead of returning an empty or
%   NaN scan. Not part of the repo.
tests = functiontests(localfunctions);
end

function testAvsetNaNRejected(tc)
% Expected: an error with an identifier. Actual (da8c977): a scan with 0
% cuts and volume_s = 0, even on VCP 35, which has no AVSET.
verifyError(tc, @() nexrad_vcp_rev1(212, avset_top_deg=NaN), "radar_coupling:vcpAvset");
verifyError(tc, @() nexrad_vcp_rev1(35, avset_top_deg=NaN), "radar_coupling:vcpAvset");
verifyError(tc, @() nexrad_vcp_rev1(212, avset_top_deg=-Inf), "radar_coupling:vcpAvset");
end

function testCdRateNaNRejected(tc)
% Expected: radar_coupling:vcpCdRate. Actual: volume_s = NaN, and
% gain_dist_table_rev1 returns NaN time weights W without an error.
verifyError(tc, @() nexrad_vcp_rev1(212, cd_rate_deg_s=NaN), "radar_coupling:vcpCdRate");
end

function testLowElNaNRejected(tc)
% Expected: radar_coupling:vcpLowEl. Actual: 2 cuts at NaN elevation.
verifyError(tc, @() nexrad_vcp_rev1(212, low_el_deg=NaN), "radar_coupling:vcpLowEl");
end

function testAvsetBetweenCutsRejectedOrSnapped(tc)
% AVSET ends the volume after a cut; 7.0 deg is not a VCP 212 cut.
% Expected: an error, or options.avset_top_deg reported as the cut used
% (6.4). Actual: accepted, scan equals AVSET 6.4, options say 7.0.
s = nexrad_vcp_rev1(212, avset_top_deg=7.0);
verifyEqual(tc, s.options.avset_top_deg, 6.4);
end
