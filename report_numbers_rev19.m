%REPORT_NUMBERS_REV19 Tables and figures for methodology report revision 19.
%   Reruns the WSR-88D and ATC radar results of revision 18 (Sections 8
%   and 9, summary) with the WSR-88D mode set held to the NOAA VCP detail
%   sample set plus the Level II extras (vcp_mode_cases_rev1 set="rev4",
%   4,256 modes; docs/nexrad_vcp_update_plan_rev4.md). The revision 6
%   inputs are otherwise unchanged (ROC specification, ASR-11, exact CDF).
%   Writes to docs/figures (override with rev19_overrides.out_dir):
%
%     takeoff_worst_rev19.csv    per mode set (rev1, rev3, rev4) and case:
%                                envelope percentile at 0/0 and 0.5/0.5 deg
%                                and the largest over takeoff angles -1 to
%                                3 deg (0.05 deg grid), with where it occurs
%     takeoff_diag_rev19.csv     envelope at the same takeoff angle at both
%                                ends, ROC specification, ASR-11, rev1 and
%                                rev4 (Figure 16)
%     worst_modes_rev19.csv      rev4 mode that sets each envelope
%                                percentile and how many modes tie
%     noaa_case_rev19.csv        NOAA case over the takeoff surface, rev4,
%                                with a supplemental cut at 0.2 and -0.2 deg
%                                (low_el_mode "lowest")
%     ts_all_modes_rev19.csv     120 h time series, every rev4 mode, 0/0 and
%                                0.5/0.5 deg
%     ts_envelope_rev19.csv      largest of each time-series metric over the
%                                rev4 modes, and its value at the CDF-worst
%                                mode
%     seeds_summary_rev19.csv    run statistics over 20 seeds of ten 24 h
%                                trials, three drift models, the rev4
%                                CDF-worst and persistence-worst modes
%     worked_example_rev19.csv   CDF and time series at 0/0 and 0.5/0 deg,
%                                rev4 CDF-worst and persistence-worst modes
%     ref_levels_rev19.csv       reference levels at 0.5/0 deg, CDF-worst mode
%     timing_rev19.csv           table and sweep timings
%     fig16_vcp_rev19_takeoff.png
%
%   Set rev19_overrides (struct: out_dir, n_trials, duration_s, n_seeds,
%   drift_trials, drift_hours, grid_step, n_modes, parallel_flag, set)
%   before running for a small run.
%
%   DRAFT//PRE-DECISIONAL
%
%   See also report_numbers_rev8, report_vcp_modes_rev3, vcp_mode_cases_rev1.

if ~exist("rev19_overrides", "var"), rev19_overrides = struct(); end
here = fileparts(which("report_numbers_rev19"));
ov = struct("out_dir", fullfile(here, "docs", "figures"), "n_trials", 120, "duration_s", 3600, ...
    "n_seeds", 20, "drift_trials", 10, "drift_hours", 24, "grid_step", 0.05, "n_modes", Inf, ...
    "parallel_flag", 1, "set", "rev4");
f = fieldnames(rev19_overrides);
for i = 1:numel(f)
    ov.(f{i}) = rev19_overrides.(f{i});
end
out_dir = ov.out_dir;
if ~isfolder(out_dir), mkdir(out_dir); end
pct = [50 90 99 99.9 99.99 99.999];
tiny = struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1);
if ov.parallel_flag == 1 && isempty(gcp("nocreate"))
    parpool("Processes");
end
use_par = ~isempty(gcp("nocreate"));
t_all = tic;
TM = {};

% ---- Gain tables: six cases, three mode sets
cases = ["roc", "roc_m3", "roc_m6", "nssl", "roc_asr9", "noaa"];
copt = {struct(), struct("nexrad_sl_margin_dB", 3), struct("nexrad_sl_margin_dB", 6), ...
    struct("nexrad_pattern", "nssl_measured"), struct("atc_radar", "asr9"), struct("asr_remote_sl_dBi", 6.5)};
sets = unique(["rev1", "rev3", string(ov.set)], "stable");
g_el = -1:0.05:3;
SC = struct();
for s_ = sets
    [SC.(s_).scans, SC.(s_).names] = nexrad_mode_scans_rev1("all", set=s_);
