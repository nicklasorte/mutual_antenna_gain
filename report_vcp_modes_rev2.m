%REPORT_VCP_MODES_REV2 MAG change from the rev2 WSR-88D mode set and the low-cut fix.
%   Compares the worst-mode MAG envelope (ASR-11 -> WSR-88D, ROC pattern)
%   over two sets of WSR-88D scan modes:
%     rev1  the 216 modes used through Rev 18 (vcp_mode_cases_rev1)
%     rev2  rev1 plus Add MPDA, SPP cuts and the fastest Doppler rate,
%           without the VCP 12 Doppler-rate modes the radar cannot run,
%           with SAILS and MRLE placed by the ROC rule (red team RT-13,
%           RT-15, RT-16, RT-17, RT-21; 2026-12-03)
%   and, for a site with a 0.3 deg low cut, the rev1 set built with
%   low_el_mode "add" against "lowest" (RT-14).
%
%   Writes to out_dir (default docs/figures):
%     vcp_modes_rev2_compare.csv   envelope percentiles by pair, both sets
%     vcp_lowcut_compare.csv       the same for the low-cut modes
%     fig_vcp_modes_rev2_delta.png change in the 99.9% and 99.999% values
%
%   Settings (set in the workspace first to change): out_dir,
%   parallel_flag (default 1), el_grid (default -1:0.1:8).
%
%   DRAFT//PRE-DECISIONAL
%
%   See also vcp_mode_cases_rev1, nexrad_mode_scans_rev1,
%   gain_dist_table_rev1, mag_pair_cdf_rev1.

if ~exist("out_dir", "var"), out_dir = fullfile("docs", "figures"); end
if ~exist("parallel_flag", "var"), parallel_flag = 1; end
if ~exist("el_grid", "var"), el_grid = -1:0.1:8; end
pct = [99 99.9 99.99 99.999];

o = nexrad_asr11_mag_rev1(struct("seed", 1, "n_samples", 1e3, "duration_s", 60, "n_trials", 1));
tab = @(scans, names, nm) gain_dist_table_rev1(o.sys_nexrad.tx, scans, struct("name", nm, ...
    "mode_names", names, "el_grid_deg", el_grid, "parallel_flag", parallel_flag));
T_atc = gain_dist_table_rev1(o.sys_asr11.tx, o.sys_asr11.scan, struct("name", o.sys_asr11.name, ...
    "el_grid_deg", el_grid, "parallel_flag", parallel_flag));

% ---- Mode sets
t0 = tic;
[s1, n1] = nexrad_mode_scans_rev1("all");
[s2, n2] = nexrad_mode_scans_rev1("all", set="rev2");
T1 = tab(s1, n1, "WSR-88D rev1 modes");
T2 = tab(s2, n2, "WSR-88D rev2 modes");
fprintf("Tables: %d and %d modes, %.0f s\n", numel(n1), numel(n2), toc(t0));

% ---- Pairs: ATC takeoff angle x WSR-88D takeoff angle
[et, er] = ndgrid([0 1 2 4], el_grid(el_grid <= 8));
popt = struct("pct", pct, "parallel_flag", parallel_flag);
R1 = mag_pair_cdf_rev1(T_atc, T1, et(:), er(:), popt);
R2 = mag_pair_cdf_rev1(T_atc, T2, et(:), er(:), popt);
v = "p" + erase(string(pct), ".");
P1 = R1.pct{:, 3:2+numel(pct)};
P2 = R2.pct{:, 3:2+numel(pct)};
D = P2 - P1;
C = table(et(:), er(:), 'VariableNames', ["el_atc_deg", "el_nexrad_deg"]);
for k = 1:numel(pct)
    C.(v(k) + "_rev1_dBi") = P1(:, k);
    C.(v(k) + "_rev2_dBi") = P2(:, k);
    C.(v(k) + "_delta_dB") = D(:, k);
    C.(v(k) + "_worst_rev2") = R2.worst_mode(:, k);
