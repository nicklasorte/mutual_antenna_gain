function scan = nexrad_vcp_rev1(vcp, opts)
%NEXRAD_VCP_REV1 WSR-88D volume coverage pattern as a mech_rotating scan.
%   scan = nexrad_vcp_rev1(vcp) returns the scan struct of a WSR-88D
%   (NEXRAD) volume coverage pattern for radar_mutual_gain_cdf_rev1. Each
%   elevation cut is one step of a mech_rotating volume scan: one full
%   revolution at the cut's azimuth rate and elevation.
%
%   scan = nexrad_vcp_rev1(vcp, Name=Value) adds the volume-scan options.
%
%   vcp  12, 31, 32, 34, 35, 112, 212 or 215: every WSR-88D VCP found in
%        operational Level II data from 2024 to 2026 (VCP numbers read from
%        the files of all WSR-88D sites on six dates). Precipitation
%        and convective VCPs: 12, 112, 212, 215 (ROC VCP Info Sheet, February
%        2026). Clear-air VCPs: 31, 32, 34, 35 (NEXRAD Technical Information,
%        Build 23, lists 31, 34 and 35; VCP 32 is in current data but not in
%        that table). VCPs 80 and 90 in the same archive belong to the FAA
%        Terminal Doppler Weather Radar (C band, T-prefixed sites), not the
%        WSR-88D. Legacy VCPs 11, 21, 121, 211 and 221 did not appear in the
%        survey.
%
%   References:
%     [ROC_VCP_SHEET] NOAA ROC, "Convective VCP Decision Matrix" (VCP Info
%       Sheet), Feb 2026: VCPs in use, SAILS/MRLE/AVSET/MPDA definitions,
%       volume times.
%       https://www.roc.noaa.gov/public-documents/operations-branch/VCP_Info_Sheet.pdf
%     [ROC_TECH] NOAA ROC, "NEXRAD Technical Information": cuts per VCP,
%       elevation range, SAILS/MRLE/AVSET limits, pedestal limit 36 deg/s.
%       https://roc.noaa.gov/public-documents/wsr88d/NEXRAD-Technical-Information.pdf
%     [ROC_VCP112] NOAA ROC, "Theory and Concept of Operations for VCP 112,"
%       19 Mar 2019: Table 1 cut list, Table 3 volume times.
%       https://roc.noaa.gov/WSR88D/PublicDocs/NewTechnology/Theory_ConOps_VCP112.pdf
%     [ROC_VCP_PARADIGM] NOAA ROC, "New VCP Paradigm," Oct 2015: VCP 35
%       cut table (Figure 1).
%       https://www.weather.gov/media/roc/NewScience/New_VCP_Paradigm_Public_Oct_2015.pdf
%     [LEVEL2_AWS] NOAA NEXRAD Level II archive (s3://unidata-nexrad-level2):
%       https://www.ncei.noaa.gov/products/radar/next-generation-weather-radar
%       https://unidata-nexrad-level2.s3.amazonaws.com/2026/11/04/KDIX/KDIX20261104_154008_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/01/09/KDIX/KDIX20240109_195311_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/05/07/KLOT/KLOT20240507_171514_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/05/28/KFWS/KFWS20240528_000104_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/10/09/KTBW/KTBW20241009_035113_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/04/26/KOAX/KOAX20240426_150526_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/07/08/KHGX/KHGX20240708_013308_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2025/02/16/KLWX/KLWX20250216_045233_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2025/01/21/KBLX/KBLX20250121_150258_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2026/01/25/KFTG/KFTG20260125_150512_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/01/13/KFCX/KFCX20240113_120111_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/01/13/KVBX/KVBX20240113_120454_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2024/01/13/KVTX/KVTX20240113_120525_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2025/01/21/KCAE/KCAE20250121_150523_V06
%       https://unidata-nexrad-level2.s3.amazonaws.com/2026/01/25/KAMA/KAMA20260125_150301_V06
%     [METPY] Unidata MetPy 1.7, metpy.io.Level2File (VCP message decoder).
%       https://unidata.github.io/MetPy/
%
%   Name-value options:
%     sails          SAILS supplemental 0.5 deg scans inserted in the volume
%                    (default 0). Maximum per VCP (ROC): 34, 35, 112, 215: 1;
%                    12, 212: 3; 31, 32: none. No decoded VCP 34 file had
%                    SAILS, so its insert position follows the rule below.
%     mrle           MRLE: rescan the lowest 2, 3 or 4 elevations midway
%                    through the volume (default 0). VCPs 12, 212, 215.
%                    Cannot be used with SAILS.
%     avset_top_deg  AVSET termination elevation (default Inf, off). AVSET
%                    ends the volume after the cut at this elevation when no
%                    significant echoes lie above it; 6.4 deg is the lowest
%                    termination angle. VCPs 12, 112, 212, 215.
%     cd_rate_deg_s  azimuth rate of the Doppler cuts of the 0.5-1.3 deg
%                    split cuts (default: the decoded value in the table).
%                    It follows the site's Doppler PRF; decoded values are
%                    12.524, 14.458, 15.831 and 17.106 deg/s. VCPs 12, 35,
%                    212, 215 only.
%     low_el_deg     site lowest elevation below 0.5 deg (default [],
%                    none). Public NWS material lists sites with a
%                    supplemental low cut at -0.2 to +0.4 deg (WDTD
%                    "Supplemental Low Elevation Angles"; NWS SCN 24-09,
%                    26-20). Allowed range -1 to 0.49 deg.
%     low_el_mode    "add" (default): one more elevation group at
%                    low_el_deg, a copy of the lowest group's cuts (same
%                    waveforms and rates), at the start of the volume |
%                    "replace": the lowest group's cuts (and their SAILS
%                    or MRLE rescans) move to low_el_deg | "lowest": one
%                    more elevation group at low_el_deg at the start of
%                    the volume, the 0.5 deg group kept, and the low cut
%                    is the lowest elevation for SAILS and MRLE (SAILS
%                    rescans the low cut; MRLE counts groups from it).
%                    "lowest" is what decoded Level II files show at
%                    low-cut sites (KPAH, 0.3 deg: SAILSx3 and MRLEx4,
%                    2024-05-26) and what ROC states (SAILS rescans
%                    "whatever the lowest elevation is for the particular
%                    site"); red team RT-14 (2026-12-03) found "add"
%                    1.5 dB low at the 99.9th percentile on a 0 deg path.
%                    "add" stays the default so existing results
%                    reproduce.
%     insert_rule    where SAILS and MRLE rescans go:
%                    "time_rev1" (default): the elevation-group boundary
%                    nearest k/(n+1) of the base volume time (the rule
%                    used through December 2026) | "roc": the rule in the
%                    ROC SAILS Description Document (Jan 2013), Section
%                    3.e, extended to n rescans at equal spacing (VCP
%                    Info Sheet: "equally spaced intervals"): each cut
%                    lasts floor(360/rate + 0.5) s; the volume is the
%                    previous volume (cut at prev_avset_top_deg) plus n
%                    rescan groups, total T; rescan k goes after the
%                    elevation whose running time, counting the k-1
%                    rescans before it, is nearest k*T/(n+1). MRLE uses
%                    the same rule with its rescan group. Red team RT-13
%                    (2026-12-03): "roc" matches the four sample-set
%                    pages, 435 of 435 decoded VCP 34 and 35 SAILS
%                    volumes, and the decoded VCP 212 SAILS and MRLE
%                    sequences given the previous volume's termination;
%                    "time_rev1" matches 16 of 435.
%     prev_avset_top_deg  termination of the previous volume, which the
%                    "roc" rule uses to place rescans (default: the same as
%                    avset_top_deg, the steady state). If the rescans it
%                    places do not all fit before this volume's last
%                    elevation group, they are placed again with this
%                    volume's termination (ROC Section 3.e.ii).
%     mpda           Add MPDA (VCP Info Sheet "D+"): the lowest 1 or 2
%                    elevations get two Doppler cuts, run after the
%                    surveillance cut (default 0). VCPs 212 and 215; works
%                    with SAILS, MRLE and AVSET. SAILS and MRLE repeat the
%                    whole group. With a "lowest" low cut, the low cut is
%                    the first MPDA elevation (KBUF 2025-06-05).
%     mpda_cd_deg_s  rates of the two MPDA Doppler cuts (default
%                    [20.028 14.458] deg/s, decoded at KNQA 2025-02-16
%                    (VCP 212) and KMLB 2025-10-20 (VCP 215)).
%     waveform_set   "batch" (default): the 1.8-6.4 deg cuts use the batch
%                    waveform, as decoded | "spp": staggered pulse pair
%                    (SPP) cuts, which some sites run from 2026 (15
%                    operational sites by 2026-12-02; red team RT-16).
%                    Every SPP cut is slower than its batch cut. VCPs 35,
%                    212 and 215; tables decoded from KFSX 2026-01-25
%                    15:07Z (VCP 35), KCXX 2026-05-06 22:00Z (VCP 212) and
%                    KCXX 2026-06-18 01:00Z (VCP 215).
%     table_source   "level2" (default): the decoded Level II tables below |
%                    "noaa_sheet": the NOAA WSR-88D VCP detail sample set
%                    [NOAA_SHEET] for the VCPs it covers: VCP 34 (page 1),
%                    35 (page 2), 212 (page 3) and 215 up to 6.4 deg (page
%                    5, printed as VCP 212; its CS rates, pulse counts,
%                    SAILSx1 and 6.4 deg AVSET stop match VCP 215). Rates
%                    and waveforms are the sheet's (STP is SPP; CD/WO is
%                    CDX; BATCH is B). VCP 215 above 6.4 deg and VCPs 12,
%                    31, 32 and 112 keep the Level II tables;
%                    scan.table_source says which ("noaa_sheet",
%                    "noaa_sheet+level2" or "level2"). The sheet fixes the
%                    waveforms, so waveform_set="spp" is an error with it.
%                    With insert_rule="roc", the sheet's rates reproduce
%                    every printed SAILS sequence, scan time, SAILS update
%                    time and total (test_vcp_noaa_sheet_rev1).
%
%   [NOAA_SHEET] NOAA, "NEXRAD WSR-88D VCP Detail" sample set (five pages:
%     PRF sets A, C, E and SPRT; VCP 34; VCP 35; VCP 212; VCP 212/215),
%     supplied by NOAA, December 2026. Transcribed to
%     data/noaa_vcp_sheet_rev1.csv (cuts), data/noaa_vcp_sheet_meta_rev1.csv
%     (SAILS update times, totals, notes) and data/noaa_vcp_sheet_prf_rev1.csv.
%
%   Source of the cut tables: VCP messages (Message Type 5) in operational
%   Level II files (NOAA NEXRAD Level II on AWS, unidata-nexrad-level2),
%   decoded with MetPy 1.7 Level2File:
%     VCP 35   KDIX 2026-11-04 15:40Z
%     VCP 215  KDIX 2024-01-09 19:53Z
%     VCP 212  KLOT 2024-05-07 17:15Z (SAILSx1 removed for the base table)
%     VCP 12   KFWS 2024-05-28 00:01Z
%     VCP 112  KTBW 2024-10-09 03:51Z (SAILSx1 removed for the base table)
%     VCP 31   KBLX 2025-01-21 15:02Z; same at KFTG 2026-01-25 (long pulse)
%     VCP 32   KFCX 2024-01-13 12:01Z; same at KVBX and KVTX (short pulse)
%     VCP 34   KCAE 2025-01-21 15:05Z; same at KAMA 2026-01-25 (long pulse)
%   KOAX, KHGX and KLWX files give the same cuts and rates except the
%   split-cut Doppler rate (cd_rate_deg_s). Pulse width changes the
%   transmitted waveform, not the antenna pattern or the scan, so it does not
%   change the MAG. Elevations are the nominal
%   angles; the files store them quantized (0.5 deg is 0.4834 deg).
%
%   Volume time is the sum of 360/rate over the cuts. Elevation
%   transitions are not modeled; the VCP 112 Theory and ConOps (2019)
%   Table 3 gives 322 s for the 20-cut volume against 320 s here.
%
%   SAILS and MRLE inserts: see insert_rule. The default "time_rev1" rule
%   reproduces the decoded VCP 212 SAILSx1 sequences (KLOT, KOAX, KHGX)
%   only when AVSET is ignored, and misplaces VCP 34 and 35 rescans (after
%   0.9 deg instead of 1.3 deg). Insert position does not change any time
%   share, so it does not change MAG percentiles or envelopes, except where
%   it decides which cuts AVSET removes. It changes time-ordered results
%   (time series, scan clock, alignment).
%
%   [ROC_SAILS] NOAA ROC, "Supplemental Adaptive Intra-Volume Low-Level
%     Scan (SAILS) Description Document," Jan 2013, Section 3.e.
%     https://www.weather.gov/media/roc/NewScience/Supplemental_Adaptive_Intra_Volume_Low_Level_Scan_Description_Document_Final.pdf
%
%   scan fields:
%     .type           "mech_rotating"
%     .rate_deg_s     per-cut azimuth rate (deg/s, clockwise)
%     .tilt_deg       per-cut elevation (deg)
%     .n_rev          ones
%     .vcp            VCP number
%     .use            ROC use of the VCP
%     .pulse_width    "short" | "long"
%     .limits         struct: sails (most rescans), mrle, avset, cd_rate
%     .source_file    Level II file or sheet page the table came from
%     .table_source   "level2" | "noaa_sheet" | "noaa_sheet+level2"
%     .cuts           table: cut, el_deg, waveform, rate_deg_s, dur_s, kind
%                     ("base" | "sails" | "mrle" | "low_el")
%     .volume_s       volume time (s)
%     .options        options used
%
%   Waveforms: CS contiguous surveillance, CD contiguous Doppler with
%   range-ambiguity resolution (SZ-2), B batch, CDX contiguous Doppler
%   without ambiguity resolution, SPP staggered pulse pair.
%
%   Example:
%     scan = nexrad_vcp_rev1(212, sails=1);
%     sys = struct("tx", struct("type","f1245","g_max_dBi",46), "scan", scan);
%
%   See also radar_mutual_gain_cdf_rev1.