end
sysn = cell(numel(cases), 1);
Ta = cell(numel(cases), 1);
for k = 1:numel(cases)
    s = nexrad_asr11_mag_rev1(merge(tiny, copt{k}));
    sysn{k} = s.sys_nexrad.tx;
    Ta{k} = gain_dist_table_rev1(s.sys_asr11.tx, s.sys_asr11.scan, struct("el_grid_deg", g_el));
end
tabn = @(k, s_) gain_dist_table_rev1(sysn{k}, SC.(s_).scans, struct("mode_names", SC.(s_).names, ...
    "el_grid_deg", g_el, "parallel_flag", double(use_par)));

% ---- A. Envelope over the takeoff surface, per set and case
e = (-1:ov.grid_step:3)';
[EN, EA] = ndgrid(e, e);
popt = struct("pct", pct, "parallel_flag", double(use_par));
WT = {};
DG = {};
Tn4 = cell(numel(cases), 1);
for s_ = sets
    for k = 1:numel(cases)
        if s_ == "rev3" && ~ismember(cases(k), ["roc", "roc_asr9"])
            continue                                % sheet-only set: the two main cases
        end
        t0 = tic;
        Tn = tabn(k, s_);
        TM(end + 1, :) = {sprintf("WSR-88D table, %s, %d modes, %d angles", s_, numel(SC.(s_).names), numel(g_el)), toc(t0)}; %#ok<SAGROW>
        if s_ == ov.set
            Tn4{k} = Tn;
        end
        t0 = tic;
        R = mag_pair_cdf_rev1(Ta{k}, Tn, EA(:), EN(:), popt);
        TM(end + 1, :) = {sprintf("Takeoff surface, %s, %s, %d pairs", s_, cases(k), numel(EA)), toc(t0)}; %#ok<SAGROW>
        P = R.pct{:, 3:2 + numel(pct)};
        z = P(EN(:) == 0 & EA(:) == 0, :);
        h = P(EN(:) == 0.5 & EA(:) == 0.5, :);
        for j = 1:numel(pct)
            [mx, im] = max(P(:, j));
            at = abs(P(:, j) - mx) < 0.01;
            WT(end + 1, :) = {s_, cases(k), numel(SC.(s_).names), pct(j), z(j), h(j), mx, ...
                min(EN(at)), max(EN(at)), min(EA(at)), max(EA(at)), nnz(at), ...
                extractAfter(R.worst_mode(im, j), " | ")}; %#ok<SAGROW>
        end
        if cases(k) == "roc"
            d = EN(:) == EA(:);
            DG = [DG; [repmat({s_}, nnz(d), 1), num2cell(EN(d)), num2cell(P(d, :))]]; %#ok<AGROW>
        end
    end
end
T_w = cell2table(WT, 'VariableNames', ["set", "case", "n_modes", "pct", "at_0_0_dBi", "at_05_05_dBi", ...
    "worst_dBi", "el_nexrad_min_deg", "el_nexrad_max_deg", "el_atc_min_deg", "el_atc_max_deg", ...
    "n_grid_nodes", "worst_mode_at_first_node"]);
writetable(T_w, fullfile(out_dir, "takeoff_worst_rev19.csv"));
T_dg = cell2table(DG, 'VariableNames', ["set", "el_deg", "p50", "p90", "p99", "p99_9", "p99_99", "p99_999"]);
writetable(T_dg, fullfile(out_dir, "takeoff_diag_rev19.csv"));

% ---- Worst modes, rev4
ang = [0 0; 0.5 0.5; 0.5 0];
WM = {};
for k = 1:numel(cases)
    R = mag_pair_cdf_rev1(Ta{k}, Tn4{k}, ang(:, 2), ang(:, 1), struct("pct", pct, "per_mode", true));
    for a = 1:size(ang, 1)
        for j = 1:numel(pct)
            qm = squeeze(R.mode_pct(a, :, j));
            env = R.pct{a, 2 + j};
            WM(end + 1, :) = {cases(k), ang(a, 1), ang(a, 2), pct(j), env, ...
                extractAfter(R.worst_mode(a, j), " | "), nnz(abs(qm - env) < 1e-9)}; %#ok<SAGROW>
        end
    end
