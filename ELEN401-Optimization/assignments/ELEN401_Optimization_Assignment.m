%% ======================================================================
%  ELEN401 - Optimization (BE Track)
%  Assignment: Stationary Points - Classification by Mesh/Contour Plots
%  and by the Eigenvalues of the Hessian Matrix
%
%  Prepared by: Mario Makhlouta & Nancy Dahdah
%
%  WHAT THIS SCRIPT DOES (big picture):
%   Part I   -> plots 4 given quadratic functions (3D mesh + contour)
%               and classifies their single stationary point by hand/eye
%   Part II  -> plots a quartic function, SOLVES for all stationary
%               points symbolically (grad f = 0), classifies each one
%               using the Hessian eigenvalues, and marks them on the
%               contour plot so the global min / local min / saddle
%               can be identified visually AND mathematically.
%   Part III -> same idea, but this function has an entire LINE of
%               stationary points (a weak minimum), not just isolated
%               points - the script shows this both symbolically and
%               graphically.
% ========================================================================

clc; clear; close all;


%% ========================================================================
%  PART I - Four quadratic forms f(x1,x2) = constant matrix quadratic form
%  For every quadratic f = x'*A*x, the ONLY stationary point is x=(0,0)
%  (because grad f = 2*A*x = 0 has x=0 as its only solution whenever A is
%  invertible). So here we do not need "solve" - we only need to plot and
%  classify (0,0) using the Hessian = 2*A.
% ========================================================================

% Build a numeric grid once and reuse it for all 4 sub-plots
x1v = linspace(-3, 3, 60);
x2v = linspace(-3, 3, 60);
[X1, X2] = meshgrid(x1v, x2v);

% ---- (a) f = x1^2 + x2^2  --------------------------------------------
Fa = X1.^2 + X2.^2;
% Hessian of x1^2+x2^2 is constant: H = [2 0; 0 2]  -> eig = [2 2] (both >0)
% => STRICT MINIMUM at (0,0)
plotSurfAndContour(X1, X2, Fa, 'I(a)  f = x_1^2 + x_2^2', 0, 0, 'STRICT MIN');

% ---- (b) f = x1^2 + x1*x2 + x2^2  -------------------------------------
Fb = X1.^2 + X1.*X2 + X2.^2;
% H = [2 1; 1 2] -> eig = [1 3] (both >0) => STRICT MINIMUM at (0,0)
plotSurfAndContour(X1, X2, Fb, 'I(b)  f = x_1^2 + x_1x_2 + x_2^2', 0, 0, 'STRICT MIN');

% ---- (c) f = -1/4 x1^2 - 3/2 x1*x2 - 1/4 x2^2  ------------------------
Fc = -0.25*X1.^2 - 1.5*X1.*X2 - 0.25*X2.^2;
% H = [-0.5 -1.5; -1.5 -0.5] -> eig = [1 -2] (mixed signs) => SADDLE at (0,0)
plotSurfAndContour(X1, X2, Fc, 'I(c)  f = -0.25x_1^2 -1.5x_1x_2 -0.25x_2^2', 0, 0, 'SADDLE');

% ---- (d) f = 1/2 x1^2 - x1*x2 + 1/2 x2^2  -----------------------------
Fd = 0.5*X1.^2 - X1.*X2 + 0.5*X2.^2;
% H = [1 -1; -1 1] -> eig = [0 2]. One eigenvalue is exactly zero, so the
% Hessian is only POSITIVE SEMI-DEFINITE (not strictly positive definite).
% This means the curvature vanishes along the eigenvector for eig=0,
% which turns out to be the direction (1,1) i.e. the whole line x1=x2.
% => WEAK MINIMUM along the entire line x1 = x2 (every point on that
%    line gives f = 0, so none of them is "strictly" better than another)
plotSurfAndContour(X1, X2, Fd, 'I(d)  f = 0.5x_1^2 - x_1x_2 + 0.5x_2^2', 0, 0, 'WEAK MIN (line x1=x2)');


%% ========================================================================
%  PART II - f(x1,x2) = (x2-x1)^4 + 8*x1*x2 - x1 + x2 + 3
%  This function is NOT quadratic, so it can have several stationary
%  points. We find them symbolically with "solve", then classify EACH one
%  using the sign of the Hessian eigenvalues at that point.
% ========================================================================

syms X1s X2s real                     % symbolic variables (named with 's'
                                       % suffix so they never collide with
                                       % the numeric X1, X2 grids above)

f2 = (X2s - X1s)^4 + 8*X1s*X2s - X1s + X2s + 3;

% ---- Gradient (FONC: grad f = 0) --------------------------------------
g1 = diff(f2, X1s);     % df/dx1
g2 = diff(f2, X2s);     % df/dx2

