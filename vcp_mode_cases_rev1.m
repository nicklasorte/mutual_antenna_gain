function c = vcp_mode_cases_rev1(avset, opts)
%VCP_MODE_CASES_REV1 Case list for the WSR-88D scan-mode sweep.
%   c = vcp_mode_cases_rev1() returns a cell array of option structs for
%   nexrad_asr11_mag_rev1. Each struct has a label field plus the options
%   that set the case. c{1} is the 2.7 GHz working paper baseline (F.1245
%   patterns, NEXRAD at 3 rpm on the horizon). c{2:end} are every WSR-88D
%   VCP in operational Level II data, 2024-2026, with every option
%   combination the RDA allows.
%
%   c = vcp_mode_cases_rev1(avset) sets the AVSET terminations:
%     "all"     (default) every cut elevation from 6.4 deg up to the cut
%               below the top: 216 modes
%     "lowest"  6.4 deg only: the 74 modes of the Rev 5 study (pinned
%               references)
%
%   c = vcp_mode_cases_rev1(avset, set="rev2") is the extended set from the
%   red team review of 2026-12-03 (RT-15, RT-16, RT-17, RT-21):
%     - Add MPDA on 0, 1 or 2 elevations for VCPs 212 and 215
%     - batch and SPP waveform sets for VCPs 35, 212 and 215
%     - split-cut Doppler rates: the VCP default, the slowest (12.524) and
%       the fastest (20.028 deg/s) decoded, for VCPs 35, 212 and 215; none
%       for VCP 12, which does not use SZ-2 and always runs 24.994 deg/s
%     - SAILS and MRLE placed with the ROC rule (insert_rule "roc")
%   set="rev1" (default) is the 216/74-mode set used through Rev 18.
%
%   c = vcp_mode_cases_rev1(avset, set="rev3") holds to the NOAA VCP
%   detail sample set (nexrad_vcp_rev1, table_source="noaa_sheet"): the
%   rev2 set, with the sheet's cut tables for VCPs 34, 35, 212 and 215
%   (215 to 6.4 deg). The sheet fixes the waveforms (SPP at 1.8-6.4 deg for
%   35, 212 and 215), so there is no batch/SPP choice. Split-cut Doppler
%   rates: the sheet's value plus 12.524 and 20.028 deg/s, leaving out any
%   within 0.05 deg/s of the sheet's value (20.028 against the sheet's
%   20.00 for 212 and 215).
%
%   c = vcp_mode_cases_rev1(avset, set="rev4") is the sheet-held set plus
%   every Level II mode outside the sheet: rev3, with
%     - every decoded split-cut Doppler rate (12.524, 14.458, 15.831,
%       17.106, 18.446 and 20.028 deg/s) for VCPs 35, 212 and 215, leaving
%       out any within 0.05 deg/s of the table's own rate
%     - the Level II tables of VCPs 34, 35, 212 and 215 next to the sheet's,
%       batch and SPP (labels "L2" and "L2 SPP"), with the same options
%   The sheet's modes keep their rev3 labels.
%
%   The limits come from the VCP table (nexrad_vcp_rev1, scan.limits). The
%   ROC VCP Info Sheet says AVSET is compatible with SAILS and MRLE, and
%   SAILS and MRLE cannot be combined. AVSET at its lowest termination
%   (6.4 deg) removes the most high cuts and so gives the 0.5 deg cuts
%   their largest time share. A termination higher up gives the cuts just
%   above 6.4 deg more time than any 74-mode case, which matters for
%   takeoff angles near those cuts (review R3: up to 2.6 dB at 99.9% near
%   7 deg), so "all" includes every termination. The slowest decoded
%   split-cut Doppler rate (12.524 deg/s) is added where a VCP's default is
%   faster: the longest dwell at low tilt.
%
%   Example:
%     c = vcp_mode_cases_rev1();
%     o = rmfield(c{2}, "label"); o.seed = 1;
%     r = nexrad_asr11_mag_rev1(o);
%
%   See also example_nexrad_asr11_rev1, example_asr9_rev1, nexrad_vcp_rev1.

arguments
    avset (1, 1) string {mustBeMember(avset, ["all", "lowest"])} = "all"
    opts.set (1, 1) string {mustBeMember(opts.set, ["rev1", "rev2", "rev3", "rev4"])} = "rev1"