end
T_wm = cell2table(WM, 'VariableNames', ["case", "el_nexrad_deg", "el_atc_deg", "pct", "env_dBi", ...
    "worst_mode", "n_modes_tied"]);
writetable(T_wm, fullfile(out_dir, "worst_modes_rev19.csv"));
m_cdf = T_wm.worst_mode(T_wm.case == "roc" & T_wm.el_nexrad_deg == 0.5 & T_wm.el_atc_deg == 0.5 & T_wm.pct == 99.9);
fprintf("CDF-worst mode (ROC, 0.5/0.5, 99.9%%): %s\n", m_cdf);

% ---- D. NOAA case with a supplemental cut ("lowest", red team RT-14)
ND = {};
for lc = [NaN 0.2 -0.2]
    for k = [1 6]
        if isnan(lc)
            Tn_r = Tn4{k};
            nm = cases(k);
        else
            [sc, nmm] = nexrad_mode_scans_rev1("all", set=ov.set, low_el_deg=lc, low_el_mode="lowest");
            Tn_r = gain_dist_table_rev1(sysn{k}, sc, struct("mode_names", nmm, "el_grid_deg", g_el, ...
                "parallel_flag", double(use_par)));
            nm = cases(k) + "_cut_" + lc;
        end
        R = mag_pair_cdf_rev1(Ta{k}, Tn_r, EA(:), EN(:), popt);
        P = [R.pct{:, 3:2 + numel(pct)}, R.pct.max_on_path_dBi];
        z = P(EN(:) == 0 & EA(:) == 0, :);
        [mx, im] = max(P, [], 1);
        ND(end + 1, :) = [{nm, "at_0_0"}, num2cell(z)]; %#ok<SAGROW>
        ND(end + 1, :) = [{nm, "largest"}, num2cell(mx)]; %#ok<SAGROW>
        ND(end + 1, :) = [{nm, "largest_at_el_nexrad"}, num2cell(reshape(EN(im), 1, []))]; %#ok<SAGROW>
        ND(end + 1, :) = [{nm, "largest_at_el_atc"}, num2cell(reshape(EA(im), 1, []))]; %#ok<SAGROW>
    end
end
writetable(cell2table(ND, 'VariableNames', ["case", "row", "p50", "p90", "p99", "p99_9", "p99_99", ...
    "p99_999", "max_on_path_dBi"]), fullfile(out_dir, "noaa_case_rev19.csv"));
clear Tn4 Tn Tn_r

% ---- B. Time series for every rev4 mode, ROC, ASR-11, 0/0 and 0.5/0.5
mc = vcp_mode_cases_rev1("all", set=ov.set);
mc = mc(2:end);
labs = cellfun(@(x) string(x.label), mc);
idxB = 1:numel(mc);
if isfinite(ov.n_modes)
    idxB = unique([1:ov.n_modes - 1, find(labs == m_cdf, 1)]);
end
n_m = numel(idxB);
thr = [40 45 50 55 60 65 70];
gx = (40:0.1:80)';
rowsB = cell(n_m, 1);
tsopt = struct("persist_thr_dBi", thr, "radial_thr_dBi", [50 60 70], "keep_scans", true);
nt = ov.n_trials;
ds = ov.duration_s;
t0 = tic;
if use_par
    parfor m = 1:n_m
        rowsB{m} = mode_ts(mc{idxB(m)}, tiny, nt, ds, tsopt, gx); %#ok<PFBNS>
    end
else
    for m = 1:n_m
        rowsB{m} = mode_ts(mc{idxB(m)}, tiny, nt, ds, tsopt, gx);
    end
