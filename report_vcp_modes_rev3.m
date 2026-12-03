%REPORT_VCP_MODES_REV3 MAG change from holding the WSR-88D modes to the NOAA VCP sheet.
%   Compares the worst-mode MAG envelope (ASR-11 -> WSR-88D, ROC pattern)
%   over three sets of WSR-88D scan modes (vcp_mode_cases_rev1):
%     rev1  the 216 modes used through Rev 18 (Level II tables)
%     rev2  rev1 plus Add MPDA, SPP cuts and the fastest Doppler rate,
%           SAILS and MRLE by the ROC rule (Level II tables)
%     rev3  the rev2 options on the NOAA VCP detail sample set's tables
%           (table_source "noaa_sheet": VCPs 34, 35, 212, 215 to 6.4 deg)
%     rev4  rev3 plus the Level II extras: every decoded Doppler rate and
%           the Level II batch and SPP tables of the sheet VCPs
%
%   Writes to out_dir (default docs/figures):
%     vcp_modes_rev3_compare.csv   envelope percentiles by pair, all sets
%                                  (rev3 and rev4 differences included)
%     fig_vcp_modes_rev3_delta.png rev3 minus rev2 and minus rev1, 99.9%
%                                  and 99.999%
%
%   Settings (set in the workspace first to change): out_dir,
%   parallel_flag (default 1), el_grid (default -1:0.1:8).
%
%   DRAFT//PRE-DECISIONAL
%
%   See also report_vcp_modes_rev2, vcp_mode_cases_rev1, nexrad_vcp_rev1.

if ~exist("out_dir", "var"), out_dir = fullfile("docs", "figures"); end
if ~exist("parallel_flag", "var"), parallel_flag = 1; end
if ~exist("el_grid", "var"), el_grid = -1:0.1:8; end
pct = [99 99.9 99.99 99.999];

o = nexrad_asr11_mag_rev1(struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1));
tab = @(scans, names, nm) gain_dist_table_rev1(o.sys_nexrad.tx, scans, struct("name", nm, ...
    "mode_names", names, "el_grid_deg", el_grid, "parallel_flag", parallel_flag));
T_atc = gain_dist_table_rev1(o.sys_asr11.tx, o.sys_asr11.scan, struct("name", o.sys_asr11.name, ...
    "el_grid_deg", el_grid, "parallel_flag", parallel_flag));

sets = ["rev1" "rev2" "rev3" "rev4"];
[et, er] = ndgrid([0 1 2 4], el_grid(el_grid <= 8));
popt = struct("pct", pct, "parallel_flag", parallel_flag);
v = "p" + erase(string(pct), ".");
C = table(et(:), er(:), 'VariableNames', ["el_atc_deg", "el_nexrad_deg"]);
P = cell(1, 4);
W = cell(1, 4);
for j = 1:4
    t0 = tic;
    [s, n] = nexrad_mode_scans_rev1("all", set=sets(j));
    T = tab(s, n, "WSR-88D " + sets(j) + " modes");
    R = mag_pair_cdf_rev1(T_atc, T, et(:), er(:), popt);
    P{j} = R.pct{:, 3:2+numel(pct)};
    W{j} = R.worst_mode;
    fprintf("%s: %d modes, %.0f s\n", sets(j), numel(n), toc(t0));
end
for k = 1:numel(pct)
    for j = 1:4
        C.(v(k) + "_" + sets(j) + "_dBi") = P{j}(:, k);
    end
    C.(v(k) + "_rev4_minus_rev3_dB") = P{4}(:, k) - P{3}(:, k);
    C.(v(k) + "_worst_rev4") = W{4}(:, k);
    C.(v(k) + "_rev3_minus_rev2_dB") = P{3}(:, k) - P{2}(:, k);
    C.(v(k) + "_rev3_minus_rev1_dB") = P{3}(:, k) - P{1}(:, k);
    C.(v(k) + "_worst_rev3") = W{3}(:, k);
end
writetable(C, fullfile(out_dir, "vcp_modes_rev3_compare.csv"));
for ab = [3 2; 3 1; 4 3; 4 2]'
    a = ab(1);  b = ab(2);
    D = P{a} - P{b};
    fprintf("\n%s - %s envelope (dB), %d pairs:\n", sets(a), sets(b), height(C));
    for k = 1:numel(pct)
        [mx, i] = max(D(:, k));
        [mn, i2] = min(D(:, k));
        fprintf("  %7.3f%%: max %+.2f at ATC %.1f / WSR-88D %.1f (%s); min %+.2f at ATC %.1f / WSR-88D %.1f (%s)\n", ...
            pct(k), mx, et(i), er(i), W{a}(i, k), mn, et(i2), er(i2), W{b}(i2, k));
    end
end

% ---- Figure: change by WSR-88D takeoff angle, ATC takeoff 0 deg
fh = figure("Visible", "off", "Units", "inches", "Position", [1 1 6.5 3.4], "Color", "w");
if ~isMATLABReleaseOlderThan("R2025a"), theme(fh, "light"); end
ax = axes(fh); hold(ax, "on");
m = et(:) == 0;
plot(ax, er(m), P{3}(m, 2) - P{2}(m, 2), "-", "Color", [86 116 196]/255, "LineWidth", 1.2, ...
    "DisplayName", "99.9%, sheet minus rev2");
plot(ax, er(m), P{3}(m, 4) - P{2}(m, 4), "--", "Color", [86 116 196]/255, "LineWidth", 1.0, ...
    "DisplayName", "99.999%, sheet minus rev2");
plot(ax, er(m), P{4}(m, 2) - P{3}(m, 2), "-", "Color", [112 48 160]/255, "LineWidth", 1.2, ...
    "DisplayName", "99.9%, sheet plus extras minus sheet");
plot(ax, er(m), P{4}(m, 4) - P{3}(m, 4), "--", "Color", [112 48 160]/255, "LineWidth", 1.0, ...
    "DisplayName", "99.999%, sheet plus extras minus sheet");
plot(ax, er(m), P{3}(m, 2) - P{1}(m, 2), "-", "Color", [138 141 145]/255, "LineWidth", 1.2, ...
    "DisplayName", "99.9%, sheet minus rev1");
plot(ax, er(m), P{3}(m, 4) - P{1}(m, 4), "--", "Color", [138 141 145]/255, "LineWidth", 1.0, ...
    "DisplayName", "99.999%, sheet minus rev1");
yline(ax, 0, ":", "Color", [0.5 0.5 0.5], "HandleVisibility", "off");
set(ax, "FontName", "Times New Roman", "FontSize", 8, "Box", "off", "TickDir", "out", "YGrid", "on");
xlabel(ax, "WSR-88D takeoff angle (degrees), ATC radar takeoff 0" + char(176));
ylabel(ax, "MAG change (dB)");
legend(ax, "Location", "northeast", "Box", "off", "FontName", "Times New Roman", "FontSize", 8);
exportgraphics(fh, fullfile(out_dir, "fig_vcp_modes_rev3_delta.png"), "Resolution", 300);
close(fh);
