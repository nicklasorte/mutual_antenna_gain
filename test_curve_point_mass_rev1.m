function tests = test_curve_point_mass_rev1
%TEST_CURVE_POINT_MASS_REV1 A MAG distribution with all its probability in
%   the first bin returns a one-row curve (red team RT-08, December 16,
%   2026). Before the fix the curve had no rows, so a reader of the curve
%   failed where the percentile is that bin's gain.
%
%   Run: results = runtests("test_curve_point_mass_rev1");
tests = functiontests(localfunctions);
end

function setupOnce(tc)
o = nexrad_asr11_mag_rev1(struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1));
T = gain_dist_table_rev1(o.sys_asr11.tx, {o.sys_asr11.scan}, ...
    struct("name", "point", "el_grid_deg", -0.5:0.5:1));
T.P_tx(:) = 0;
T.P_tx(1, :) = 1;          % every elevation: all probability in the first bin
T.P_rx = [];
tc.TestData.T = T;
end

function testPointMassCurveHasOneRow(tc)
T = tc.TestData.T;
R = verifyWarning(tc, @() mag_pair_cdf_rev1(T, T, 0, 0, ...
    struct("pct", [50 99], "return_curve", true)), "mag_pair:equalRates");
c = R.curve{1};
% Expected by hand: the sum of two point masses is one point mass in the
% first MAG bin, so the curve is one row at that bin's gain (the same gain
% as every percentile) with exceedance 0 percent.
verifyEqual(tc, height(c), 1);
verifyEqual(tc, c.gain_dBi, R.pct.p50);
verifyEqual(tc, c.gain_dBi, R.pct.p99);
verifyEqual(tc, c.exceed_pct, 0);
end
