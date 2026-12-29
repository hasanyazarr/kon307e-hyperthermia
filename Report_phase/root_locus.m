figure('Color','w','Position',[100 100 900 500]);

rlocus(G1);
grid on;

title('Root Locus of G_1(s)');
xlabel('Real Axis (1/s)');
ylabel('Imaginary Axis (1/s)');

xlim([-0.04 0.002]);
ylim([-0.005 0.005]);

exportgraphics(gcf,'root_locus.png','Resolution',300);
