function tests = test_bisect_fast_rev1
%TEST_BISECT_FAST_REV1 The factored mode-pair evaluation in the bisection
%   (Wt*E*Wr' instead of one row times kron(Wr, Wt)') gives the same
%   percentiles and worst modes as the original, bit for bit.
%   WSR-88D to WSR-88D with the 74 modes of nexrad_mode_scans_rev1
%   ("lowest"): 5476 mode pairs, the case where the original is slow.
%
%   Run: results = runtests("test_bisect_fast_rev1");
tests = functiontests(localfunctions);
end

function setupOnce(tc)
o = nexrad_asr11_mag_rev1(struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1, "nexrad_pattern", "nssl_measured"));
[scans, names] = nexrad_mode_scans_rev1("lowest");
tc.TestData.T = gain_dist_table_rev1(o.sys_nexrad.tx, scans, ...
    struct("name", "WSR-88D", "mode_names", names, "el_grid_deg", -0.5:0.05:1));
rs = RandStream("mrg32k3a", "Seed", 4);
tc.TestData.tx = [-0.5 + 1.5*rand(rs, 40, 1); 0; 0.05; -0.5; 1];      % random, grid nodes, ends
tc.TestData.rx = [-0.5 + 1.5*rand(rs, 40, 1); 0; 0.1; 1; -0.5];
end

function testSameAsOriginal(tc)
d = tc.TestData;
o = struct("pct", [50 90 99 99.9 99.99 99.999], "el_round_deg", 0.05);
R0 = mag_pair_cdf_rev1(d.T, d.T, d.tx, d.rx, setfield(o, "bisect_fast", false)); %#ok<SFLD>
R1 = mag_pair_cdf_rev1(d.T, d.T, d.tx, d.rx, setfield(o, "bisect_fast", true)); %#ok<SFLD>
verifyTrue(tc, isequaln(R0.pct, R1.pct), "percentiles differ");
verifyEqual(tc, R1.worst_mode, R0.worst_mode, "worst modes differ");
end

function testNearThresholdSameAsOriginal(tc)
% Red team RT-01 (December 15, 2026): put the threshold 5e-11 (as a
% probability) above and below exceedance values the curves actually take,
% so bisection steps fall inside the 1e-10 band where the original line
% must decide. The fast path must still give the original's results bit
% for bit (a sign or bound error in the band guard went unnoticed before).
d = tc.TestData;
k = 1:6;
C = mag_pair_cdf_rev1(d.T, d.T, d.tx(k), d.rx(k), struct("return_curve", true, "pct", 99, "el_round_deg", 0.05));
ex = [];
for j = 1:numel(k)
    e = C.curve{j}.exceed_pct;
    e = e(e > 0.001 & e < 20);                 % exceedances in the range the percentiles use
    ex = [ex; e(round(linspace(1, numel(e), min(3, numel(e)))))]; %#ok<AGROW> a few per pair
end
pct = unique(100 - [ex - 5e-9; ex + 5e-9])';
pct = pct(pct > 0 & pct < 100);
o = struct("pct", pct, "el_round_deg", 0.05);
R0 = mag_pair_cdf_rev1(d.T, d.T, d.tx(k), d.rx(k), setfield(o, "bisect_fast", false)); %#ok<SFLD>
R1 = mag_pair_cdf_rev1(d.T, d.T, d.tx(k), d.rx(k), setfield(o, "bisect_fast", true)); %#ok<SFLD>
verifyTrue(tc, isequaln(R0.pct, R1.pct), "percentiles differ near the threshold");
verifyEqual(tc, R1.worst_mode, R0.worst_mode, "worst modes differ near the threshold");
end

function testSameAsFullSearch(tc)
% Independent path: the full search over every bin (no bisection)
d = tc.TestData;
o = struct("pct", [99 99.99], "el_round_deg", 0.05);
R1 = mag_pair_cdf_rev1(d.T, d.T, d.tx(1:8), d.rx(1:8), o);
R2 = mag_pair_cdf_rev1(d.T, d.T, d.tx(1:8), d.rx(1:8), setfield(o, "pct_search", "full")); %#ok<SFLD>
verifyTrue(tc, isequaln(R1.pct, R2.pct));
end

function testFastIsDefault(tc)
% Default on: the option exists and is true unless set
d = tc.TestData;
R = mag_pair_cdf_rev1(d.T, d.T, 0, 0, struct("pct", 99.99));
verifyTrue(tc, R.bisect_fast);
end
