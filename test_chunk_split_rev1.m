function tests = test_chunk_split_rev1
%TEST_CHUNK_SPLIT_REV1 Splitting the parallel work of mag_pair_cdf_rev1
%   into chunks of a set number of pairs (splitting a crowded group's pairs
%   across chunks) gives the same gains, bit for bit.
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
% Chunks of 1 pair split every group; 2 splits each 3-pair group 2 + 1;
% 7 packs two groups per chunk. Same gains bit for bit in every case.
d = tc.TestData;
o = struct("pct", [99 99.99], "el_round_deg", 0);
R0 = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_pairs", Inf)); %#ok<SFLD>
for m = [1 2 7]
    R = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_pairs", m)); %#ok<SFLD>
    verifyTrue(tc, isequaln(R0.pct, R.pct), sprintf("chunks of %d pairs changed the gains", m));
    verifyEqual(tc, R0.worst_mode, R.worst_mode);
end
end

function testChunkCounts(tc)
% One interval, 12 groups of 3 pairs (36 pairs). Chunk size in pairs:
% Inf -> 1 chunk; 1 -> 36; 2 -> each group 2 + 1, no packing past 2 -> 24;
% 5 -> one group per chunk (3 + 3 > 5) -> 12; 7 -> two groups (6) -> 6
d = tc.TestData;
o = struct("pct", 99.99);
% 6 -> two groups fill a chunk exactly (3 + 3 = 6) -> 6 (red team RT-02:
% "< m" packing would give 12).
for c = [Inf 1; 1 36; 2 24; 5 12; 6 6; 7 6]'
    R = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, setfield(o, "chunk_pairs", c(1))); %#ok<SFLD>
    verifyEqual(tc, R.n_chunks, c(2), sprintf("chunk_pairs %g", c(1)));
    % Every pair in exactly one chunk, none over the limit (red team RT-02:
    % overlapping pieces computed pairs twice).
    verifyEqual(tc, sum(R.chunk_sizes), numel(d.tx), sprintf("pairs covered, chunk_pairs %g", c(1)));
    verifyLessThanOrEqual(tc, max(R.chunk_sizes), c(1), sprintf("chunk size, chunk_pairs %g", c(1)));
end
end

function testAutoSplitsOnlyInParallel(tc)
% Default (0, automatic): serial keeps one chunk per interval
d = tc.TestData;
R = mag_pair_cdf_rev1(d.Tn, d.Tn, d.tx, d.rx, struct("pct", 99.99));
verifyEqual(tc, R.n_chunks, 1);
end