end
rev4 = opts.set == "rev4";
rev3 = opts.set == "rev3" || rev4;          % rev3 = rev2 options on the sheet tables
rev2 = opts.set == "rev2" || rev3;          % rev4 = rev3 plus the Level II extras
src = "level2";
if rev3
    src = "noaa_sheet";
end
c = {};
c{end+1} = struct("label", "Paper: F.1245, 3 rpm, horizon", "nexrad_scan", "constant", ...
    "nexrad_pattern", "f1245", "asr_pattern", "f1245");
vcp_list = [35 31 32 34 215 212 12 112];
cd_slow = 12.524;
cd_fast = 20.028;     % fastest decoded split-cut Doppler rate (KDMX, KNQA; red team RT-21)
cd_all = [12.524 14.458 15.831 17.106 18.446 20.028];   % every decoded split-cut Doppler rate
sheet_vcps = [34 35 212 215];
for vcp = vcp_list
    % Table variants: one, except rev4 adds the Level II tables (" L2") next
    % to the sheet tables for the VCPs the sheet covers.
    tv = struct("src", src, "tag", "");
    if rev4 && ismember(vcp, sheet_vcps)
        tv(2) = struct("src", "level2", "tag", " L2");
    end
    for v = tv
        s0 = nexrad_vcp_rev1(vcp, table_source=v.src);
        lim = s0.limits;
        adapt = struct("label", "", "sails", 0, "mrle", 0);          % SAILS or MRLE (or neither)
        for k = 1:lim.sails
            adapt(end+1) = struct("label", sprintf(" SAILSx%d", k), "sails", k, "mrle", 0); %#ok<AGROW>
        end
        if lim.mrle
            for k = [2 3 4]
                adapt(end+1) = struct("label", sprintf(" MRLEx%d", k), "sails", 0, "mrle", k); %#ok<AGROW>
            end
        end
        avs = Inf;
        if lim.avset
            el = unique(s0.cuts.el_deg);
            tops = el(el >= 6.4 - 1e-9 & el < max(el) - 1e-9)';   % a top-cut termination is the full volume
            if avset == "lowest"
                tops = 6.4;
            end
            avs = [Inf tops];
        end
        cds = {[]};
        cd_default = s0.cuts.rate_deg_s(find(s0.cuts.waveform == "CD", 1));
        if rev2
            if lim.cd_rate && vcp ~= 12
                alt = [cd_slow cd_fast];
                if rev4
                    alt = cd_all;
                end
                cds = [{[]}, num2cell(alt(abs(alt - cd_default) > 0.05))];
            end
        elseif lim.cd_rate && abs(cd_default - cd_slow) > 1e-9
            cds = {[], cd_slow};
        end
        mpdas = 0;
        wsets = "batch";
        rule = "time_rev1";
        if rev2
            if lim.mpda
                mpdas = [0 1 2];
            end
            if lim.spp && (~rev3 || v.src == "level2")
                wsets = ["batch" "spp"];
            end
            rule = "roc";
        end
        for a = adapt
            for t = avs
                for d = cds
                    for mp = mpdas
                        for w = wsets
                            lab = sprintf("VCP %d%s", vcp, a.label);
                            if mp > 0
                                lab = lab + sprintf(" MPDAx%d", mp);
                            end
                            lab = lab + v.tag;
                            if w == "spp"
                                lab = lab + " SPP";
                            end
                            if isfinite(t)
                                lab = lab + sprintf(" AVSET %.1f", t);
                            end
                            if ~isempty(d{1})
                                lab = lab + sprintf(", CD %.3f", d{1});
                            end
                            cs = struct("label", lab, "vcp", vcp, "sails", a.sails, "mrle", a.mrle, ...
                                "avset_top_deg", t, "cd_rate_deg_s", d{1});
                            if rev2
                                cs.mpda = mp;
                                cs.waveform_set = w;
                                cs.insert_rule = rule;
                            end
                            if rev3
                                cs.table_source = v.src;
                            end
                            c{end+1} = cs; %#ok<AGROW>
                        end
                    end
                end
            end
        end
    end
end
end
