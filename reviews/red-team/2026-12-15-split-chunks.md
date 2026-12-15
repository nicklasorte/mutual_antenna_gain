# Red team review: split-chunks

- **Date:** 2026-12-15
- **Target:** mutual_antenna_gain@f5aebed, `git diff 8febde0 f5aebed` (`mag_pair_cdf_rev1.m` options `chunk_pairs` and `bisect_fast`, `split_chunks`, `chunk_limit`, `finish_bisect` fast path; `test_chunk_split_rev1.m`, `test_bisect_fast_rev1.m`)
- **Reviewer:** independent agent (did not write the change; same model family as the drafter, so a human should also look at anything that leaves the repo)
- **Verdict:** ship
- **Prior review:** none

## Summary

The change does what it claims. Outputs matched 8febde0 bit for bit
(`isequaln` on percentiles, `isequal` on worst modes) in every case and
option combination run, serial and parallel, including inputs built to sit
within 1e-13 and 5e-11 of the threshold. The fast and original mode-pair
sums differed by at most 4.4e-16 on valid tables, so no decision can flip.
The only findings are test gaps: the tests don't exercise the 1e-10 band
guard or the "at most `chunk_pairs` pairs per chunk" bound, so a later edit
could break either without a test failing.

## Findings

### RT-01: The near-threshold band guard isn't tested (minor) — CONFIRMED

- **Location:** `mag_pair_cdf_rev1.m:478` (`at_or_below`, `v <= lim - band`)
  and `mag_pair_cdf_rev1.m:514` (`M(c) > lim + band`); tests
  `test_bisect_fast_rev1.m`.
- **Evidence:** Two mutants pass all 6 tests in `test_chunk_split_rev1` and
  `test_bisect_fast_rev1`:
  - M1, `v <= lim - band` changed to `v <= lim + band`.
  - M8, `if ~isempty(c) && M(c) > lim + band` changed to `if ~isempty(c)`.

  On inputs where `opts.pct` puts the threshold 5e-11 (in probability) below
  an envelope exceedance value (`pct = 100 - (exceed_pct - 5e-9)`, with
  `exceed_pct` from `return_curve`), the mutants change the results compared
  with 8febde0:
  - M1 changes 16 to 22 percentiles by 0.05 dB (one bin) and 15 to 21 worst
    modes per case.
  - M8 changes 2 worst modes per case.

  The real f5aebed code matched 8febde0 exactly on the same inputs, in all
  three cases (74-mode WSR-88D to itself, ASR-11 to 74-mode WSR-88D, and
  216-mode WSR-88D to itself).
- **Failure scenario:** Someone retunes `band` or rewrites the fast path. A
  sign or bound error near the threshold then shifts percentiles by one bin
  and changes worst modes, and the suite stays green. The 74-mode test never
  puts a mode-pair exceedance within the band. All 1,645 recorded
  bisection steps in that kind of case were decided outside the band.
- **Suggested fix:** Add a test that takes `exceed_pct` from a
  `return_curve` run and calls with `pct = 100 - (exceed_pct ± 5e-9)`. Check
  that `bisect_fast` true and false give `isequaln` results and that some
  steps used the fallback.
- **Failing test:** none committed. Mutants M1 and M8 are the demonstration.

### RT-02: The pairs-per-chunk bound isn't tested (minor) — CONFIRMED

- **Location:** `mag_pair_cdf_rev1.m:292` (piece slicing) and
  `mag_pair_cdf_rev1.m:300` (packing), `split_chunks`; test
  `test_chunk_split_rev1.m/testChunkCounts`.
- **Evidence:** Two mutants pass all 6 tests:
  - M4, `ip(s:min(s + m - 1, numel(ip)))` changed to
    `ip(s:min(s + m, numel(ip)))`. Pieces overlap and hold `m + 1` pairs, so
    pairs are computed twice.
  - M5, packing `tot + n(e + 1) <= m` changed to `< m`.

  `testChunkCounts` uses `chunk_pairs` 1, 2, 5, 7, and Inf on groups of
  3 pairs. None of these makes a packed total equal `m`, and none checks the
  pairs per chunk. Results stay correct under both mutants (each pair is still
  computed on its own), so only load balance and duplicate work are at risk.