end
TM(end + 1, :) = {sprintf("Time series, %d modes x 2 pairs, %g h each", n_m, nt*ds/3600), toc(t0)};
T_all = vertcat(rowsB{:});
writetable(T_all, fullfile(out_dir, "ts_all_modes_rev19.csv"));
metrics = ["vol_pct_50", "vol_pct_55", "vol_pct_60", "vol_pct_70", "rev_pct_60", "max_run_60_vols", ...
    "share_runs_ge2_60_pct", "cuts_hit_50_pct", "cuts_hit_60_pct", "cuts_hit_70_pct", "max_radials_60"];
EV = {};
for a = [0 0.5]
    Ta_ = T_all(T_all.el_deg == a, :);
    for q = metrics
        [mx, im] = max(Ta_.(q));
        EV(end + 1, :) = {a, q, mx, Ta_.mode(im), Ta_.(q)(Ta_.mode == m_cdf)}; %#ok<SAGROW>
    end
end
T_env = cell2table(EV, 'VariableNames', ["el_deg", "metric", "max_over_modes", "worst_mode", "at_cdf_worst_mode"]);
writetable(T_env, fullfile(out_dir, "ts_envelope_rev19.csv"));

% ---- C. Run lengths over seeds, CDF-worst and persistence-worst modes
m_vol = T_env.worst_mode(T_env.el_deg == 0.5 & T_env.metric == "vol_pct_60");
modesC = unique([m_vol, m_cdf], "stable");
models = ["per_trial", "random_walk", "random_walk"];
steps = [NaN 0.01 0.05];
[MM, DD, SS] = ndgrid(1:numel(modesC), 1:numel(models), 1:ov.n_seeds);
nC = numel(MM);
rowsC = cell(nC, 1);
dt_ = ov.drift_trials;
dh = ov.drift_hours;
if use_par
    parfor i = 1:nC
        rowsC{i} = seed_runs(mc{labs == modesC(MM(i))}, tiny, models(DD(i)), steps(DD(i)), ...
            20261200 + SS(i), dt_, dh); %#ok<PFBNS>
    end
else
    for i = 1:nC
        rowsC{i} = seed_runs(mc{labs == modesC(MM(i))}, tiny, models(DD(i)), steps(DD(i)), ...
            20261200 + SS(i), dt_, dh);
    end
end
T_seed = vertcat(rowsC{:});
writetable(T_seed, fullfile(out_dir, "seeds_runs_rev19.csv"));
step_key = T_seed.step_deg_s_per_rev;
step_key(isnan(step_key)) = 0;
G = findgroups(T_seed.mode, T_seed.drift_model, step_key, T_seed.el_deg, T_seed.threshold_dBi);
S = splitapply(@(md, dm, st, el, th, vp, med, p95, mxr, s2) {md(1), dm(1), st(1), el(1), th(1), numel(vp), ...
    min(vp), max(vp), prctile(med, 50), min(p95), max(p95), min(mxr), prctile(mxr, 50), max(mxr), ...
    min(s2), max(s2)}, T_seed.mode, T_seed.drift_model, T_seed.step_deg_s_per_rev, ...
    T_seed.el_deg, T_seed.threshold_dBi, T_seed.vol_pct, T_seed.median_run_vols, T_seed.p95_run_vols, ...
    T_seed.max_run_vols, T_seed.share_runs_ge2_pct, G);
writetable(cell2table(S, 'VariableNames', ["mode", "drift_model", "step_deg_s_per_rev", "el_deg", "threshold_dBi", ...
    "n_seeds", "vol_pct_min", "vol_pct_max", "median_run_median", "p95_run_min", "p95_run_max", ...
    "max_run_min", "max_run_median", "max_run_max", "share_ge2_min", "share_ge2_max"]), ...
    fullfile(out_dir, "seeds_summary_rev19.csv"));