arguments
    vcp (1,1) double
    opts.sails (1,1) double {mustBeInteger, mustBeNonnegative} = 0
    opts.mrle (1,1) double {mustBeInteger, mustBeNonnegative} = 0
    opts.avset_top_deg (1,1) double = Inf
    opts.cd_rate_deg_s double = []
    opts.low_el_deg double = []
    opts.low_el_mode (1,1) string {mustBeMember(opts.low_el_mode, ["add", "replace", "lowest"])} = "add"
    opts.insert_rule (1,1) string {mustBeMember(opts.insert_rule, ["time_rev1", "roc"])} = "time_rev1"
    opts.prev_avset_top_deg double = []
    opts.mpda (1,1) double {mustBeMember(opts.mpda, [0 1 2])} = 0
    opts.mpda_cd_deg_s (1,2) double {mustBePositive, mustBeLessThanOrEqual(opts.mpda_cd_deg_s, 36)} = [20.028 14.458]
    opts.waveform_set (1,1) string {mustBeMember(opts.waveform_set, ["batch", "spp"])} = "batch"
    opts.table_source (1,1) string {mustBeMember(opts.table_source, ["level2", "noaa_sheet"])} = "level2"
end
if isnan(opts.avset_top_deg) || opts.avset_top_deg == -Inf
    error("radar_coupling:vcpAvset", "avset_top_deg must be a number or Inf (got %g).", opts.avset_top_deg);