- **Failure scenario:** A later edit oversizes chunks or computes pairs
  twice in a large parallel run. The run gets slower and the tests don't
  show it.
- **Suggested fix:** Add `chunk_pairs = 6` (expected 6 chunks) to
  `testChunkCounts`. Add a check that the chunks' pair lists cover
  `1:n_pair` exactly once and that each holds at most `chunk_pairs` pairs. For
  example, return the chunk sizes in a debug field, or test `split_chunks`
  through a small wrapper.
- **Failing test:** none committed. Mutants M4 and M5 are the demonstration.

## Checks run

| Check | Result |
|---|---|
| P1: test suite from a fresh `git archive` of f5aebed (MATLAB R2025b Update 4) | 20 of 21 test files run (272 tests): all passed (including 6/6 in the two new files). `test_scripts_rev1` not run (see Not run) |
| P1: `checkcode` on `mag_pair_cdf_rev1.m`, `test_bisect_fast_rev1.m`, `test_chunk_split_rev1.m` | 0 messages each |
| P2: `isequaln` (pct table) and `isequal` (worst_mode), 8febde0 vs f5aebed, serial | Identical in 4 cases × 6 option sets. Cases: 216 × 216 WSR-88D modes, 6 pairs; ASR-11 to 74-mode WSR-88D, 13 pairs (6 with one shared angle); the reverse direction; ASR-11 to ASR-11 (equal rotation rates), 10 pairs. Option sets: `bisect_fast` true/false × `chunk_pairs` 0, 1, 2, 3, Inf |
| P2: same, parallel (2-worker pool) | Identical: old parallel = old serial; new parallel with (`bisect_fast`, `chunk_pairs`) = (true, 0), (false, 1), (true, 2) = old serial, all 4 cases |
| P2/P3: near-threshold inputs (`pct` from the exceedance curve, threshold 1e-13 above, 5e-11 below, and 5e-11 above an exceedance value) | Identical to 8febde0 in all 3 cases × 3 shifts. 26 bisection steps fell inside the band and used the fallback |
| P3: largest fast vs original difference (instrumented copy, every bisection step) | Absolute 4.4e-16, relative 7.5e-15 on valid tables. 0 decision flips. Weights scaled by 1e3 to 1e8, or made to cancel (outside the table contract: weights aren't probabilities): absolute difference up to 3.75 at scale 1e8, relative 3.6e-15, 0 flips, outputs still identical. Because `opts.pct` must be in [0, 100), the threshold is at most 1; with nonnegative weights the error scales with the value, so the 1e-10 band holds for any table `gain_dist_table_rev1` makes |
| P4: mutation check, 8 mutants (each replacement asserted to match once, inside the intended function) | 3 of 8 caught. Caught: M3 (reshape order in `modes`), M6 (`mem_c{ic}{1}`), M7 (auto split when serial). Survived: M1, M8 (RT-01); M4, M5 (RT-02); M2 (`find(M(:) > lim + band)`). M2 also gave identical outputs on every near-threshold input built here, so it has no observed effect |
| P5: timing, 40 pairs, 216 × 216 modes, default percentiles, serial (shared machine) | 8febde0 19.6 s; f5aebed fast path 1.43 s (13.7x); f5aebed `bisect_fast=false` 21.8 s. Outputs identical. Consistent with "about 15x" |
| P-hygiene: diff and the 9 commit messages in scope, searched for private repo names, `FAA `, `key=`, `AIza`, GMF, user paths | None found |

## Not run

- `test_scripts_rev1.m`: it ran past the 120 s limit for one MATLAB call, so
  there is no result. It would show whether the report scripts still run
  with the new `R.n_chunks` and `R.bisect_fast` fields.
- Automatic `chunk_pairs` with a pool larger than 2 workers. Chunk counts
  depend on `NumWorkers`, but results don't (P2 shows chunk size has no
  effect on outputs).

## Refuted

1 candidate finding was dropped. An `ok = false` early return in 8febde0's
`finish_bisect` would have left `curve` unassigned. It's unreachable because
the bisection invariant guarantees a mode pair above the threshold one bin
lower. f5aebed sets `curve = []` first anyway.