% ---- Solve grad f = 0 for ALL stationary points -----------------------
% This system is really a cubic in disguise (after eliminating one
% variable by hand, you get 32*x1^3 - 8*x1 - 1 = 0, which has THREE real
% roots). IMPORTANT MATLAB QUIRK: because this system is polynomial,
% vpasolve recognises that and returns ALL roots it can find EVERY time
% you call it - even when you give it a single starting guess. That
% means each call below can come back with 1 row OR all 3 rows, so we
% cannot pre-allocate "one row per call". Instead we simply CONCATENATE
% whatever each call returns, then remove duplicate rows at the end.
guesses = [ 0.5 -0.5;
           -0.1  0.1;
           -0.4  0.4];
xStar = [];                                   % grow this, don't preallocate
for k = 1:size(guesses,1)
    sol = vpasolve([g1 == 0, g2 == 0], [X1s, X2s], guesses(k,:));
    found = double([sol.X1s, sol.X2s]);       % may be 1x2 or Nx2 - both fine
    xStar = [xStar; found];                   %#ok<AGROW> small N, OK to grow
end
xStar = unique(round(xStar, 6), 'rows');      % drop duplicate convergences
nPts  = size(xStar, 1);

fprintf('--- PART II: stationary points found ---\n');
disp(xStar)

% ---- Hessian (symbolic, built once, then evaluated at each point) -----
H2sym = [diff(g1, X1s), diff(g1, X2s);
         diff(g2, X1s), diff(g2, X2s)];

% 'Vars' is specified explicitly so the function handle ALWAYS takes
% (x1, x2) in that exact order - never rely on matlabFunction's default
% alphabetical guess, since it can silently swap inputs for some names.
f2_handle = matlabFunction(f2, 'Vars', [X1s, X2s]);
fvals2 = zeros(nPts, 1);
types2 = strings(nPts, 1);

for k = 1:nPts
    x1k = xStar(k,1);  x2k = xStar(k,2);
    Hk  = double(subs(H2sym, [X1s, X2s], [x1k, x2k]));
    lam = eig(Hk);                     % eigenvalues of the Hessian here
    fvals2(k) = f2_handle(x1k, x2k);

    % ---- SONC / SOSC classification rule (same rule as Part I) -------
    if all(lam > 0)
        types2(k) = "minimum";
    elseif all(lam < 0)
        types2(k) = "maximum";
    else
        types2(k) = "saddle point";
    end

    fprintf('Point %d: (%.4f, %.4f)  f=%.4f  eig=[%.3f, %.3f]  -> %s\n', ...
        k, x1k, x2k, fvals2(k), lam(1), lam(2), types2(k));
end

% ---- Separate the global minimum from any local minimum --------------
% "global" simply means the LOWEST f-value among all points classified
% as a minimum - we never assume it, we compare the actual numbers.
[~, idxSorted] = sort(fvals2);
labels2 = strings(nPts,1);
firstMinSeen = false;
for k = idxSorted'
    if types2(k) == "minimum" && ~firstMinSeen
        labels2(k) = "GLOBAL MIN";
        firstMinSeen = true;
    elseif types2(k) == "minimum"
        labels2(k) = "local min";
    else
        labels2(k) = "saddle";
    end
end

% ---- Plot surface + contour, with every stationary point marked ------
x1v2 = linspace(-1.1, 1.1, 120);
x2v2 = linspace(-1.1, 1.1, 120);
[X1g, X2g] = meshgrid(x1v2, x2v2);
Y2 = f2_handle(X1g, X2g);

figure('Name', 'Part II surface');
mesh(X1g, X2g, Y2);
xlabel('x_1'); ylabel('x_2'); zlabel('f(x_1,x_2)');
title('Part II  f = (x_2-x_1)^4 + 8x_1x_2 - x_1 + x_2 + 3');

figure('Name', 'Part II contour');
contour(X1g, X2g, Y2, 30); hold on
colorbar
for k = 1:nPts
    plot(xStar(k,1), xStar(k,2), 'r*', 'MarkerSize', 14, 'LineWidth', 2);
    text(xStar(k,1)+0.03, xStar(k,2)+0.03, labels2(k), ...
        'Color', 'r', 'FontWeight', 'bold');
end
xlabel('x_1'); ylabel('x_2');
title('Part II contour - stationary points labelled');
hold off


%% ========================================================================
%  PART III - f(x1,x2) = (x1^2 - 1.5*x1*x2 + 7*x2^2) * x1^2
%  This function turns out to have an ENTIRE LINE (x1 = 0, x2 = anything)
%  of stationary points, not isolated points. The script demonstrates
%  this three ways: symbolically, numerically (gradient = 0 all along
%  the line), and visually (flat valley on the contour plot).
% ========================================================================

f3 = (X1s^2 - 1.5*X1s*X2s + 7*X2s^2) * X1s^2;

h1 = diff(f3, X1s);
h2 = diff(f3, X2s);

