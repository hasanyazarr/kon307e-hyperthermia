figure('Color','w','Position',[100 100 900 650]);

bode(G1,G3);
grid on;

legend('G_1(s) - Tumor','G_3(s) - Fat', ...
       'Location','southwest');

title('Bode Diagrams');

exportgraphics(gcf,'bode_diagram.png','Resolution',300);


K = 1;
L = K*G1;

[Gm,Pm,Wcg,Wcp] = margin(L);

fprintf('Gain Margin: %.2f dB\n',20*log10(Gm));
fprintf('Phase Margin: %.2f deg\n',Pm);
fprintf('Gain Crossover Frequency: %.4f rad/s\n',Wcp);

