function tests = test_ship_sband_antenna_rev1
%TEST_SHIP_SBAND_ANTENNA_REV1 Tests for ship_sband_antenna_rev1.
tests = functiontests(localfunctions);
end

function setupOnce(tc)
tc.applyFixture(matlab.unittest.fixtures.PathFixture(fileparts(mfilename("fullpath"))));
end

function g = gain_at(ant_p, az_off, el)
% Gain toward azimuth az_off (deg from the beam) and elevation el, beam at
% azimuth 0 and tilt 0.
st = struct("mech_az", 0, "tilt", 0, "steer_az", 0, "steer_el", 0);
g = antenna_gain_rev1(ant_p, az_off, el, st);
end

function testPeakAndBeamwidth(tc)
% Magnetron: 28 dBi at boresight; -3 dB (25 dBi) at half the 1.9 deg
% azimuth beamwidth (0.95 deg) and at half the 24 deg elevation
% beamwidth (12 deg). Tolerance 0.1 dB.
[ant, scan] = ship_sband_antenna_rev1("magnetron");
p = antenna_prepare_rev1(ant);
tc.verifyEqual(gain_at(p, 0, 0), 28, AbsTol=0.1);
tc.verifyEqual(gain_at(p, 0.95, 0), 25, AbsTol=0.1);
tc.verifyEqual(gain_at(p, 0, 12), 25, AbsTol=0.1);
tc.verifyEqual(scan.type, "mech_rotating");
tc.verifyEqual(scan.tilt_deg, 0);
end

function testSidelobeEnvelope(tc)
% M.1851-2 peak envelope: the first sidelobe level picks the taper (-23 dB
% gives n = 1, Table 9), and past the main-lobe break the gain follows a
% falling mask, not a flat cap. Expected: past the break (1.86 deg for
% 1.9 deg, n = 1) the azimuth gain never rises with angle, stays at or
% below peak + the n = 1 break level (28 - 14.4 = 13.6 dBi), and ends on
% the floor (28 - 31 = -3 dBi) far out.
ant = ship_sband_antenna_rev1("magnetron");
p = antenna_prepare_rev1(ant);
az = p.az_cut.brk_deg:0.25:180;
g = arrayfun(@(a) gain_at(p, a, 0), az);
tc.verifyLessThanOrEqual(g(2:end), g(1:end-1) + 1e-9);
tc.verifyLessThanOrEqual(max(g), 13.6 + 1e-6);
tc.verifyEqual(g(end), -3, AbsTol=1e-6);
end

function testSolidStateAndOverride(tc)
% Radar No. 3B: 27.5 dBi, 2.0 deg azimuth (-3 dB at 1.0 deg). Override
% az_bw_deg = 4: -3 dB at 2.0 deg.
p = antenna_prepare_rev1(ship_sband_antenna_rev1("solid_state"));
tc.verifyEqual(gain_at(p, 0, 0), 27.5, AbsTol=0.1);
tc.verifyEqual(gain_at(p, 1.0, 0), 24.5, AbsTol=0.1);
p4 = antenna_prepare_rev1(ship_sband_antenna_rev1("magnetron", az_bw_deg=4));
tc.verifyEqual(gain_at(p4, 2.0, 0), 25, AbsTol=0.1);
end

function testBadInputs(tc)
tc.verifyError(@() ship_sband_antenna_rev1("x_band"), "MATLAB:validators:mustBeMember");
tc.verifyError(@() ship_sband_antenna_rev1("magnetron", sll_dB=3), "mag:ship:sidelobes");
end
