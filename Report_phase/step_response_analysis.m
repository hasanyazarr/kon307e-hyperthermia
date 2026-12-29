%% Open-Loop Step Response Analysis

Ta = 37;
P_step = 0.2;
t = (0:0.1:1800)';

% Temperature deviations
theta1 = step(P_step*G1,t);
theta3 = step(P_step*G3,t);

% DC gains
K1 = dcgain(G1);
K3 = dcgain(G3);

% Steady-state temperatures
T1_ss = Ta + P_step*K1;
T3_ss = Ta + P_step*K3;

% Time-domain characteristics
info1 = stepinfo(theta1,t,P_step*K1, ...
    'SettlingTimeThreshold',0.02);

info3 = stepinfo(theta3,t,P_step*K3, ...
    'SettlingTimeThreshold',0.02);

% Time to reach 41 °C
T1 = Ta + theta1;

idx = find(T1 >= 41,1,'first');
t41 = t(idx);

% Performance table
Parameter = {
    'DC Gain (K/W)';
    'Rise Time (s)';
    'Settling Time (s)';
    'Overshoot (%)';
    'Steady-State Temperature (°C)'
};

Tumor = [
    K1;
    info1.RiseTime;
    info1.SettlingTime;
    info1.Overshoot;
    T1_ss
];

Fat = [
    K3;
    info3.RiseTime;
    info3.SettlingTime;
    info3.Overshoot;
    T3_ss
];

Results = table(Parameter,Tumor,Fat);
disp(Results);

fprintf('Time to reach 41 °C: %.2f s\n',t41);