end
if ~isempty(opts.prev_avset_top_deg) && (~isscalar(opts.prev_avset_top_deg) || isnan(opts.prev_avset_top_deg) ...
        || opts.prev_avset_top_deg < 6.4)
    error("radar_coupling:vcpAvset", "prev_avset_top_deg must be a scalar at or above 6.4 deg, or Inf.");
end
if ~isempty(opts.prev_avset_top_deg) && opts.insert_rule ~= "roc"
    error("radar_coupling:vcpPrevAvset", "prev_avset_top_deg is used only with insert_rule=""roc"".");
end

if opts.table_source == "noaa_sheet" && opts.waveform_set == "spp"
    error("radar_coupling:vcpSheet", "The NOAA sheet sets the waveforms; waveform_set=""spp"" applies to the Level II tables only.");
end
[cuts, lim] = vcp_table(vcp, opts.waveform_set, opts.table_source);
if opts.mpda > 0 && ~lim.mpda
    error("radar_coupling:vcpMpda", "Add MPDA is defined for VCPs 212 and 215 only (got VCP %d).", vcp);
end

% ---- Options checks: fail loudly on combinations the RDA does not run.
if opts.sails > lim.sails
    error("radar_coupling:vcpSails", "VCP %d supports at most SAILSx%d (got %d).", vcp, lim.sails, opts.sails);