fprintf('\n--- PART III: symbolic gradient ---\n');
disp(simplify(h1))
disp(simplify(h2))
% Both partials factor as:   h1 = x1^2*(...)   and   h2 = x1^2*(...)
% so BOTH are automatically zero whenever x1 = 0, for ANY value of x2.
% => the whole vertical line x1 = 0 is a continuum of stationary points.

% ---- Confirm numerically that grad = 0 all along x1 = 0 ---------------
fprintf('\nChecking grad f = 0 along the line x1 = 0:\n');
h1_handle = matlabFunction(h1, 'Vars', [X1s, X2s]);
h2_handle = matlabFunction(h2, 'Vars', [X1s, X2s]);
for x2test = -2:1:2
    fprintf('  x1=0, x2=%d  ->  grad = (%.4f, %.4f)\n', ...
        x2test, h1_handle(0, x2test), h2_handle(0, x2test));
end

% ---- Check there are no OTHER isolated stationary points off the line -
% Same vpasolve quirk as Part II applies here too, so we don't assume a
% fixed result size - we just display whatever comes back.
sol3 = vpasolve([h1 == 0, h2 == 0], [X1s, X2s], [0.5, 0.5]); % off-line guess
offLinePts = double([sol3.X1s, sol3.X2s]);
fprintf('\nSolving from an off-line starting guess converges to:\n');
disp(offLinePts)   % every row comes back with x1 = 0 -> no extra points exist

% ---- Why it is a MINIMUM (not just "stationary"): -------------------
% f = x1^2 * q(x1,x2), where q = x1^2 - 1.5x1x2 + 7x2^2.
% q is itself a quadratic form with matrix Q = [1 -0.75; -0.75 7];
% eig(Q) are both strictly positive (positive definite), so q(x1,x2) > 0
% for every (x1,x2) != (0,0). Since x1^2 >= 0 always, f = x1^2*q >= 0
% EVERYWHERE, with equality exactly on the line x1=0. That is the
% definition of a WEAK MINIMUM along a line: f reaches its lowest
% possible value (0) at every point of that line, with no point on the
% line being strictly better than another.
Q = [1 -0.75; -0.75 7];
fprintf('\nEigenvalues of Q (quadratic factor) confirm positive definite:\n');
disp(eig(Q))

% ---- Plot surface + contour -------------------------------------------
f3_handle = matlabFunction(f3, 'Vars', [X1s, X2s]);
x1v3 = linspace(-1.5, 1.5, 120);
x2v3 = linspace(-1.5, 1.5, 120);
[X1g3, X2g3] = meshgrid(x1v3, x2v3);
Y3 = f3_handle(X1g3, X2g3);

figure('Name', 'Part III surface');
mesh(X1g3, X2g3, Y3);
xlabel('x_1'); ylabel('x_2'); zlabel('f(x_1,x_2)');
title('Part III  f = (x_1^2 - 1.5x_1x_2 + 7x_2^2)\cdot x_1^2');

figure('Name', 'Part III contour');
contour(X1g3, X2g3, Y3, 30); hold on
xline(0, 'r--', 'LineWidth', 2.5);
text(0.05, 1.3, 'weak minimum line  x_1 = 0', 'Color', 'r', 'FontWeight', 'bold');
xlabel('x_1'); ylabel('x_2');
title('Part III contour - flat valley along x_1 = 0');
hold off

fprintf('\nDone. 6 figures were created (3D mesh + contour for Part II and III,\n');
fprintf('plus 4 mesh+contour pairs for Part I inside plotSurfAndContour).\n');


%% ========================================================================
%  LOCAL HELPER FUNCTION (must be at the end of a MATLAB script file)
% ========================================================================
function plotSurfAndContour(X1, X2, F, titleStr, xStarVal1, xStarVal2, label)
% PLOTSURFANDCONTOUR  Convenience function used by Part I.
%   Draws a 3D mesh and a 2D contour plot of F(X1,X2) side by side in one
%   figure window, and marks/labels the single stationary point given.
%
%   Inputs:
%     X1, X2   - meshgrid matrices of the input variables
%     F        - matrix of function values evaluated on that grid
%     titleStr - text used as the figure title
%     xStarVal1, xStarVal2 - coordinates of the stationary point (here
%                            always (0,0) because every Part I function
%                            is a pure quadratic form)
%     label    - text describing the type (e.g. 'STRICT MIN', 'SADDLE')

    figure('Name', titleStr);

    subplot(1,2,1)
    mesh(X1, X2, F);
    xlabel('x_1'); ylabel('x_2'); zlabel('f(x_1,x_2)');
    title([titleStr '  (3D surface)']);

    subplot(1,2,2)
    contour(X1, X2, F, 25); hold on
    plot(xStarVal1, xStarVal2, 'r*', 'MarkerSize', 14, 'LineWidth', 2);
    text(xStarVal1+0.15, xStarVal2+0.15, label, 'Color', 'r', 'FontWeight', 'bold');
    xlabel('x_1'); ylabel('x_2');
    title([titleStr '  (contour)']);
    hold off
end
