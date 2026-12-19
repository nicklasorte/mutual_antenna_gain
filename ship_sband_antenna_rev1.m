function [ant, scan] = ship_sband_antenna_rev1(radar_type, opts)
%SHIP_SBAND_ANTENNA_REV1 Shipborne S-band (2.9-3.1 GHz) radar antenna and scan.
%   [ant, scan] = SHIP_SBAND_ANTENNA_REV1(radar_type) returns an
%   antenna_prepare_rev1 input struct (a fan beam: Rec. ITU-R M.1851-2
%   rectangular aperture in both cuts, peak envelope) and a mechanical
%   rotation scan for gain_dist_table_rev1, from public Rec. ITU-R
%   M.1460-2 values.
%
%     radar_type  "magnetron"   M.1460-2 Table 4 (IMO category): 1.9 deg
%                               azimuth (range 1.0-4.0), 24 deg elevation,
%                               sidelobes -23 dB within 10 deg (23-28 dB,
%                               the smaller attenuation) and -31 dB beyond
%                               (31-32 dB), 28 dBi
%                 "solid_state" M.1460-2 Table 1, Radar No. 3B: 2.0 deg
%                               azimuth, 26.5 deg elevation, sidelobes
%                               -28 dB (first and remote), 27.5 dBi
%
%   Name-value options override any value: g_max_dBi, az_bw_deg,
%   el_bw_deg, sll_dB (first sidelobes), floor_dB (far sidelobes),
%   tilt_deg (0: the fan beam aims at the horizon, assumed), rate_rpm (24;
%   the rate doesn't change the random-phase distribution).
%
%   The 3 dB beamwidths and sidelobe levels are M.1460-2 values; the
%   pattern shape is M.1851-2's rectangular aperture. The first sidelobe
%   level picks the M.1851-2 taper (Table 9), so past the main lobe the
%   gain follows the M.1851-2 peak mask down to the floor; it is not a
%   flat cap at the sidelobe level.
arguments
    radar_type (1,1) string {mustBeMember(radar_type, ["magnetron", "solid_state"])}
    opts.g_max_dBi double = []
    opts.az_bw_deg double = []
    opts.el_bw_deg double = []
    opts.sll_dB double = []
    opts.floor_dB double = []
    opts.tilt_deg (1,1) double = 0
    opts.rate_rpm (1,1) double {mustBePositive} = 24
end
switch radar_type
    case "magnetron"
        d = struct("g_max_dBi", 28, "az_bw_deg", 1.9, "el_bw_deg", 24, "sll_dB", -23, "floor_dB", -31);
    case "solid_state"
        d = struct("g_max_dBi", 27.5, "az_bw_deg", 2.0, "el_bw_deg", 26.5, "sll_dB", -28, "floor_dB", -28);
end
for f = string(fieldnames(d))'
    if ~isempty(opts.(f)), d.(f) = opts.(f); end
end
if d.sll_dB >= 0 || d.floor_dB >= 0
    error("mag:ship:sidelobes", "Sidelobe levels are negative dB relative to the peak.");
end
ant = struct("type", "rect", "g_max_dBi", d.g_max_dBi, "az_bw_deg", d.az_bw_deg, ...
    "az_sll_dB", d.sll_dB, "el_bw_deg", d.el_bw_deg, "el_pattern", "rect", "el_sll_dB", d.sll_dB, ...
    "envelope", "peak", "floor_dB", d.floor_dB);
scan = struct("type", "mech_rotating", "rate_rpm", opts.rate_rpm, "tilt_deg", opts.tilt_deg);
end