end
if opts.mrle ~= 0
    if ~lim.mrle
        error("radar_coupling:vcpMrle", "VCP %d does not support MRLE.", vcp);
    end
    if ~ismember(opts.mrle, [2 3 4])
        error("radar_coupling:vcpMrle", "mrle must be 0, 2, 3 or 4 (got %d).", opts.mrle);
    end
    if opts.sails > 0
        error("radar_coupling:vcpSailsMrle", "MRLE cannot be used with SAILS (ROC VCP Info Sheet).");
    end
end
if isfinite(opts.avset_top_deg)
    if ~lim.avset
        error("radar_coupling:vcpAvset", "VCP %d does not support AVSET.", vcp);
    end
    if opts.avset_top_deg < 6.4
        error("radar_coupling:vcpAvset", "AVSET terminates at or above 6.4 deg (got %.2f).", opts.avset_top_deg);
    end
    if ~any(abs(cuts.el_deg - opts.avset_top_deg) < 1e-6)
        error("radar_coupling:vcpAvset", "AVSET terminates at a cut elevation of VCP %d; %.3g deg is not one.", ...
            vcp, opts.avset_top_deg);   % red team RT-19: 7.0 built the 6.4 deg scan
    end
end
if ~isempty(opts.prev_avset_top_deg) && isfinite(opts.prev_avset_top_deg)
    if ~lim.avset || ~any(abs(cuts.el_deg - opts.prev_avset_top_deg) < 1e-6)
        error("radar_coupling:vcpAvset", "prev_avset_top_deg must be a cut elevation of VCP %d with AVSET.", vcp);
    end