% ---- E. Worked example (0/0 and 0.5/0 deg) and reference levels
EXR = {};
for a = [0 0.5]
    for m = modesC
        q = merge(merge(tiny, rmfield(mc{labs == m}, "label")), struct("el_nexrad_deg", a, "el_atc_deg", 0));
        w = nexrad_asr11_mag_rev1(q);
        lib = scan_event_library_rev1(w.scan_max.clock_spec, struct("seed", 20261105, ...
            "n_trials", ov.n_trials, "duration_s", ov.duration_s));
        Rt = mag_pair_timeseries_rev1(lib, w.sys_nexrad.tx, w.sys_asr11.tx, a, 0, tsopt);
        P = Rt.persistence_volume;
        H = Rt.radial_summary;
        rs = run_stats(Rt.nexrad_volume, 60);
        g = w.cdf.pct21.gain_dBi';
        EXR(end + 1, :) = {a, 0, m, w.scan_max.t_volume_s, g(3), g(4), g(5), g(6), w.ref_levels.mag_dBi(1), ...
            P.vol_pct(P.threshold_dBi == 60), P.vol_pct(P.threshold_dBi == 70), rs(4), rs(5), ...
            H.cuts_with_hit_pct(2), H.max_radials_per_cut(2)}; %#ok<SAGROW>
    end
end
writetable(cell2table(EXR, 'VariableNames', ["el_nexrad_deg", "el_atc_deg", "mode", "t_volume_s", "p99", ...
    "p99_9", "p99_99", "p99_999", "mbmb_on_path_dBi", "vol_pct_60", "vol_pct_70", "max_run_60_vols", ...
    "share_runs_ge2_60_pct", "cuts_hit_60_pct", "max_radials_60"]), fullfile(out_dir, "worked_example_rev19.csv"));
q = merge(merge(tiny, rmfield(mc{labs == m_cdf}, "label")), struct("el_nexrad_deg", 0.5, "el_atc_deg", 0, ...
    "ts_method", "events", "n_trials", ov.n_trials, "duration_s", ov.duration_s, "seed", 20261105));
w = nexrad_asr11_mag_rev1(q);
writetable(w.ref_levels, fullfile(out_dir, "ref_levels_rev19.csv"));

TM(end + 1, :) = {"All of report_numbers_rev19", toc(t_all)};
writetable(cell2table(TM, 'VariableNames', ["item", "seconds"]), fullfile(out_dir, "timing_rev19.csv"));
fid = fopen(fullfile(out_dir, "timing_rev19_machine.txt"), "w");
fprintf(fid, "%s; %s; computational threads %d; %s; parallel pool: %d\n", computer, version, ...
    maxNumCompThreads, string(datetime("now")), use_par);
fclose(fid);

% ---- Figure 16: envelope against takeoff angle, rev1 and rev4
fh = figure("Visible", "off", "Units", "inches", "Position", [1 1 6.5 3.0], "Color", "w");
if ~isMATLABReleaseOlderThan("R2025a"), theme(fh, "light"); end
tl = tiledlayout(fh, 1, 2, "TileSpacing", "compact", "Padding", "compact");
vv = ["p99_9", "p99_999"];
ttl = ["99.9%", "99.999%"];
for j = 1:2
    ax = nexttile(tl); hold(ax, "on");
    a1 = T_dg(T_dg.set == "rev1", :);
    a4 = T_dg(T_dg.set == ov.set, :);
    plot(ax, a1.el_deg, a1.(vv(j)), "-", "Color", [138 141 145]/255, "LineWidth", 1.2, "DisplayName", "216 modes (revision 18)");
    plot(ax, a4.el_deg, a4.(vv(j)), "-", "Color", [86 116 196]/255, "LineWidth", 1.4, ...
        "DisplayName", sprintf("%s modes (NOAA sheet and extras)", string(compose("%d", numel(SC.(ov.set).names)))));
    set(ax, "FontName", "Times New Roman", "FontSize", 8, "Box", "off", "TickDir", "out", "YGrid", "on");
    xlabel(ax, "Takeoff angle at both ends (degrees)");
    ylabel(ax, "MAG (dBi)");
    title(ax, ttl(j), "FontWeight", "normal");
    if j == 1
        legend(ax, "Location", "south", "Box", "off", "FontSize", 8);
    end
end
exportgraphics(fh, fullfile(out_dir, "fig16_vcp_rev19_takeoff.png"), "Resolution", 300);
close(fh);

% =========================================================================
function o = merge(a, b)
o = a;
f = fieldnames(b);
for i = 1:numel(f)
    o.(f{i}) = b.(f{i});
end
end

