%% config.m - fixed parameters of the hyperthermia model (KON 307E)
% Every value comes from the sources listed here, except those marked
% "our choice" or computed. Do not change a sourced value unless its
% source changes too; keep the source tag next to each line.
%
% Sources (PDFs in refs/)
% [1] M. M. Paulides, D. B. Rodrigues, G. G. Bellizzi, et al., "ESHO benchmarks
%     for computational modeling and optimization in hyperthermia therapy,"
%     Int. J. Hyperthermia, vol. 38, no. 1, pp. 1425-1442, 2021,
%     doi:10.1080/02656736.2021.1979254.   refs/Paulides2021_IJH_ESHO_benchmarks.pdf
%       - Sec. 2.4, p. 1430: Pennes equation, arterial blood temperature 37 C
%       - Table 3, p. 1431: tissue thermal properties, baseline and under thermal stress
%       - p. 1441, "Thermal simulations": use blood perfusion under heat stress (Table 3)
% [2] D. A. Deenen, B. Maljaars, L. C. Sebeke, et al., "Offset-Free Model Predictive
%     Temperature Control for Ultrasound-Based Hyperthermia Cancer Treatments,"
%     IEEE Trans. Control Syst. Technol., vol. 29, no. 6, pp. 2351-2365, 2021,
%     doi:10.1109/TCST.2020.3036169.   refs/Deenen2021_TCST.pdf
%       - Sec. II-C, p. 2353: 42 C sweet spot, > 41 C in the ROI, <= 41 C outside
%         the ROI, reversal effects above 43 C
% [3] H. Yazar, S. Alkhadhr, G. Yildiz, M. Almekkawy, "Comparative Analysis of PINN
%     Architectures for Solving the Non-Dimensionalized Pennes' Bioheat Equation in
%     Non-Homogeneous Domain," in Proc. 47th Annu. Int. Conf. IEEE EMBC, 2025,
%     doi:10.1109/EMBC58623.2025.11251556.
%       - Sec. II-C, III-A, III-B: 10 cm x 10 cm domain, muscle x < 0, fat x > 0,
%         tanh transition with eps = 0.05, characteristic length L = 0.05 m
%       - Conference paper: does not count toward the two-journal requirement.
% [4] H. H. Pennes, "Analysis of tissue and arterial blood temperatures in the
%     resting human forearm," J. Appl. Physiol., vol. 1, no. 2, pp. 93-122, 1948.
%       - Original bioheat equation, cited as ref. 51 in [1] and ref. 30 in [2].
%         refs/Pennes1948_JAP.pdf
%       - Eq. 4, p. 116: blood-to-tissue heat transfer h_b = V*s*(T_a - T), the
%         perfusion term below with V = W_b and s = c_b
%       - Eq. 6, p. 117: steady-state balance. The conduction term in Eq. 5 is
%         printed with the opposite sign; take the time-dependent form from [1].
%       - Cited for the form of the equation only; no value below comes from it.
% [5] L. C. Sebeke, P. Rademann, A. C. Maul, et al., "Visualization of thermal washout
%     due to spatiotemporally heterogenous perfusion in the application of a
%     model-based control algorithm for MR-HIFU mediated hyperthermia,"
%     Int. J. Hyperthermia, vol. 38, no. 1, pp. 1174-1187, 2021,
%     doi:10.1080/02656736.2021.1933616.   refs/Sebeke2021_IJH.pdf
%       - p. 1178: steady state evaluated from 300 s on; maximum power 60 W
%       - p. 1179: mean absolute tracking error 0.27 +/- 0.15 C in steady state;
%         Table 2, average power 10.5 W
%
% Pennes equation in the form of [1], Sec. 2.4 (metabolic heat omitted as in [3]):
%   rho*c*dT/dt = div(k*grad(T)) - c_b*W_b*(T - T_a) + Q
% W_b is the volumetric perfusion rate in kg/(s*m^3) ([1], Table 3, SI column).
% Temperatures are in degC; Simscape thermal ports use K (add 273.15).

%% Tissue properties ([1], Table 3)
muscle.rho      = 1090;   % kg/m^3
muscle.c        = 3421;   % J/(kg*K)
muscle.k        = 0.49;   % W/(m*K)
muscle.W_base   = 0.70;   % kg/(s*m^3), baseline
muscle.W_stress = 3.60;   % kg/(s*m^3), under thermal stress

fat.rho         = 911;    % kg/m^3
fat.c           = 2348;   % J/(kg*K)
fat.k           = 0.21;   % W/(m*K)
fat.W_base      = 0.52;   % kg/(s*m^3), baseline
fat.W_stress    = 1.10;   % kg/(s*m^3), under thermal stress

blood.rho       = 1050;   % kg/m^3
blood.c         = 3617;   % J/(kg*K)

%% Nominal perfusion: under heat stress ([1], p. 1441)
muscle.W = muscle.W_stress;
fat.W    = fat.W_stress;