end
if ~isempty(opts.cd_rate_deg_s)
    if ~lim.cd_rate
        error("radar_coupling:vcpCdRate", "cd_rate_deg_s is not defined for VCP %d (no site-dependent Doppler rate found).", vcp);
    end
    if ~isscalar(opts.cd_rate_deg_s) || ~(opts.cd_rate_deg_s > 0 && opts.cd_rate_deg_s <= 36)   % rejects NaN (RT-19)
        error("radar_coupling:vcpCdRate", "cd_rate_deg_s must be a scalar in (0, 36] deg/s (pedestal limit 36 deg/s).");
    end
    cuts.rate_deg_s(cuts.waveform == "CD") = opts.cd_rate_deg_s;
end
if ~isempty(opts.low_el_deg) && (~isscalar(opts.low_el_deg) || ~(opts.low_el_deg >= -1 && opts.low_el_deg < 0.49))   % rejects NaN (RT-19)
    error("radar_coupling:vcpLowEl", "low_el_deg must be a scalar in [-1, 0.49) deg (got %s).", mat2str(opts.low_el_deg));
end

% ---- AVSET: drop the cuts above the termination elevation. The full
% table is kept for the "roc" rule, which places rescans from the previous
% volume's termination.
cuts.dur_s = 360./cuts.rate_deg_s;
cuts.kind = repmat("base", height(cuts), 1);
full = cuts;
cuts = cuts(cuts.el_deg <= opts.avset_top_deg + 1e-9, :);

% ---- Site low cut as the lowest elevation ("lowest", red team RT-14):
% added before the rescans, so SAILS rescans it and MRLE counts from it.
if ~isempty(opts.low_el_deg) && opts.low_el_mode == "lowest"
    cuts = add_low_group(cuts, opts.low_el_deg);
    full = add_low_group(full, opts.low_el_deg);
end

% ---- Add MPDA: two Doppler cuts on the lowest mpda elevations.
if opts.mpda > 0
    cuts = add_mpda(cuts, opts.mpda, opts.mpda_cd_deg_s);
    full = add_mpda(full, opts.mpda, opts.mpda_cd_deg_s);
end

% ---- SAILS (lowest elevation group) or MRLE (lowest mrle groups).
els = unique(cuts.el_deg, "stable");
if opts.sails > 0
    n_ins = opts.sails;  n_grp = 1;  kind = "sails";
elseif opts.mrle > 0
    n_ins = 1;  n_grp = opts.mrle;  kind = "mrle";
else
    n_ins = 0;
end
if n_ins > 0
    grp = cuts(ismember(cuts.el_deg, els(1:n_grp)), :);
    if opts.insert_rule == "roc"
        prev = opts.prev_avset_top_deg;
        if isempty(prev)
            prev = opts.avset_top_deg;
        end
        cuts = insert_groups_roc(cuts, full, grp, n_ins, kind, prev);
    else
        cuts = insert_groups(cuts, grp, n_ins, kind);
    end
end
% ---- Site lowest elevation below 0.5 deg, "add" and "replace" (red team A4).
if ~isempty(opts.low_el_deg) && opts.low_el_mode ~= "lowest"
    low = cuts.el_deg == els(1);
    if opts.low_el_mode == "replace"
        cuts.el_deg(low) = opts.low_el_deg;
    else
        g = cuts(low & cuts.kind == "base", :);
        g.el_deg(:) = opts.low_el_deg;
        g.kind(:) = "low_el";
        cuts = [g; cuts];
    end
end
cuts.cut = (1:height(cuts))';
cuts = cuts(:, ["cut", "el_deg", "waveform", "rate_deg_s", "dur_s", "kind"]);

scan = struct();
scan.type = "mech_rotating";
scan.rate_deg_s = cuts.rate_deg_s;
scan.tilt_deg = cuts.el_deg;
scan.n_rev = ones(height(cuts), 1);
scan.vcp = vcp;
scan.use = lim.use;
scan.pulse_width = lim.pulse;
scan.limits = rmfield(lim, ["use", "pulse", "file", "table_source"]);
scan.source_file = lim.file;
scan.table_source = lim.table_source;
scan.cuts = cuts;
scan.volume_s = sum(cuts.dur_s);
scan.options = opts;
end