function row = mode_ts(mcase, tiny, nt, ds, tsopt, ~)
% 120 h time series of one scan mode at 0/0 and 0.5/0.5 deg.
lab = string(mcase.label);
w = nexrad_asr11_mag_rev1(merge(tiny, rmfield(mcase, "label")));
lib = scan_event_library_rev1(w.scan_max.clock_spec, struct("seed", 20261105, "n_trials", nt, "duration_s", ds));
R = mag_pair_timeseries_rev1(lib, w.sys_nexrad.tx, w.sys_asr11.tx, [0; 0.5], [0; 0.5], tsopt);
rows = cell(2, 1);
for a = 1:2
    P = R(a).persistence_volume;
    PR = R(a).persistence;
    H = R(a).radial_summary;
    rs = run_stats(R(a).nexrad_volume, 60);
    pv = @(t) P.vol_pct(P.threshold_dBi == t);
    rows{a} = table(lab, R(a).el_n_deg, w.scan_max.t_volume_s, pv(50), pv(55), pv(60), pv(70), ...
        PR.rev_pct(PR.threshold_dBi == 60), P.max_run_vols(P.threshold_dBi == 60), ...
        P.censored_runs(P.threshold_dBi == 60), rs(2), rs(5), ...
        H.cuts_with_hit_pct(1), H.cuts_with_hit_pct(2), H.cuts_with_hit_pct(3), H.max_radials_per_cut(2), ...
        'VariableNames', ["mode", "el_deg", "t_volume_s", "vol_pct_50", "vol_pct_55", "vol_pct_60", "vol_pct_70", ...
        "rev_pct_60", "max_run_60_vols", "censored_runs_60", "p95_run_60_vols", "share_runs_ge2_60_pct", ...
        "cuts_hit_50_pct", "cuts_hit_60_pct", "cuts_hit_70_pct", "max_radials_60"]);
end
row = vertcat(rows{:});
end

function T = seed_runs(mcase, tiny, model, step, seed, n_tr, hours)
% Run statistics of one seed of n_tr trials of `hours` each.
lab = string(mcase.label);
w = nexrad_asr11_mag_rev1(merge(tiny, rmfield(mcase, "label")));
spec = w.scan_max.clock_spec;
spec.jitter_mode = model;
if model == "random_walk"
    spec.drift_step_a = step;
end
lib = scan_event_library_rev1(spec, struct("seed", seed, "n_trials", n_tr, "duration_s", 3600*hours));
R = mag_pair_timeseries_rev1(lib, w.sys_nexrad.tx, w.sys_asr11.tx, [0; 0.5], [0; 0.5], ...
    struct("persist_thr_dBi", [60 70], "radial_thr_dBi", 60, "keep_scans", true));
rows = {};
for a = 1:2
    for th = [60 70]
        rs = run_stats(R(a).nexrad_volume, th);
        V = R(a).nexrad_volume(R(a).nexrad_volume.complete, :);
        rows(end + 1, :) = {lab, model, step, seed, R(a).el_n_deg, th, 100*mean(V.max_g21_dBi >= th), ...
            rs(1), rs(2), rs(3), rs(4), rs(5)}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', ["mode", "drift_model", "step_deg_s_per_rev", "seed", "el_deg", ...
    "threshold_dBi", "vol_pct", "median_run_vols", "p95_run_vols", "n_runs", "max_run_vols", "share_runs_ge2_pct"]);
end

function s = run_stats(Vt, thr)
% [median run, 95th-percentile run, n runs, longest run, share of high
% volumes in runs of 2 or more (%)] of consecutive complete volumes
% reaching thr, per trial.
V = Vt(Vt.complete, :);
len = [];
for j = unique(V.trial)'
    hit = V.max_g21_dBi(V.trial == j) >= thr;
    d = diff([0; hit(:); 0]);
    len = [len; find(d == -1) - find(d == 1)]; %#ok<AGROW>
end
if isempty(len)
    s = [NaN NaN 0 0 0];
    return
end
s = [median(len), prctile(len, 95), numel(len), max(len), 100*sum(len(len >= 2))/sum(len)];
end
