function tests = test_rt_vcp_decoded_inserts
%Red team draft: SAILS/MRLE insert positions and low-cut handling against
%VCP messages (Msg 5) decoded with MetPy 1.7 from NOAA Level II on AWS
%(unidata-nexrad-level2), decoded 2026-12-03. Nominal elevations.
tests = functiontests(localfunctions);
end
function testSails2KDMX(tc)
% KDMX20240521_075535_V06: VCP 212, CD 14.458, SAILSx2 (supp 5)
e = [0.5 0.5 0.9 0.9 1.3 1.3 0.5 0.5 1.8 2.4 3.1 4.0 5.1 0.5 0.5 6.4 8.0 10.0 12.5 15.6 19.5]';
verifyEqual(tc, nexrad_vcp_rev1(212, sails=2, cd_rate_deg_s=14.458).tilt_deg, e, "AbsTol", 1e-9);
end
function testSails3KDMX(tc)
% KDMX20240521_113239_V06: VCP 212, CD 20.028, SAILSx3 (supp 7)
e = [0.5 0.5 0.9 0.9 0.5 0.5 1.3 1.3 1.8 2.4 0.5 0.5 3.1 4.0 5.1 6.4 0.5 0.5 8.0 10.0 12.5 15.6 19.5]';
verifyEqual(tc, nexrad_vcp_rev1(212, sails=3, cd_rate_deg_s=20.028).tilt_deg, e, "AbsTol", 1e-9);
end
function testMrle2KIWXandKDTX(tc)
% KIWX20240507_204455_V06 (VCP 212, CD 17.106) and KDTX20240507_225527_V06 (VCP 12): MRLEx2 after 4.0 deg
e = [0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 0.5 0.5 0.9 0.9 5.1 6.4 8.0 10.0 12.5 15.6 19.5]';
verifyEqual(tc, nexrad_vcp_rev1(212, mrle=2, cd_rate_deg_s=17.106).tilt_deg, e, "AbsTol", 1e-9);
verifyEqual(tc, nexrad_vcp_rev1(12, mrle=2).tilt_deg, e, "AbsTol", 1e-9);
end
function testMrle3KDMX(tc)
% KDMX20240521_213224_V06: VCP 212, CD 17.106, MRLEx3 after 5.1 deg
e = [0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 5.1 0.5 0.5 0.9 0.9 1.3 1.3 6.4 8.0 10.0 12.5 15.6 19.5]';
verifyEqual(tc, nexrad_vcp_rev1(212, mrle=3, cd_rate_deg_s=17.106).tilt_deg, e, "AbsTol", 1e-9);
end
function testLowCutSailsKPAH(tc)
% KPAH20240526_230613_V06: VCP 212, CD 15.831, 0.3 deg site low cut, SAILSx3.
% SAILS rescans are at 0.3 deg and the 0.5 deg base group stays:
% 4 groups at 0.3, 1 at 0.5. Compare the elevation multiset (time share).
e = sort([0.3 0.3 0.5 0.5 0.3 0.3 0.9 0.9 1.3 1.3 0.3 0.3 1.8 2.4 3.1 4.0 5.1 0.3 0.3 6.4 8.0 10.0 12.5 15.6 19.5]');
for m = ["add" "replace"]
  s = nexrad_vcp_rev1(212, sails=3, cd_rate_deg_s=15.831, low_el_deg=0.3, low_el_mode=m);
  verifyEqual(tc, sort(s.tilt_deg), e, "AbsTol", 1e-9, "low_el_mode " + m);
end
end
function testLowCutMrleKPAH(tc)
% KPAH20240526_121139_V06: VCP 212, CD 17.106, 0.3 deg low cut, MRLEx4 rescans 0.3 0.5 0.9 1.3 (not 1.8).
e = sort([0.3 0.3 0.5 0.5 0.9 0.9 1.3 1.3 1.8 2.4 3.1 4.0 5.1 0.3 0.3 0.5 0.5 0.9 0.9 1.3 1.3 6.4 8.0 10.0 12.5 15.6 19.5]');
for m = ["add" "replace"]
  s = nexrad_vcp_rev1(212, mrle=4, cd_rate_deg_s=17.106, low_el_deg=0.3, low_el_mode=m);
  verifyEqual(tc, sort(s.tilt_deg), e, "AbsTol", 1e-9, "low_el_mode " + m);
end
end