% =========================================================================
function cuts = add_mpda(cuts, n, rates)
% Each of the lowest n elevation groups becomes CS + CD(rates(1)) +
% CD(rates(2)), as decoded with Add MPDA (KNQA 2025-02-16, KMLB
% 2025-10-20, KBUF 2025-06-05).
els = unique(cuts.el_deg, "stable");
out = cuts([], :);
done = false(numel(els), 1);
for i = 1:height(cuts)
    k = find(els == cuts.el_deg(i), 1);
    if k <= n && ~done(k) && cuts.waveform(i) == "CS"
        g = cuts(i, :);
        d = [g; g];
        d.waveform(:) = "CD";
        d.rate_deg_s = rates(:);
        d.dur_s = 360./d.rate_deg_s;
        out = [out; g; d]; %#ok<AGROW> two groups at most
        done(k) = true;
    elseif k <= n && cuts.waveform(i) == "CD"
        continue                                 % replaced by the MPDA pair
    else
        out = [out; cuts(i, :)]; %#ok<AGROW> short table
    end
end
cuts = out;
end

% =========================================================================
function cuts = add_low_group(cuts, low_el)
% A copy of the lowest group's base cuts at low_el, first in the volume.
els = unique(cuts.el_deg, "stable");
g = cuts(cuts.el_deg == els(1) & cuts.kind == "base", :);
g.el_deg(:) = low_el;
g.kind(:) = "low_el";
cuts = [g; cuts];
end

% =========================================================================
function cuts = insert_groups_roc(cuts, full, grp, n, kind, prev)
% ROC SAILS rule (SAILS Description Document, Jan 2013, Section 3.e),
% extended to n rescans at equal spacing. Positions are chosen on the
% previous volume (full table cut at prev); if a rescan would fall at or
% after the start of this volume's last elevation group, all rescans are
% placed again with this volume's termination (Section 3.e.ii).
rd = @(c) floor(360./c.rate_deg_s + 0.5);           % whole seconds, ROC 3.e.i.1
here = unique(cuts.el_deg, "stable");
pos_el = roc_positions(full(full.el_deg <= prev + 1e-9, :), sum(rd(grp)), n, rd);
if numel(here) < 2 || ~all(ismember(pos_el, here(1:end-1)))
    pos_el = roc_positions(cuts, sum(rd(grp)), n, rd);
end
grp.kind = repmat(string(kind), height(grp), 1);
out = cuts([], :);
prev_i = 0;
last_of = @(e) find(abs(cuts.el_deg - e) < 1e-9, 1, "last");
for e = pos_el(:)'
    p = last_of(e);
    out = [out; cuts(prev_i+1:p, :); grp]; %#ok<AGROW> at most 3 inserts
    prev_i = p;
end
cuts = [out; cuts(prev_i+1:end, :)];
end

function pos_el = roc_positions(vol, grp_s, n, rd)
% Elevation after which each of n rescans goes: rescan k after the group
% boundary whose running time, plus the k-1 rescans already placed, is
% nearest k*T/(n+1), T = volume time + n rescans (ROC 3.e.i.2-5).
t_end = cumsum(rd(vol));
is_bnd = [vol.el_deg(1:end-1) ~= vol.el_deg(2:end); false];
bnd = find(is_bnd);
if numel(bnd) < n
    error("radar_coupling:vcpInsert", "Not enough elevation groups to place %d rescans.", n);
end
T = t_end(end) + n*grp_s;
pos = zeros(n, 1);
for k = 1:n
    [~, i] = min(abs(t_end(bnd) + (k - 1)*grp_s - k*T/(n + 1)));
    pos(k) = bnd(i);
end
if numel(unique(pos)) < n
    error("radar_coupling:vcpInsert", "Rescans collide at one elevation boundary.");
end
pos_el = vol.el_deg(sort(pos));
end

% =========================================================================
function cuts = insert_groups(cuts, grp, n, kind)
% Insert n copies of grp at the elevation-group boundaries nearest
% k/(n+1) of the base volume time.
grp.kind = repmat(string(kind), height(grp), 1);
t_end = cumsum(cuts.dur_s);
is_bnd = [cuts.el_deg(1:end-1) ~= cuts.el_deg(2:end); false];   % group ends, not volume end
bnd_idx = find(is_bnd);
pos = zeros(n, 1);
for k = 1:n
    [~, i] = min(abs(t_end(bnd_idx) - k*t_end(end)/(n + 1)));
    pos(k) = bnd_idx(i);
end
if numel(unique(pos)) < n
    error("radar_coupling:vcpInsert", "Not enough elevation groups to place %d %s inserts.", n, kind);
