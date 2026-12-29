%% Transfer Functions
s = tf('s');

den = (s+0.01185)*(s+0.008063)*(s+0.004671);

G1 = 0.1905*(s+0.007191)*(s+0.008160)/den;

G3 = 4.095e-4*(s+0.008889)/den;

%% Simulation Parameters
Ta = 37;
P_step = 0.20;
t = (0:0.1:1800)';

%% Transfer Function Responses
T1_tf = Ta + step(P_step*G1,t);
T3_tf = Ta + step(P_step*G3,t);

%% Simscape Responses
t1_sim = out.T1_simscape.Time;
T1_sim = squeeze(out.T1_simscape.Data);

t3_sim = out.T3_simscape.Time;
T3_sim = squeeze(out.T3_simscape.Data);

%% Maximum Temperature Differences

T1_interp = interp1(t,T1_tf,t1_sim,'pchip');
T3_interp = interp1(t,T3_tf,t3_sim,'pchip');

error_T1 = T1_sim - T1_interp;
error_T3 = T3_sim - T3_interp;

max_error_T1 = max(abs(error_T1));
max_error_T3 = max(abs(error_T3));

%% Comparison Figure
figure('Color','w','Position',[100 100 1000 750]);

% Tumor temperature
subplot(2,1,1);

plot(t1_sim,T1_sim,'b','LineWidth',2);
hold on;
plot(t,T1_tf,'r--','LineWidth',1.5);

grid on;
xlabel('Time (s)');
ylabel('Temperature (°C)');
title('Tumor Temperature (T_1)');

legend('Simscape Model','Transfer Function Model', ...
       'Location','southeast');

xlim([0 1800]);

% Fat temperature
subplot(2,1,2);

plot(t3_sim,T3_sim,'b','LineWidth',2);
hold on;
plot(t,T3_tf,'r--','LineWidth',1.5);

grid on;
xlabel('Time (s)');
ylabel('Temperature (°C)');
title('Fat Temperature (T_3)');

legend('Simscape Model','Transfer Function Model', ...
       'Location','southeast');

xlim([0 1800]);

sgtitle('Model Verification for a 0.20 W Step Input');

%% Display Results
fprintf('\nMODEL VERIFICATION RESULTS\n');

fprintf('\nTumor Temperature:\n');
fprintf('Simscape final value: %.4f °C\n',T1_sim(end));
fprintf('TF final value: %.4f °C\n',T1_tf(end));
fprintf('Maximum difference: %.6f °C\n',max_error_T1);

fprintf('\nFat Temperature:\n');
fprintf('Simscape final value: %.4f °C\n',T3_sim(end));
fprintf('TF final value: %.4f °C\n',T3_tf(end));
fprintf('Maximum difference: %.6f °C\n',max_error_T3);

%% Export Figure
exportgraphics(gcf,'model_verification.png', ...
              'Resolution',300);