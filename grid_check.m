%% grid_check.m - three-node model against a 2D grid of the Pennes equation (KON 307E)
% Solves the Pennes equation of config.m on the full 10 cm x 10 cm domain and
% compares the region averages with the three-node model. Both models get the
% power that brings the mean tumor temperature to T_target.
% Run the whole file; config.m must be in the same folder.

here = fileparts(mfilename('fullpath'));
run(fullfile(here, 'config.m'));

%% Grid and tissue properties
h  = 0.5e-3;                              % m, cell size
dt = 2;                                   % s, time step (backward Euler)
t  = 0:dt:1800;
xc = (-dom.Lx/2 + h/2) : h : dom.Lx/2;    % m, cell centers
yc = (-dom.Ly/2 + h/2) : h : dom.Ly/2;
[X, Y] = ndgrid(xc, yc);
nx = numel(xc);   ny = numel(yc);   N = nx*ny;

s    = (1 + tanh(X/(dom.eps*dom.L)))/2;   % 0 in muscle, 1 in fat
mix  = @(m, f) m*(1 - s) + f*s;
k    = mix(muscle.k, fat.k);
rhoc = mix(muscle.rho*muscle.c, fat.rho*fat.c);
perf = mix(muscle.W, fat.W)*blood.c;

r     = hypot(X + geo.d, Y);              % distance from the heater center
tumor = r <= geo.r1;
ring  = r > geo.r1 & r <= geo.r2;
reg   = {tumor, ring & X < 0, ring & X > 0};   % regions of T1, T2, T3

%% Conduction matrix (finite volumes, harmonic mean of k at the faces)
id = reshape(1:N, nx, ny);
hm = @(a, b) 2*a.*b./(a + b)/h^2;
gx = hm(k(1:end-1,:), k(2:end,:));   ix = id(1:end-1,:);   jx = id(2:end,:);
gy = hm(k(:,1:end-1), k(:,2:end));   iy = id(:,1:end-1);   jy = id(:,2:end);
I = [ix(:); iy(:)];   J = [jx(:); jy(:)];   g = [gx(:); gy(:)];
K = sparse([I; J], [J; I], [g; g], N, N);
edge = zeros(nx, ny);                     % outer boundary held at 37 C
edge([1 end],:) = edge([1 end],:) + 2*k([1 end],:)/h^2;
edge(:,[1 end]) = edge(:,[1 end]) + 2*k(:,[1 end])/h^2;
M = spdiags(full(sum(K,2)) + edge(:) + perf(:), 0, N, N) - K;

%% Steady state, power scaled to a mean tumor temperature of T_target
q1   = tumor(:)/(nnz(tumor)*h^2*geo.Lz);  % W/m^3 for 1 W
x1W  = M\q1;
avg  = @(x, m) mean(x(m(:)));
Pgrid = (T_target - T_a)/avg(x1W, tumor);
Tss  = T_a + Pgrid*reshape(x1W, nx, ny);

%% Step response
Cdt = spdiags(rhoc(:)/dt, 0, N, N);
F   = decomposition(Cdt + M, 'chol', 'lower');
x   = zeros(N, 1);
Tgrid = T_a*ones(numel(t), 3);
for n = 2:numel(t)
    x = F\(Cdt*x + Pgrid*q1);
    Tgrid(n,:) = T_a + cellfun(@(m) avg(x, m), reg);
end

%% Three-node model at its own power for T1 = T_target
G  = @(c) c.k*c.A/c.L;
Kn = [1/n1.Rp + G(c12) + G(c13), -G(c12), -G(c13)
      -G(c12), 1/n2.Rp + G(c12) + G(c23) + G(c2e), -G(c23)
      -G(c13), -G(c23), 1/n3.Rp + G(c13) + G(c23) + G(c3e)];
Cn = [n1.m*muscle.c; n2.m*muscle.c; n3.m*fat.c];
node = ss(-Kn./Cn, [1/Cn(1); 0; 0], eye(3), 0);
dc    = dcgain(node);                     % K/W
Pnode = (T_target - T_a)/dc(1);
Tnode = T_a + Pnode*step(node, t);
Tnss  = T_a + Pnode*dc;

%% Results
t63 = @(T, Tend) interp1((T - T_a)/(Tend - T_a), t, 1 - exp(-1));
gss = cellfun(@(m) avg(Tss(:), m), reg);
fprintf('                      grid    3 nodes\n');
fprintf('Power [W]           %6.3f   %6.3f\n', Pgrid, Pnode);
for n = 1:3
    fprintf('T%d steady [C]       %6.2f   %6.2f\n', n, gss(n), Tnss(n));
end
for n = 1:3
    fprintf('T%d time to 63%% [s]  %6.0f   %6.0f\n', n, t63(Tgrid(:,n), gss(n)), t63(Tnode(:,n), Tnss(n)));
end
fprintf('Largest difference during the step [C]: %s\n', num2str(max(abs(Tgrid - Tnode)), '%.2f  '));
hot = ~tumor & Tss > T_healthy_max;
fprintf('Grid, tumor center:             %.2f C\n', max(Tss(tumor)));
fprintf('Grid, coolest point in tumor:   %.2f C\n', min(Tss(tumor)));
fprintf('Grid, hottest point in fat:     %.2f C\n', max(Tss(X > 0)));
fprintf('Grid, hottest healthy point:    %.2f C\n', max(Tss(~tumor)));
fprintf('Grid, healthy tissue above 41 C reaches r = %.1f mm (tumor edge %.1f mm)\n', ...
        1e3*max([r(hot); geo.r1]), 1e3*geo.r1);

%% Plots
figure('Name', 'Temperature map and nodes', 'Theme', 'light');
contourf(1e3*xc, 1e3*yc, Tss', T_a:0.25:44, 'LineStyle', 'none'); hold on
contour(1e3*xc, 1e3*yc, Tss', [1 1]*T_healthy_max, 'w--', 'LineWidth', 1.2);
a = linspace(0, 2*pi, 300);
plot(1e3*(-geo.d + geo.r1*cos(a)), 1e3*geo.r1*sin(a), 'k', 'LineWidth', 1.5);
plot(1e3*(-geo.d + geo.r2*cos(a)), 1e3*geo.r2*sin(a), 'k', 'LineWidth', 1);
xline(0, 'k-', 'LineWidth', 1);
text(-10, 0, 'T1', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
text(-22, 0, 'T2', 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', 'w');
text(  3, 0, 'T3', 'HorizontalAlignment', 'center', 'FontWeight', 'bold', 'Color', 'w');
text(-34, 24, 'muscle', 'HorizontalAlignment', 'center', 'Color', 'w');
text( 12, 24, 'fat', 'HorizontalAlignment', 'center', 'Color', 'w');
axis equal; xlim([-40 20]); ylim([-28 28]);
xlabel('x (mm)'); ylabel('y (mm)');
cb = colorbar; cb.Label.String = 'Temperature (°C)';

figure('Name', 'Grid vs three nodes', 'Theme', 'light');
co = lines(3);
for n = 1:3
    plot(t, Tgrid(:,n), 'Color', co(n,:), 'LineWidth', 2); hold on
    plot(t, Tnode(:,n), '--', 'Color', co(n,:), 'LineWidth', 1.2);
end
grid on; ylim([T_a T_target + 0.5]); xlabel('Time (s)'); ylabel('Temperature (°C)');
legend('T1 grid', 'T1 node', 'T2 grid', 'T2 node', 'T3 grid', 'T3 node', 'Location', 'east');
