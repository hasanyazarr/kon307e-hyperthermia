figure('Color','w','Position',[100 100 1000 450]);

subplot(1,2,1);
pzmap(G1);
grid on;
title('Pole-Zero Map of G_1(s)');

subplot(1,2,2);
pzmap(G3);
grid on;
title('Pole-Zero Map of G_3(s)');

disp('Poles of G1:');
pole(G1)

disp('Zeros of G1:');
zero(G1)

disp('Poles of G3:');
pole(G3)

disp('Zeros of G3:');
zero(G3)

disp('Open-loop stability:');
isstable(G1)
isstable(G3)

exportgraphics(gcf,'pole_zero_map.png','Resolution',300);