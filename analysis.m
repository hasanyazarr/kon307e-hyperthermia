%% analysis.m - linear model and open-loop analysis of the hyperthermia plant (KON 307E)
% Builds the state-space model of the three-node tissue model, checks it against
% hyperthermia_plant.slx, then plots root locus, Bode and Nyquist.
% Run the whole file (Run button), not single sections. config.m and
% hyperthermia_plant.slx must be in the same folder.

%% 1. Parameters
here = fileparts(mfilename('fullpath'));
run(fullfile(here, 'config.m'));

% Heat capacity of each node [J/K]
C1 = n1.m*muscle.c;
C2 = n2.m*muscle.c;
C3 = n3.m*fat.c;

% Conductance of each conduction path [W/K]
g12 = c12.k*c12.A/c12.L;   % tumor  <-> muscle
g13 = c13.k*c13.A/c13.L;   % tumor  <-> fat
g23 = c23.k*c23.A/c23.L;   % muscle <-> fat
g2e = c2e.k*c2e.A/c2e.L;   % muscle  -> outer edge at 37 C
g3e = c3e.k*c3e.A/c3e.L;   % fat     -> outer edge at 37 C

% Conductance of blood perfusion at each node [W/K]
gp1 = 1/n1.Rp;
gp2 = 1/n2.Rp;
gp3 = 1/n3.Rp;

%% 2. State-space model
% States:  x = [x1; x2; x3], temperature rise above 37 C
%          x1 tumor, x2 muscle around it, x3 fat around it
% Input:   u, heater power [W]
% Outputs: y = [x1; x3], tumor and fat
%
% Energy balance of each node (heat stored = heat in - heat out):
%   C1*dx1/dt = u - gp1*x1 - g12*(x1 - x2) - g13*(x1 - x3)
%   C2*dx2/dt =   - gp2*x2 - g12*(x2 - x1) - g23*(x2 - x3) - g2e*x2
%   C3*dx3/dt =   - gp3*x3 - g13*(x3 - x1) - g23*(x3 - x2) - g3e*x3
%
% Collected per state and divided by the heat capacity of the node:
%   dx/dt = A*x + B*u
%   y     = C*x + D*u
A = [(-gp1-g12-g13)/C1, g12/C1, g13/C1
     g12/C2, (-gp2-g12-g23-g2e)/C2, g23/C2
     g13/C3, g23/C3, (-gp3-g13-g23-g3e)/C3];

B = [1/C1; 0; 0];   % the heater acts on the tumor only

C = [1 0 0          % T1
     0 0 1];        % T3

D = [0; 0];         % heater power reaches the outputs only through the states

%% 3. Check against Simscape
assert(isequal(size(A), [3 3]), 'A is %dx%d, expected 3x3', size(A,1), size(A,2));
assert(isequal(size(B), [3 1]), 'B is %dx%d, expected 3x1', size(B,1), size(B,2));
assert(isequal(size(C), [2 3]), 'C is %dx%d, expected 2x3', size(C,1), size(C,2));
assert(isequal(size(D), [2 1]), 'D is %dx%d, expected 2x1', size(D,1), size(D,2));

plant = ss(A, B, C, D);

% Simulate the Simscape model with its own step and log the node temperatures.
% SimulationInput keeps these settings out of the .slx file.
mdl = 'hyperthermia_plant';
load_system(fullfile(here, [mdl '.slx']));
in = Simulink.SimulationInput(mdl);
in = in.setModelParameter('SimscapeLogType', 'all', 'SimscapeLogName', 'simlog', ...
                          'RelTol', '1e-6', 'MaxStep', '5');
out = sim(in);
log1 = out.simlog.Thermal_Mass1.T.series;
log3 = out.simlog.Thermal_Mass3.T.series;

t = (0:1:1800)';
[ts, iu] = unique(log1.time);
T1s = log1.values('K') - 273.15;   T3s = log3.values('K') - 273.15;
Tsim = interp1(ts, [T1s(iu) T3s(iu)], t);

% Same input for the linear model: P_step switched on at t = 1 s
u    = P_step*(t >= 1);
Tlin = T_a + lsim(plant, u, t, [], 'zoh');

err = max(abs(Tlin - Tsim));
fprintf('\nT1: end value %.3f C, Simscape %.3f C, max error %.1e C\n', Tlin(end,1), Tsim(end,1), err(1));
fprintf('T3: end value %.3f C, Simscape %.3f C, max error %.1e C\n', Tlin(end,2), Tsim(end,2), err(2));
if all(err < 0.01)
    fprintf('CHECK OK: the linear model matches Simscape\n');
else
    error('CHECK FAILED: the linear model does not match Simscape');
end

figure('Name', 'Linear model vs Simscape', 'Theme', 'light');
plot(t, Tsim, 'LineWidth', 2.5); hold on
plot(t, Tlin, 'k--', 'LineWidth', 1);
yline(T_target, ':', 'target');   yline(T_healthy_max, ':', 'healthy tissue limit');
grid on; xlabel('Time (s)'); ylabel('Temperature (°C)');
legend('T1 Simscape', 'T3 Simscape', 'linear model', 'Location', 'east');

%% 4. Transfer functions, poles, zeros, stability
G  = zpk(plant);
G1 = G(1);   % heater power -> tumor temperature rise [K/W]
G3 = G(2);   % heater power -> fat temperature rise [K/W]
disp('G1(s), power to tumor:'); G1 %#ok<NOPTS>
disp('G3(s), power to fat:');   G3 %#ok<NOPTS>

p = sort(pole(plant), 'descend');
fprintf('Poles [1/s]:         %s\n', num2str(p', '%.5f  '));
fprintf('Time constants [s]:  %s\n', num2str(-1./p', '%.1f  '));
fprintf('Zeros of G1 [1/s]:   %s\n', num2str(sort(zero(G1), 'descend')', '%.5f  '));
fprintf('Zeros of G3 [1/s]:   %s\n', num2str(sort(zero(G3), 'descend')', '%.5f  '));
fprintf('DC gain [K/W]:       G1 %.2f, G3 %.2f\n', dcgain(G1), dcgain(G3));
fprintf('Open loop stable:    %d\n', isstable(plant));

%% 5. Root locus, Bode, Nyquist
% Loop for all three: u = K*(reference - T1), so G1 is the plant in the loop.
figure('Name', 'Root locus of G1', 'Theme', 'light');
rlocus(G1);

figure('Name', 'Bode of G1 and G3', 'Theme', 'light');
bode(G1, G3); grid on; legend('G1 (tumor)', 'G3 (fat)');

figure('Name', 'Nyquist of G1', 'Theme', 'light');
nyquist(G1);

[Gm, Pm, ~, Wcp] = margin(G1);
fprintf('Margins with K = 1:  gain margin %.1f dB, phase margin %.1f deg at %.4f rad/s\n', ...
        20*log10(Gm), Pm, Wcp);
fprintf('Closed loop stable with K = 1: %d\n', isstable(feedback(G1, 1)));
