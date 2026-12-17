%% =======================================================================
%  ELEN401 - Optimization (BE Track)
%  ASSIGNMENT 2 : Constrained optimization with MATLAB's  fmincon
%
%  Prepared by : Mario Makhlouta (A2220007)  &  Nancy Dahdah (A2211690)
%  Instructor  : Dr. Issam Dagher
%
%  WHAT THIS SCRIPT DOES (big picture)
%  -----------------------------------
%  Example 1 : minimize f(x) = -x1*x2*x3  subject to  0 <= x1 + 2x2 + 2x3 <= 72
%              -> LINEAR inequality constraints  (passed to fmincon as A, b)
%  Example 2 : minimize f(x) = exp(x1)*(4x1^2 + 2x2^2 + 4x1x2 + 2x2 + 1)
%              subject to  1.5 + x1x2 - x1 - x2 <= 0   and   -x1x2 <= 10
%              -> NONLINEAR inequality constraints (passed through an M-file)
%
%  For each example the script
%     1) runs fmincon exactly as written in the handout,
%     2) runs it again with options (SQP algorithm, iteration display,
%        tight tolerances, iteration history),
%     3) VERIFIES the answer with the optimality (KKT) conditions,
%     4) draws the graphs used in the report.
%
%  REQUIREMENTS : MATLAB with the Optimization Toolbox (for fmincon).
%  HOW TO RUN   : put this file in a folder, press "Run" (or type
%                 optimization_assignment_2 in the Command Window).
%                 PNG figures are saved in the same folder (see saveFigs).
%
%  NOTE : the functions myfun, objfun, confun and savePath are LOCAL
%         FUNCTIONS written at the very END of this file (MATLAB requires
%         local functions to come after all the script commands).
% ========================================================================

clc; clear; close all;

saveFigs = true;     % true  -> every figure is also saved as a PNG file


%% ========================================================================
%  EXAMPLE 1  -  Linear inequality constraints
%  minimize  f(x) = -x1*x2*x3      s.t.   0 <= x1 + 2*x2 + 2*x3 <= 72
%  start     x0 = [10 10 10]'
% ========================================================================
disp('=====================================================================')
disp(' EXAMPLE 1 :  min -x1*x2*x3   s.t.  0 <= x1 + 2x2 + 2x3 <= 72')
disp('=====================================================================')

% ---- STEP 1 : rewrite the double inequality in the form  A*x <= b -------
%   0 <= x1+2x2+2x3   is the same as   -x1 - 2x2 - 2x3 <= 0      (row 1)
%        x1+2x2+2x3 <= 72                                          (row 2)
A  = [-1 -2 -2;
       1  2  2];
b  = [ 0;
      72];
x0 = [10; 10; 10];          % starting guess given in the handout

% ---- STEP 2 : call fmincon exactly like the handout ---------------------
%   fmincon(fun, x0, A, b)  ->  no equality constraints, no bounds,
%   no nonlinear constraints, default options.
disp('--- (a) call exactly as in the handout:  [x,fval] = fmincon(@myfun,x0,A,b)')
[x, fval] = fmincon(@myfun, x0, A, b)

% ---- STEP 3 : same problem, but with options so that we can study it ----
%   'Algorithm','sqp'   -> Sequential Quadratic Programming (the algorithm
%                          named in the handout; new MATLAB releases use
%                          'interior-point' by default, both give the same
%                          answer here)
%   Display 'iter'      -> prints one line per iteration
%   *Tolerance          -> very tight, so the printed digits are clean
%   OutputFcn           -> our function savePath stores every iterate x_k
tolOpts = {'OptimalityTolerance', 1e-10, 'StepTolerance', 1e-12, ...
           'ConstraintTolerance', 1e-10};
opts1 = optimoptions('fmincon', 'Algorithm', 'sqp', 'Display', 'iter', ...
                     tolOpts{:}, 'OutputFcn', @savePath);

