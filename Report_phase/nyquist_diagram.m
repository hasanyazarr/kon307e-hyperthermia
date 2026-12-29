figure('Color','w','Position',[100 100 900 550]);

nyquist(L);
grid on;

title('Nyquist Diagram of G_1(s), K = 1');

exportgraphics(gcf,'nyquist_diagram.png','Resolution',300);