%% Temperatures [degC]
T_a           = 37;   % arterial blood and initial tissue temperature ([1], Sec. 2.4)
T_target      = 42;   % treatment set point ([2], Sec. II-C)
T_healthy_max = 41;   % limit outside the target region ([2], Sec. II-C)
T_target_max  = 43;   % upper limit in the target region ([2], Sec. II-C)

%% Domain ([3])
dom.Lx  = 0.10;   % m, width; muscle for x < 0, fat for x > 0
dom.Ly  = 0.10;   % m, height
dom.L   = 0.05;   % m, characteristic length
dom.eps = 0.05;   % tanh transition width in x/L, i.e. eps*L = 2.5 mm

%% Region geometry (our choice, bounded by [2])
geo.r1 = 0.008;   % m, tumor disk radius; 16 mm steering circle ([2], p. 2352)
geo.Lz = 0.007;   % m, slab thickness; axial length of the focal spot ([2], p. 2353)
geo.d  = 0.010;   % m, heater to muscle/fat boundary (our choice, keeps fat below 41 C)
geo.r2 = 0.016;   % m, outer ring radius (our choice, about one perfusion length past r1)
P_step = 0.20;    % W, heater step that brings T1 close to T_target (our choice)

%% Performance specifications for a step of T1 from T_a to T_target
% Always: T1 <= T_target_max, T2 and T3 <= T_healthy_max.
spec.t_41      = 120;    % s, latest time for T1 to reach 41 C (our choice)
spec.t_settle  = 300;    % s, settling time to within spec.band (from the 300 s in [5], p. 1178)
spec.band      = 0.1;    % degC, settling band, 2% of the 5 C step (our choice)
spec.overshoot = 5;      % %, of the 5 C step, i.e. T1 <= 42.25 C (our choice)
spec.e_ss      = 0;      % degC, steady-state error without noise (integral action)
spec.e_noise   = 0.27;   % degC, mean |T1 - T_target| after 300 s with noise ([5], p. 1179)
spec.dP_dist   = -0.02;  % W, input disturbance, about 10% of P_step (our choice)
spec.dT_dist   = 0.25;   % degC, largest T1 deviation caused by spec.dP_dist (our choice)
spec.P_min     = 0;      % W, the heater cannot cool
spec.P_max     = 1;      % W, 5 x P_step (our choice; max/average power in [5] is about 6)
spec.PM_min    = 60;     % deg, phase margin (our choice)
spec.GM_min    = 10;     % dB, gain margin (our choice)

%% Three-node model, computed from the values above
% Node 1: tumor disk (muscle). Node 2: muscle side of the ring. Node 3: fat side.
geo.rm     = (geo.r1 + geo.r2)/2;                      % m, mean ring radius
geo.del_m  = sqrt(muscle.k/(muscle.W*blood.c));        % m, perfusion length, muscle
geo.del_f  = sqrt(fat.k/(fat.W*blood.c));              % m, perfusion length, fat
geo.phi3   = 2*acos(geo.d/geo.rm);                     % rad, fat share of the ring at rm
geo.phi3o  = 2*acos(geo.d/geo.r2);                     % rad, fat share of the ring at r2

n1.V = pi*geo.r1^2*geo.Lz;                             % m^3
n3.V = (geo.r2^2*acos(geo.d/geo.r2) - geo.d*sqrt(geo.r2^2 - geo.d^2))*geo.Lz;
n2.V = pi*geo.r2^2*geo.Lz - n1.V - n3.V;

% Thermal Mass: m [kg]; Thermal Resistance (perfusion): Rp [K/W]
n1.m = muscle.rho*n1.V;   n1.Rp = 1/(muscle.W*blood.c*n1.V);
n2.m = muscle.rho*n2.V;   n2.Rp = 1/(muscle.W*blood.c*n2.V);
n3.m = fat.rho*n3.V;      n3.Rp = 1/(fat.W*blood.c*n3.V);

% Conductive Heat Transfer: k [W/(m*K)], area A [m^2], thickness L [m].
% L of c12 and c13 is the planar equivalent of radial conduction from the mean
% temperature of a uniformly heated disk to radius rm.
c12.k = muscle.k;
c12.A = (2*pi - geo.phi3)*geo.r1*geo.Lz;
c12.L = geo.r1*(1/4 + log(geo.rm/geo.r1));
c13.k = fat.k;
c13.A = geo.phi3*geo.r1*geo.Lz;
c13.L = geo.r1*(fat.k/muscle.k/4 + log(geo.rm/geo.r1));
c23.k = 2*muscle.k*fat.k/(muscle.k + fat.k);           % series muscle and fat
c23.A = 2*sqrt(geo.r2^2 - geo.d^2)*geo.Lz;
c23.L = 2*geo.rm;
% Outer edges: tissue returns to 37 C about one perfusion length past r2
c2e.k = muscle.k;
c2e.A = (2*pi - geo.phi3o)*geo.r2*geo.Lz;
c2e.L = geo.r2 - geo.rm + geo.del_m;
c3e.k = fat.k;
c3e.A = geo.phi3o*geo.r2*geo.Lz;
c3e.L = geo.r2 - geo.rm + geo.del_f;