disp(' ')
disp('--- (b) same call with options (iteration table below)')
[xs, fs, flag1, out1, lam1] = fmincon(@myfun, x0, A, b, [], [], [], [], [], opts1);
path1 = pathHist;           % iterates stored by savePath (one row per iteration)

fprintf('\nRESULT  x*   = [%.6f  %.6f  %.6f]\n', xs);
fprintf('        f*   = %.6f      (volume = %.4f)\n', fs, -fs);
fprintf('        exitflag = %d   iterations = %d   f-evaluations = %d\n', ...
        flag1, out1.iterations, out1.funcCount);
fprintf('        A*x - b  = [%.3e  %.3e]   (<= 0 means feasible)\n', A*xs - b);
fprintf('        Lagrange multipliers (lambda.ineqlin) = [%.4f  %.4f]\n', lam1.ineqlin);

% ---- STEP 4 : VERIFY with the KKT conditions ---------------------------
%   Lagrangian:  L = f(x) + mu' * (A*x - b),   KKT:
%     (i)   grad f(x*) + A' * mu = 0           (stationarity)
%     (ii)  A*x* <= b                         (feasibility)
%     (iii) mu >= 0                           (dual feasibility)
%     (iv)  mu_i * (A*x* - b)_i = 0           (complementary slackness)
disp(' ')
disp('--- KKT verification for Example 1')
g   = [-xs(2)*xs(3); -xs(1)*xs(3); -xs(1)*xs(2)];  % gradient of f at x*
act = find(abs(A*xs - b) < 1e-5);                   % ACTIVE constraints
muAct = -(A(act,:)') \ g;                           % solve g + Aact'*mu = 0
resid = g + A(act,:)' * muAct;                      % should be ~ 0
fprintf('grad f(x*)        = [%.3f  %.3f  %.3f]\n', g);
fprintf('active constraint = row %d of A   (x1 + 2x2 + 2x3 = 72)\n', act);
fprintf('multiplier mu     = %.4f   (>= 0, so KKT (iii) holds)\n', muAct);
fprintf('stationarity residual ||grad f + A''mu|| = %.2e\n', norm(resid));
fprintf('the other constraint (x1+2x2+2x3 >= 0) is inactive: value %.2f > 0, mu = 0\n', ...
        sum([1 2 2].*xs'));

% second-order sufficient condition on the tangent space of the active set
H  = [ 0     -xs(3) -xs(2);
      -xs(3)  0     -xs(1);
      -xs(2) -xs(1)  0   ];       % Hessian of f at x*  (constraints are linear)
Z  = null(A(act,:));              % basis of directions that keep x1+2x2+2x3 = 72
ev = eig(Z' * H * Z);
fprintf('eigenvalues of the reduced Hessian Z''*H*Z = [%.4f  %.4f]\n', ev);
if all(ev > 0)
    disp('-> positive definite on the tangent space: SOSC holds, x* is a STRICT LOCAL MINIMUM')
end

% ---- analytic proof of the optimum (AM-GM inequality) -------------------
%   For x1,x2,x3 >= 0 :   x1*(2x2)*(2x3) <= ((x1+2x2+2x3)/3)^3 <= 24^3
%   so  x1*x2*x3 <= 24^3/4 = 3456,  with equality when x1 = 2x2 = 2x3 = 24.
fprintf('\nAM-GM upper bound on the volume: 24^3/4 = %d  (matches -f* = %.1f)\n', ...
        24^3/4, -fs);

% ---- the problem as written has NO lower bound on f ---------------------
%   x1,x2 negative and x3 positive can make -x1*x2*x3 as negative as we like
%   while still satisfying 0 <= x1 + 2x2 + 2x3 <= 72.
xc = [-100; -100; 150];
fprintf('\nCounter-example x = [%d %d %d]: A*x-b = [%d %d] (feasible), f(x) = %d  < %d\n', ...
        xc, A*xc - b, myfun(xc), round(fs));
disp('=> without sign bounds the problem is unbounded below; fmincon finds the')
disp('   LOCAL minimum in the positive octant (the physically meaningful box).')

% ---- adding the natural bounds x >= 0 (lb) -----------------------------
optsQ = optimoptions('fmincon', 'Algorithm', 'sqp', 'Display', 'off', tolOpts{:});
lb = zeros(3,1);
[xb, fb] = fmincon(@myfun, x0, A, b, [], [], lb, [], [], optsQ);
fprintf('\nWith lb = [0 0 0]: x = [%.4f %.4f %.4f], f = %.4f  (same optimum)\n', xb, fb);

% ---- different starting points (bounded problem) ------------------------
starts1 = [10 1 30 2 5 0.5;
           10 1  5 30 2 20;
           10 1  2  4 30 3];            % each COLUMN is one starting point
fprintf('\nMulti-start (with lb = 0):\n');
for k = 1:size(starts1, 2)
    [xk, fk] = fmincon(@myfun, starts1(:,k), A, b, [], [], lb, [], [], optsQ);
    fprintf('  x0 = [%5.1f %5.1f %5.1f]  ->  x = [%8.4f %8.4f %8.4f]   f = %10.4f\n', ...
            starts1(:,k), xk, fk);
end

% ---- FIGURES for Example 1 ---------------------------------------------
% On the active plane x1 = 72 - 2x2 - 2x3 the problem has only 2 unknowns:
%     V(x2,x3) = x1*x2*x3 = x2*x3*(72 - 2x2 - 2x3)
[X2g, X3g] = meshgrid(linspace(0, 36, 181));
X1g = 72 - 2*X2g - 2*X3g;
Vg  = X1g .* X2g .* X3g;
Vg(X1g < 0) = NaN;                      % keep the feasible triangle (x1 >= 0)

figure('Name', 'Ex1 - 3D surface');
surf(X2g, X3g, Vg, 'EdgeColor', 'none'); colormap(parula); colorbar; hold on
plot3(xs(2), xs(3), -fs + 150, 'r*', 'MarkerSize', 14, 'LineWidth', 2);
xlabel('x_2'); ylabel('x_3'); zlabel('V = x_1 x_2 x_3');
title('Example 1 - volume on the active plane x_1 + 2x_2 + 2x_3 = 72');
view(-58, 28); grid on; hold off
if saveFigs, saveas(gcf, 'A2_ex1_surface.png'); end

figure('Name', 'Ex1 - contour');
contourf(X2g, X3g, Vg, 18); colorbar; hold on
plot([0 36], [36 0], 'r--', 'LineWidth', 2);          % edge  x1 = 0
plot(xs(2), xs(3), 'r*', 'MarkerSize', 14, 'LineWidth', 2);
text(xs(2) + 2, xs(3) - 3, 'x^* : x_2 = x_3 = 12', 'Color', 'w', 'FontWeight', 'bold');
xlabel('x_2'); ylabel('x_3'); axis equal tight
title('Example 1 - contour of V(x_2,x_3) on the feasible triangle'); hold off
if saveFigs, saveas(gcf, 'A2_ex1_contour.png'); end

figure('Name', 'Ex1 - start vs solution');
subplot(1,3,1); bar([x0 xs]); set(gca, 'XTickLabel', {'x1','x2','x3'});
legend('start x_0', 'solution x^*', 'Location', 'northwest'); title('Variables');
subplot(1,3,2); bar([sum([1 2 2].*x0'), sum([1 2 2].*xs')]); hold on
plot([0.5 2.5], [72 72], 'r--'); set(gca, 'XTickLabel', {'x_0','x^*'});
title('x_1 + 2x_2 + 2x_3  (limit 72)'); hold off
subplot(1,3,3); bar([myfun(x0), fs]); set(gca, 'XTickLabel', {'x_0','x^*'});
title('Objective f = -x_1 x_2 x_3');
if saveFigs, saveas(gcf, 'A2_ex1_compare.png'); end

figure('Name', 'Ex1 - convergence');
nIt = size(path1, 1);
plot(0:nIt-1, prod(path1, 2), '-o', 'LineWidth', 1.5); hold on
plot([0 nIt-1], [3456 3456], 'r--');
xlabel('iteration'); ylabel('V = x_1 x_2 x_3 at the iterate');
title('Example 1 - the volume increases to 3456 (f decreases to -3456)'); grid on; hold off
if saveFigs, saveas(gcf, 'A2_ex1_convergence.png'); end


%% ========================================================================
%  EXAMPLE 2  -  Nonlinear inequality constraints
%  minimize  f(x) = exp(x1)*(4x1^2 + 2x2^2 + 4x1x2 + 2x2 + 1)
%  s.t.      c1(x) = 1.5 + x1*x2 - x1 - x2 <= 0
%            c2(x) = -x1*x2 - 10           <= 0
%  start     x0 = [-1 -1]'
% ========================================================================
disp(' ')
disp('=====================================================================')
disp(' EXAMPLE 2 :  min exp(x1)*(4x1^2+2x2^2+4x1x2+2x2+1)  s.t. c1<=0, c2<=0')
disp('=====================================================================')

x0 = [-1; -1];
[c0, ~] = confun(x0);
fprintf('At the start x0: c1 = %.2f, c2 = %.2f  ->  x0 is NOT feasible (c1 > 0);\n', c0);
disp('fmincon does not need a feasible start.')

% ---- (a) the call written in the handout --------------------------------
%   fmincon(fun, x0, A, b, Aeq, beq, lb, ub, nonlcon)
%   There are no linear constraints and no bounds, hence 6 empty arrays [].
disp(' ')
disp('--- (a) call exactly as in the handout')
[x, fval] = fmincon(@objfun, x0, [], [], [], [], [], [], @confun)

% ---- (b) same call with options and iteration history -------------------
opts2 = optimoptions('fmincon', 'Algorithm', 'sqp', 'Display', 'iter', ...
                     tolOpts{:}, 'OutputFcn', @savePath);
disp(' ')
disp('--- (b) same call with options (iteration table below)')
[xs, fs, flag2, out2, lam2] = fmincon(@objfun, x0, [], [], [], [], [], [], @confun, opts2);
path2 = pathHist;

[cs, ~] = confun(xs);
fprintf('\nRESULT  x*  = [%.6f  %.6f]\n', xs);
fprintf('        f*  = %.8f\n', fs);
fprintf('        c1(x*) = %.3e,  c2(x*) = %.3e   -> BOTH constraints are active (= 0)\n', cs);
fprintf('        exitflag = %d   iterations = %d   f-evaluations = %d\n', ...
        flag2, out2.iterations, out2.funcCount);
fprintf('        Lagrange multipliers (lambda.ineqnonlin) = [%.6f  %.6f]\n', lam2.ineqnonlin);

% ---- the optimum can also be found by PURE ALGEBRA ----------------------
%   If c1 = 0 and c2 = 0 then   x1*x2 = -10   and   x1 + x2 = 1.5 + x1*x2 = -8.5
%   so x1 and x2 are the two roots of   t^2 + 8.5 t - 10 = 0.
r  = roots([1 8.5 -10]);
xa = [min(r); max(r)];           % x1 = small root,  x2 = large root
fprintf('\nAlgebraic vertex (roots of t^2+8.5t-10=0): x = [%.6f  %.6f],  f = %.8f\n', ...
        xa, objfun(xa));
fprintf('The other root ordering gives x = [%.4f  %.4f] with f = %.2f (much worse).\n', ...
        xa(2), xa(1), objfun([xa(2); xa(1)]));

% ---- KKT verification ----------------------------------------------------
%   L = f + mu1*c1 + mu2*c2 ,   KKT :  grad f + mu1*grad c1 + mu2*grad c2 = 0
%   mu >= 0,  c <= 0,  mu_i*c_i = 0
disp(' ')
disp('--- KKT verification for Example 2')
e  = exp(xs(1));
qv = 4*xs(1)^2 + 2*xs(2)^2 + 4*xs(1)*xs(2) + 2*xs(2) + 1;
gf = [ e*(qv + 8*xs(1) + 4*xs(2));          % df/dx1
       e*(4*xs(2) + 4*xs(1) + 2) ];         % df/dx2
Gc = [ xs(2)-1, -xs(2);                     % columns: grad c1 , grad c2
       xs(1)-1, -xs(1) ];
muK = -Gc \ gf;                             % solve  gf + Gc*mu = 0
fprintf('grad f(x*)  = [%.6f  %.6f]\n', gf);
fprintf('grad c1(x*) = [%.4f  %.4f]\n', Gc(:,1));
fprintf('grad c2(x*) = [%.4f  %.4f]\n', Gc(:,2));
fprintf('multipliers solved by hand: mu1 = %.6f, mu2 = %.6f  (both > 0)\n', muK);
fprintf('stationarity residual ||grad f + Gc*mu|| = %.2e\n', norm(gf + Gc*muK));
disp('Two independent active constraints in 2 variables -> the feasible tangent')
disp('space is {0}; with mu > 0 this is a STRICT local minimum (vertex solution).')

% ---- grid check : is this the GLOBAL minimum over the feasible set? ------
[P1, P2] = meshgrid(linspace(-12, 6, 1801), linspace(-14, 14, 2801));
Fg  = exp(P1) .* (4*P1.^2 + 2*P2.^2 + 4*P1.*P2 + 2*P2 + 1);
C1g = 1.5 + P1.*P2 - P1 - P2;
C2g = -P1.*P2 - 10;
feas = (C1g <= 0) & (C2g <= 0);
Fm = Fg;  Fm(~feas) = Inf;
[fgrid, ig] = min(Fm(:));
fprintf('\nDense grid over the feasible set: min f = %.5f at (%.3f, %.3f)\n', ...
        fgrid, P1(ig), P2(ig));
Fm2 = Fm;  Fm2(P1 <= 1) = Inf;               % lower-right feasible branch only
[f2g, i2] = min(Fm2(:));
fprintf('Best value in the lower-right branch (x1 > 1): f = %.4f near (%.3f, %.3f)\n', ...
        f2g, P1(i2), P2(i2));

% ---- multi-start : 7 x 7 grid of starting points --------------------------
sx = linspace(-11, 4, 7);   sy = linspace(-11, 11, 7);
res = zeros(numel(sx)*numel(sy), 3);        % [x1_start  x2_start  category]
n = 0;
for ia = 1:numel(sx)
    for ib = 1:numel(sy)
        n = n + 1;
        s0 = [sx(ia); sy(ib)];
        cat = 0;                             % 0 = failed / invalid
        try
            [xq, fq, flq] = fmincon(@objfun, s0, [], [], [], [], [], [], @confun, optsQ);
            [cq, ~] = confun(xq);
            if flq > 0 && all(cq < 1e-6)
                if abs(fq - fs) < 1e-3,       cat = 1;      % global minimum
                elseif abs(fq - 3.0608) < 1e-2, cat = 2;    % second local minimum
                else,                           cat = 3;    % something else
                end
            end
        catch
            cat = 0;
        end
        res(n,:) = [s0' cat];
    end
end
fprintf('\nMulti-start from %d points: global x* = %d, 2nd local min = %d, other = %d, failed = %d\n', ...
        n, sum(res(:,3)==1), sum(res(:,3)==2), sum(res(:,3)==3), sum(res(:,3)==0));

% ---- FIGURES for Example 2 ---------------------------------------------
LF = log10(max(Fg, 1e-12));   LF(~feas) = NaN;     % colour only the feasible set

figure('Name', 'Ex2 - feasible region and iterations');
contourf(P1, P2, LF, -2:0.5:5); colorbar; hold on
contour(P1, P2, C1g, [0 0], 'r', 'LineWidth', 2);   % boundary c1 = 0
contour(P1, P2, C2g, [0 0], 'b', 'LineWidth', 2);   % boundary c2 = 0
plot(x0(1), x0(2), 'ks', 'MarkerFaceColor', 'k', 'MarkerSize', 9);
plot(path2(:,1), path2(:,2), 'k.-', 'LineWidth', 1);
plot(xs(1), xs(2), 'r*', 'MarkerSize', 16, 'LineWidth', 2);
plot(0.5, -1, 'wx', 'MarkerSize', 10, 'LineWidth', 2);
xlim([-12 5]); ylim([-11 12]);
xlabel('x_1'); ylabel('x_2');
title('Example 2 - log_{10} f on the feasible region, iterations of fmincon');
legend({'', 'c_1 = 0', 'c_2 = 0', 'start x_0', 'iterates', 'solution x^*', ...
        'unconstrained min (infeasible)'}, 'Location', 'southwest'); hold off
if saveFigs, saveas(gcf, 'A2_ex2_region.png'); end

figure('Name', 'Ex2 - KKT geometry');
hold on
xx = linspace(xs(1), -6, 200);                       % feasible wedge near x*
fill([xx fliplr(xx)], [-10./xx fliplr(1 + 0.5./(1 - xx))], [0.78 0.91 0.78], ...
     'EdgeColor', 'none');
xz = linspace(-13, -6, 400);
plot(xz, 1 + 0.5./(1 - xz), 'r', 'LineWidth', 2);    % c1 = 0   (x2 = 1 + 0.5/(1-x1))
plot(xz(xz < 0), -10./xz(xz < 0), 'b', 'LineWidth', 2);   % c2 = 0   (x2 = -10/x1)
v1 =  Gc(:,1)/norm(Gc(:,1))*1.6;                      % arrows are normalised
v2 =  Gc(:,2)/norm(Gc(:,2))*1.6;
v3 = -gf/norm(gf)*1.6;
quiver(xs(1), xs(2), v1(1), v1(2), 0, 'r', 'LineWidth', 2.2, 'MaxHeadSize', 0.6);
quiver(xs(1), xs(2), v2(1), v2(2), 0, 'b', 'LineWidth', 2.2, 'MaxHeadSize', 0.6);
quiver(xs(1), xs(2), v3(1), v3(2), 0, 'k', 'LineWidth', 2.2, 'MaxHeadSize', 0.6);
plot(xs(1), xs(2), 'r*', 'MarkerSize', 16, 'LineWidth', 2);
text(xs(1)+0.1, xs(2)-1.1, 'grad c_1', 'Color', 'r', 'FontWeight', 'bold');
text(xs(1)+0.1, xs(2)+1.7, 'grad c_2', 'Color', 'b', 'FontWeight', 'bold');
text(xs(1)-3.2, xs(2)+0.6, '-grad f (leaves the wedge)', 'FontWeight', 'bold');
axis equal; xlim([-13 -6]); ylim([-1.5 3.5]);
xlabel('x_1'); ylabel('x_2');
title('Example 2 - KKT geometry at x^* (arrows normalised, directions only)'); hold off
if saveFigs, saveas(gcf, 'A2_ex2_kkt.png'); end

figure('Name', 'Ex2 - 3D feasible surface');
[Q1, Q2] = meshgrid(linspace(-10, 3, 330), linspace(-10, 10, 330));
Z3 = exp(Q1) .* (4*Q1.^2 + 2*Q2.^2 + 4*Q1.*Q2 + 2*Q2 + 1);
Z3 = min(max(log10(max(Z3, 1e-12)), -2), 4);
Z3((1.5 + Q1.*Q2 - Q1 - Q2 > 0) | (-Q1.*Q2 - 10 > 0)) = NaN;
surf(Q1, Q2, Z3, 'EdgeColor', 'none'); colormap(flipud(parula)); hold on
plot3(xs(1), xs(2), log10(fs), 'r*', 'MarkerSize', 14, 'LineWidth', 2);
xlabel('x_1'); ylabel('x_2'); zlabel('log_{10} f(x)');
title('Example 2 - objective over the feasible region only');
view(-125, 30); grid on; hold off
if saveFigs, saveas(gcf, 'A2_ex2_surface.png'); end

figure('Name', 'Ex2 - multi-start');
hold on
contourf(P1, P2, double(feas), [0.5 0.5], 'LineStyle', 'none'); colormap([0.9 0.97 0.9; 0.9 0.97 0.9]);
contour(P1, P2, C1g, [0 0], 'r', 'LineWidth', 1.6);
contour(P1, P2, C2g, [0 0], 'b', 'LineWidth', 1.6);
mk  = {'r*', 'bo', 'ms', 'kx'};                 % marker for category 1,2,3,0
lab = {'-> global x*', '-> 2nd local min', '-> other', 'failed'};
cats = [1 2 3 0];
for q = 1:4
    idx = res(:,3) == cats(q);
    if any(idx)
        plot(res(idx,1), res(idx,2), mk{q}, 'MarkerSize', 10, ...
             'LineWidth', 1.5, 'DisplayName', lab{q});
    end
end
legend('show', 'Location', 'southoutside', 'Orientation', 'horizontal');
xlim([-12 5]); ylim([-11.5 12]);
xlabel('x_1 of the start'); ylabel('x_2 of the start');
title('Example 2 - result of fmincon from 49 starting points');
hold off
if saveFigs, saveas(gcf, 'A2_ex2_multistart.png'); end


%% ========================================================================
%  SUMMARY
% ========================================================================
disp(' ')
disp('=====================================================================')
disp(' SUMMARY')
disp('=====================================================================')
fprintf('Example 1 : x* = [24 12 12],        f* = -3456   (handout: -3.456e+03)\n');
fprintf('Example 2 : x* = [%.4f %.4f],  f* = %.4f  (handout: x = -9.54, 1.04)\n', xs, fs);
disp('Figures were saved as A2_*.png in the current folder (if saveFigs = true).')


%% ========================================================================
%  LOCAL FUNCTIONS  (must stay at the end of the file)
% ========================================================================

function f = myfun(x)
% MYFUN  Objective of Example 1.   f(x) = -x1*x2*x3
%   Minimizing -x1*x2*x3 is the same as MAXIMIZING the volume x1*x2*x3.
    f = -x(1)*x(2)*x(3);
end

function f = objfun(x)
% OBJFUN  Objective of Example 2.
%   f(x) = exp(x1) * (4*x1^2 + 2*x2^2 + 4*x1*x2 + 2*x2 + 1)
    f = exp(x(1)) * (4*x(1)^2 + 2*x(2)^2 + 4*x(1)*x(2) + 2*x(2) + 1);
end

function [c, ceq] = confun(x)
% CONFUN  Nonlinear constraints of Example 2, in the form fmincon expects:
%     c(x)   <= 0   (inequalities)      ceq(x) = 0   (equalities)
%   1.5 + x1*x2 - x1 - x2 <= 0   ->  first row of c
%   -x1*x2 <= 10  <=>  -x1*x2 - 10 <= 0  ->  second row of c
    c   = [ 1.5 + x(1)*x(2) - x(1) - x(2);
           -x(1)*x(2) - 10 ];
    ceq = [];                     % there are no equality constraints
end

function stop = savePath(x, optimValues, state) %#ok<INUSL>
% SAVEPATH  Output function: records every iterate x_k chosen by fmincon.
%   fmincon calls it with state = 'init' (once, at the start),
%   'iter' (after every iteration) and 'done' (at the end).
%   At the end the whole history is copied to the base workspace as pathHist
%   (one row per iteration).
    persistent store
    stop = false;                 % never ask fmincon to stop early
    switch state
        case 'init'
            store = x(:)';
        case 'iter'
            store = [store; x(:)'];
        case 'done'
            assignin('base', 'pathHist', store);
    end
end
