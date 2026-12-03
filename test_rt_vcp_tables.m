function tests = test_rt_vcp_tables
%Red team draft: pin every base table to the MetPy 1.7 decode of the cited
%Level II files (decoded independently, 2026-12-03), the AVSET 6.4
%boundary, and the mode count / uniqueness. Passes at da8c977; fails on
%mutants M1, M14 (table rates), M6 (6.4 limit), M13 (top-cut AVSET dupes).
tests = functiontests(localfunctions);
end
function testDecodedTables(tc)
D = struct();
D.v35  = {[0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 5.1 6.4], ["CS" "CD" "CS" "CD" "CS" "CD" "B" "B" "B" "B" "B" "B"], [4.966 14.458 4.966 14.458 5.471 14.458 15.491 17.754 16.930 18.073 18.073 18.073]};
D.v215 = {[0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 5.1 6.4 8 10 12 14 16.7 19.5], [repmat(["CS" "CD"],1,3) repmat("B",1,6) repmat("CDX",1,6)], [11.470 15.831 13.370 15.831 15.919 15.831 16.776 20.654 19.534 20.237 20.237 20.237 24.862 25.642 25.642 25.642 25.642 25.642]};
D.v12  = {[0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 5.1 6.4 8 10 12.5 15.6 19.5], [repmat(["CS" "CD"],1,3) repmat("B",1,6) repmat("CDX",1,5)], [21.149 24.994 21.149 24.994 23.027 24.994 25.719 25.939 26.741 27.598 27.664 27.620 28.400 28.806 28.488 28.488 28.488]};
D.v212 = {[0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 5.1 6.4 8 10 12.5 15.6 19.5], [repmat(["CS" "CD"],1,3) repmat("B",1,6) repmat("CDX",1,5)], [21.149 12.524 21.149 12.524 23.027 12.524 26.389 27.334 28.224 26.400 26.400 26.400 28.422 28.411 28.740 28.740 28.740]};
D.v112 = {[0.5 0.5 0.5 0.9 0.9 0.9 1.3 1.3 1.3 1.8 2.4 3.1 4.0 5.1 6.4 8 10 12.5 15.6 19.5], [repmat(["CS" "CD" "CD"],1,3) repmat("B",1,6) repmat("CDX",1,5)], [18.677 20.028 14.458 19.841 20.028 15.831 21.555 20.028 17.106 26.389 27.334 28.224 26.400 26.400 26.400 28.422 28.411 28.740 28.740 28.740]};
for v = [35 215 12 212 112]
  d = D.("v" + v); s = nexrad_vcp_rev1(v);
  verifyEqual(tc, s.tilt_deg, d{1}(:), "AbsTol", 1e-12, "VCP " + v + " el");
  verifyEqual(tc, s.cuts.waveform, d{2}(:), "VCP " + v + " waveform");
  verifyEqual(tc, s.rate_deg_s, d{3}(:), "AbsTol", 1e-12, "VCP " + v + " rate");
end
end
function testAvsetBoundary(tc)
verifyError(tc, @() nexrad_vcp_rev1(212, avset_top_deg=6.39), "radar_coupling:vcpAvset");
verifyEqual(tc, height(nexrad_vcp_rev1(212, avset_top_deg=6.4).cuts), 12);
end
function testModeCountAndUniqueScans(tc)
[s, n] = nexrad_mode_scans_rev1("all");
verifyEqual(tc, numel(n), 216); verifyEqual(tc, numel(unique(n)), 216);
k = strings(1, numel(s));
for i = 1:numel(s), c = s{i}.cuts; [u,~,ic] = unique(round(c.el_deg,6)); w = accumarray(ic, c.dur_s)/sum(c.dur_s); k(i) = strjoin(compose("%.6f:%.9f", [u w]), ";"); end
verifyEqual(tc, numel(unique(k)), 216, "two modes share a time-share vector");
[~, n74] = nexrad_mode_scans_rev1("lowest"); verifyEqual(tc, numel(n74), 74);
end