end
out = cuts([], :);
prev = 0;
for p = sort(pos)'
    out = [out; cuts(prev+1:p, :); grp]; %#ok<AGROW> at most 3 inserts
    prev = p;
end
cuts = [out; cuts(prev+1:end, :)];
end

% =========================================================================
function [cuts, lim] = vcp_table(vcp, wset, src)
% Base cut tables (no SAILS or MRLE), decoded from Level II VCP messages;
% see the help text for the files. Rates in deg/s.
lo3 = [0.5 0.5 0.9 0.9 1.3 1.3]';          % split cuts: CS then CD
cs_cd = ["CS" "CD" "CS" "CD" "CS" "CD"]';
batch = [1.8 2.4 3.1 4.0 5.1 6.4]';
hi212 = [8.0 10.0 12.5 15.6 19.5]';
switch vcp
    case 35     % clear air, 0.5-6.4 deg, KDIX 2026-11-04
        el = [lo3; batch];
        wf = [cs_cd; repmat("B", 6, 1)];
        r = [4.966 14.458 4.966 14.458 5.471 14.458 ...
            15.491 17.754 16.930 18.073 18.073 18.073]';
        lim = struct("sails", 1, "mrle", false, "avset", false, "cd_rate", true, ...
            "use", "Clear air (default), 0.5-6.4 deg", "pulse", "short", "file", "KDIX20261104_154008_V06");
    case 215    % default precipitation, KDIX 2024-01-09
        el = [lo3; batch; 8.0; 10.0; 12.0; 14.0; 16.7; 19.5];
        wf = [cs_cd; repmat("B", 6, 1); repmat("CDX", 6, 1)];
        r = [11.470 15.831 13.370 15.831 15.919 15.831 ...
            16.776 20.654 19.534 20.237 20.237 20.237 ...
            24.862 25.642 25.642 25.642 25.642 25.642]';
        lim = struct("sails", 1, "mrle", true, "avset", true, "cd_rate", true, ...
            "use", "Default precipitation", "pulse", "short", "file", "KDIX20240109_195311_V06");
    case 212    % rapidly evolving convection, KLOT 2024-05-07
        el = [lo3; batch; hi212];
        wf = [cs_cd; repmat("B", 6, 1); repmat("CDX", 5, 1)];
        r = [21.149 12.524 21.149 12.524 23.027 12.524 ...
            26.389 27.334 28.224 26.400 26.400 26.400 ...
            28.422 28.411 28.740 28.740 28.740]';
        lim = struct("sails", 3, "mrle", true, "avset", true, "cd_rate", true, ...
            "use", "Rapidly evolving convection", "pulse", "short", "file", "KLOT20240507_171514_V06");
    case 12     % rapidly evolving convection, KFWS 2024-05-28
        el = [lo3; batch; hi212];
        wf = [cs_cd; repmat("B", 6, 1); repmat("CDX", 5, 1)];
        r = [21.149 24.994 21.149 24.994 23.027 24.994 ...
            25.719 25.939 26.741 27.598 27.664 27.620 ...
            28.400 28.806 28.488 28.488 28.488]';
        lim = struct("sails", 3, "mrle", true, "avset", true, "cd_rate", true, ...
            "use", "Rapidly evolving convection", "pulse", "short", "file", "KFWS20240528_000104_V06");
    case 112    % large-scale high-velocity systems (MPDA), KTBW 2024-10-09
        el = [repmat(0.5, 3, 1); repmat(0.9, 3, 1); repmat(1.3, 3, 1); batch; hi212];
        wf = [repmat(["CS" "CD" "CD"]', 3, 1); repmat("B", 6, 1); repmat("CDX", 5, 1)];
        r = [18.677 20.028 14.458 19.841 20.028 15.831 21.555 20.028 17.106 ...
            26.389 27.334 28.224 26.400 26.400 26.400 ...
            28.422 28.411 28.740 28.740 28.740]';
        lim = struct("sails", 1, "mrle", false, "avset", true, "cd_rate", false, ...
            "use", "Large-scale, high-velocity systems (MPDA)", "pulse", "short", "file", "KTBW20241009_035113_V06");
    case 31     % clear air, long pulse, 0.5-4.5 deg, KBLX 2025-01-21 (= KFTG 2026-01-25)
        el = [0.5 0.5 1.5 1.5 2.5 2.5 3.5 4.5]';
        wf = ["CS" "CD" "CS" "CD" "CS" "CD" "CDX" "CDX"]';
        r = [5.043 5.065 5.043 5.065 5.043 5.065 5.065 5.065]';
        lim = struct("sails", 0, "mrle", false, "avset", false, "cd_rate", false, ...
            "use", "Clear air, long pulse, 0.5-4.5 deg", "pulse", "long", "file", "KBLX20250121_150258_V06");
    case 32     % clear air, short pulse, 0.5-4.5 deg, KFCX 2024-01-13 (= KVBX, KVTX)
        el = [0.5 0.5 1.5 1.5 2.5 3.5 4.5]';
        wf = ["CS" "CD" "CS" "CD" "B" "B" "B"]';
        r = [4.966 4.548 4.966 4.548 4.065 4.065 4.065]';
        lim = struct("sails", 0, "mrle", false, "avset", false, "cd_rate", false, ...
            "use", "Clear air, short pulse, 0.5-4.5 deg", "pulse", "short", "file", "KFCX20240113_120111_V06");
    case 34     % clear air, long pulse, 0.5-4.5 deg, KCAE 2025-01-21 (= KAMA 2026-01-25)
        el = [lo3; 1.8; 2.4; 3.1; 4.5];
        wf = [cs_cd; "B"; "CDX"; "CDX"; "CDX"];
        r = [5.043 8.492 5.043 8.492 5.449 8.492 5.878 8.492 8.492 8.492]';
        lim = struct("sails", 1, "mrle", false, "avset", false, "cd_rate", false, ...
            "use", "Clear air, long pulse, 0.5-4.5 deg", "pulse", "long", "file", "KCAE20250121_150523_V06");
    otherwise
        error("radar_coupling:badVcp", ...
            "VCP %g is not tabulated; use 12, 31, 32, 34, 35, 112, 212 or 215.", vcp);
end
lim.mpda = ismember(vcp, [212 215]);       % VCP Info Sheet: Add MPDA (D+)
lim.spp = ismember(vcp, [35 212 215]);     % SPP tables decoded below
if wset == "spp"
    % Staggered pulse pair cuts at 1.8-6.4 deg (and the SPP file's upper
    % cuts for VCP 212), decoded with MetPy 1.7 from Level II on AWS.
    switch vcp
        case 35     % KFSX20260125_150707_V06
            r(7:12) = [14.810 17.238 16.633 17.303 17.809 17.809]';
            lim.file = "KFSX20260125_150707_V06";
        case 212    % KCXX20260506_220039_V06
            r(7:17) = [24.159 25.444 27.730 26.268 25.950 25.950 28.400 28.883 28.740 28.740 28.740]';
            lim.file = "KCXX20260506_220039_V06";
        case 215    % KCXX20260618_010032_V06
            r(7:12) = [15.831 19.797 18.787 20.083 19.171 20.182]';
            lim.file = "KCXX20260618_010032_V06";
        otherwise
            error("radar_coupling:vcpSpp", "SPP cuts are tabulated for VCPs 35, 212 and 215 only (got VCP %d).", vcp);
    end
    wf(7:12) = "SPP";
end
lim.table_source = "level2";
if src == "noaa_sheet" && ismember(vcp, [34 35 212 215])
    % NOAA VCP detail sample set: base cuts (SAILS rescans removed) with
    % the sheet's rates and waveforms. The page 5 table (printed "VCP 212",
    % taken as VCP 215) stops at 6.4 deg; VCP 215's cuts above 6.4 deg
    % stay the Level II ones and are flagged in table_source.
    S = noaa_sheet_table();
    b = S(S.vcp_model == vcp & S.kind == "base", :);
    up = el > 6.4 + 1e-9 & vcp == 215;
    el = [b.el_deg; el(up)];
    wf = [b.waveform_code; wf(up)];
    r = [b.rate_deg_s; r(up)];
    l2_file = lim.file;
    lim.file = string(sprintf("NOAA VCP detail sample set, page %d", b.page(1)));
    lim.table_source = "noaa_sheet";
    if any(up)
        lim.file = lim.file + " (to 6.4 deg); " + l2_file + " above";
        lim.table_source = "noaa_sheet+level2";
    end
end
cuts = table(el, wf, r, 'VariableNames', ["el_deg", "waveform", "rate_deg_s"]);
end

% =========================================================================
function S = noaa_sheet_table()
% Cut rows of the NOAA VCP detail sample set (data/noaa_vcp_sheet_rev1.csv),
% read once per MATLAB session.
persistent T
if isempty(T)
    f = fullfile(fileparts(mfilename("fullpath")), "data", "noaa_vcp_sheet_rev1.csv");
    o = detectImportOptions(f, "TextType", "string");
    o = setvartype(o, ["vcp_label", "waveform_printed", "waveform_code", "kind"], "string");
    T = readtable(f, o);
end
S = T;
end
