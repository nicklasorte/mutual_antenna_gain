function tests = test_chunk_split_rev1
%TEST_CHUNK_SPLIT_REV1 Splitting the parallel work of mag_pair_cdf_rev1
%   into smaller chunks gives the same gains, bit for bit, and spreads one
%   crowded table interval over several chunks.
%   WSR-88D to WSR-88D (VCP 212 SAILSx3, made-up angles near 0 deg, as in
%   a large run where most takeoff angles fall in one grid interval).
%
%   Run: results = runtests("test_chunk_split_rev1");
tests = functiontests(localfunctions);
end

function setupOnce(tc)
o = nexrad_asr11_mag_rev1(struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1, "nexrad_pattern", "nssl_measured"));
scan_n = nexrad_vcp_rev1(212, sails=3, avset_top_deg=6.4);
tc.TestData.Tn = gain_dist_table_rev1(o.sys_nexrad.tx, scan_n, ...
    struct("name", "WSR-88D", "mode_names", "VCP 212", "el_grid_deg", -0.5:0.05:0.5));
% 12 distinct rx (heavy-side) angles, all in the grid interval [0, 0.05],
% each with 3 tx angles: 36 pairs, 12 groups, one table interval
rx = repelem(linspace(0.002, 0.048, 12)', 3);
tx = repmat([-0.31; 0.013; 0.27], 12, 1);
tc.TestData.tx = tx;
tc.TestData.rx = rx;
end

function testSplitIsBitIdentical(tc)
d = tc.TestData;
o = struct("pct", [99 99.99], "el_round_deg", 0);
R1 = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_groups", Inf)); %#ok<SFLD>
R2 = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_groups", 1)); %#ok<SFLD>
R3 = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_groups", 5)); %#ok<SFLD>
verifyTrue(tc, isequaln(R1.pct, R2.pct), "chunks of 1 group changed the gains");
verifyTrue(tc, isequaln(R1.pct, R3.pct), "chunks of 5 groups changed the gains");
verifyEqual(tc, R1.worst_mode, R2.worst_mode);
end

function testChunkCounts(tc)
% One interval of 12 groups: Inf -> 1 chunk; 1 -> 12; 5 -> 3 (5, 5, 2)
d = tc.TestData;
o = struct("pct", 99.99);
verifyEqual(tc, mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_groups", Inf)).n_chunks, 1); %#ok<SFLD>
verifyEqual(tc, mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_groups", 1)).n_chunks, 12); %#ok<SFLD>
verifyEqual(tc, mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_groups", 5)).n_chunks, 3); %#ok<SFLD>
end

function testAutoSplitsOnlyInParallel(tc)
% Default (0, automatic): serial keeps one chunk per interval
d = tc.TestData;
R = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, struct("pct", 99.99));
verifyEqual(tc, R.n_chunks, 1);
end