end
writetable(C, fullfile(out_dir, "vcp_modes_rev2_compare.csv"));
fprintf("\nrev2 - rev1 envelope (dB), %d pairs:\n", height(C));
for k = 1:numel(pct)
    [mx, i] = max(D(:, k));
    fprintf("  %7.3f%%: max %+.2f dB at ATC %.1f / WSR-88D %.1f deg (%s), min %+.2f, median %+.2f\n", ...
        pct(k), mx, et(i), er(i), R2.worst_mode(i, k), min(D(:, k)), median(D(:, k)));
end

% ---- Low cut at 0.3 deg: "add" against "lowest" (rev1 modes)
[sa, na] = nexrad_mode_scans_rev1("all", low_el_deg=0.3, low_el_mode="add");
[sl, nl] = nexrad_mode_scans_rev1("all", low_el_deg=0.3, low_el_mode="lowest");
Ta = tab(sa, na, "WSR-88D rev1, low cut add");
Tl = tab(sl, nl, "WSR-88D rev1, low cut lowest");
[et2, er2] = ndgrid([0 1 2], el_grid(el_grid >= -1 & el_grid <= 3));
Ra = mag_pair_cdf_rev1(T_atc, Ta, et2(:), er2(:), popt);
Rl = mag_pair_cdf_rev1(T_atc, Tl, et2(:), er2(:), popt);
Pa = Ra.pct{:, 3:2+numel(pct)};
Pl = Rl.pct{:, 3:2+numel(pct)};
L = table(et2(:), er2(:), 'VariableNames', ["el_atc_deg", "el_nexrad_deg"]);
for k = 1:numel(pct)
    L.(v(k) + "_add_dBi") = Pa(:, k);
    L.(v(k) + "_lowest_dBi") = Pl(:, k);
    L.(v(k) + "_delta_dB") = Pl(:, k) - Pa(:, k);
end
writetable(L, fullfile(out_dir, "vcp_lowcut_compare.csv"));
fprintf("\nLow cut 0.3 deg, lowest - add (dB):\n");
for k = 1:numel(pct)
    d = Pl(:, k) - Pa(:, k);
    [mx, i] = max(d);
    fprintf("  %7.3f%%: max %+.2f dB at ATC %.1f / WSR-88D %.1f deg, min %+.2f\n", pct(k), mx, et2(i), er2(i), min(d));
end

% ---- Figure: change by WSR-88D takeoff angle
fh = figure("Visible", "off", "Units", "inches", "Position", [1 1 6.5 3.4], "Color", "w");
if ~isMATLABReleaseOlderThan("R2025a"), theme(fh, "light"); end
ax = axes(fh); hold(ax, "on");
cols = {[86 116 196]/255, [22 51 83]/255, [138 141 145]/255, [112 48 160]/255};
ea = [0 1 2 4];
for j = 1:numel(ea)
    m = et(:) == ea(j);
    plot(ax, er(m), D(m, 2), "-", "Color", cols{j}, "LineWidth", 1.2, ...
        "DisplayName", sprintf("99.9%%, ATC takeoff %.0f%s", ea(j), char(176)));
end
m = et(:) == 0;
plot(ax, er(m), D(m, 4), "--", "Color", cols{1}, "LineWidth", 1.0, "DisplayName", "99.999%, ATC takeoff 0" + char(176));
yline(ax, 0, ":", "Color", [0.5 0.5 0.5], "HandleVisibility", "off");
set(ax, "FontName", "Times New Roman", "FontSize", 8, "Box", "off", "TickDir", "out", "YGrid", "on");
xlabel(ax, "WSR-88D takeoff angle (degrees)");
ylabel(ax, "MAG change, rev2 minus rev1 modes (dB)");
legend(ax, "Location", "northeast", "Box", "off", "FontName", "Times New Roman", "FontSize", 8);
exportgraphics(fh, fullfile(out_dir, "fig_vcp_modes_rev2_delta.png"), "Resolution", 300);
close(fh);
