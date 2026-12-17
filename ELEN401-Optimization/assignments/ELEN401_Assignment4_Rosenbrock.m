%% =======================================================================
%  ELEN401 - Optimization (BE Track)
%  ASSIGNMENT 4 : Gradient Descent, Steepest Descent (line search) and
%                 Newton's Method on the Rosenbrock function
%
%  Prepared by : Mario Makhlouta (A2220007)  &  Nancy Dahdah (A2211690)
%  Instructor  : Dr. Issam Dagher
%
%  PROBLEM
%  -------
%     minimize  f(x,y) = (1 - x)^2 + 100*(y - x^2)^2        (Rosenbrock)
%     start     x0 = [-1.2; 1.0]       tolerance tol = 1e-6
%     limit     maxIter = 10000
%     The true minimum is at (1,1) where f = 0.
%
%  THE THREE METHODS  (all have the form  x_{k+1} = x_k + alpha_k * d_k)
%  ---------------------------------------------------------------------
%  1) Gradient descent, FIXED step :  d_k = -grad f(x_k),  alpha_k = 0.001
%  2) Steepest descent, LINE SEARCH:  d_k = -grad f(x_k),  alpha_k is the
%     minimizer of the one-variable function  g(alpha) = f(x_k + alpha*d_k),
%     alpha > 0.  We solve this 1-D problem with GOLDEN SECTION SEARCH
%     (written below).  MATLAB's fminbnd can be used instead (switch below).
%  3) Newton's method :  solve  H(x_k) p = -grad f(x_k),  x_{k+1} = x_k + p
%
%  STOPPING RULE (the same for the three methods)
%     stop when  norm(grad f(x_k)) < tol   or   maxIter iterations are done.
%
%  METRICS COLLECTED FOR EACH METHOD
%     number of iterations, time (tic/toc), final function value,
%     the path of iterates x_path (2 x (iterations+1) matrix).
%
%  WHAT THIS SCRIPT DOES
%     Part 1  data, function, gradient and Hessian
%     Part 2  sanity checks (gradient, Hessian and minimum)
%     Part 3  runs the three methods and prints the comparison table
%     Part 4  first iterations of each method
%     Part 5  more stable timing (average of several runs)
%     Part 6  extra experiments (step size, fminbnd, larger iteration limit)
%     Part 7  figures: ONE contour plot with the three paths, convergence
%
%  REQUIREMENTS : base MATLAB (fminbnd and optimset are only used in Part 6).
%  HOW TO RUN   : press "Run".  PNG figures are saved in the same folder.
%
%  NOTE : the functions gradientDescent, steepestDescent, newtonMethod,
%         goldenSection, bracketStep, showFirst and vec2str are LOCAL
%         FUNCTIONS written at the END of this file (MATLAB requires local
%         functions to come after all the script commands).
% ========================================================================

clc; clear; close all;

saveFigs = true;          % true -> every figure is also saved as a PNG file


%% ========================================================================
%  PART 1 - DATA, FUNCTION, GRADIENT AND HESSIAN
% ========================================================================
disp('=====================================================================')
disp(' ROSENBROCK : gradient descent, steepest descent, Newton')
disp('=====================================================================')

% objective function  f(x,y) = (1-x)^2 + 100 (y - x^2)^2   (x is a 2x1 vector)
f = @(x) (1 - x(1))^2 + 100*(x(2) - x(1)^2)^2;

% gradient  (computed by hand):
%   df/dx = -2(1-x) - 400 x (y - x^2)
%   df/dy =  200 (y - x^2)
gradf = @(x) [ -2*(1 - x(1)) - 400*x(1)*(x(2) - x(1)^2);
                200*(x(2) - x(1)^2) ];

% Hessian  (computed by hand):
%   d2f/dx2  = 2 - 400 y + 1200 x^2
%   d2f/dxdy = -400 x
%   d2f/dy2  = 200
hessf = @(x) [ 2 - 400*x(2) + 1200*x(1)^2,   -400*x(1);
               -400*x(1),                      200      ];

x0         = [-1.2; 1.0];    % starting point given in the assignment
tol        = 1e-6;           % tolerance on norm(gradient)
maxIter    = 10000;          % maximum number of iterations
alphaFixed = 0.001;          % fixed step of the gradient descent method
lsTol      = 1e-10;          % accuracy of the line search on alpha
lsMethod   = 'golden';       % 'golden' (own code)  or  'fminbnd' (MATLAB)

fprintf('start x0 = %s,  f(x0) = %.4f\n', vec2str(x0), f(x0));
fprintf('tol = %g,  maxIter = %d,  fixed step alpha = %g\n', tol, maxIter, alphaFixed);


%% ========================================================================
%  PART 2 - SANITY CHECKS
% ========================================================================
disp(' ')
disp('--- PART 2 : sanity checks ---------------------------------------------')

% (a) hand-made gradient against a central finite difference at x0
h = 1e-6;  gNum = zeros(2,1);
for i = 1:2
    e = zeros(2,1);  e(i) = h;
    gNum(i) = (f(x0 + e) - f(x0 - e)) / (2*h);
end
fprintf('gradient at x0 (formula)           : %s\n', vec2str(gradf(x0)));
fprintf('gradient at x0 (finite difference) : %s\n', vec2str(gNum));

% (b) the point (1,1): zero gradient, positive definite Hessian
xs = [1; 1];
ev = eig(hessf(xs));
fprintf('gradient at (1,1)                  : %s\n', vec2str(gradf(xs)));
fprintf('Hessian at (1,1) eigenvalues       : %s   (both > 0  ->  strict local min)\n', vec2str(ev));
fprintf('condition number of H(1,1)         : %.1f   (large -> narrow curved valley)\n', max(ev)/min(ev));
fprintf('largest stable fixed step 2/lambda_max = %.5f\n', 2/max(ev));


%% ========================================================================
%  PART 3 - RUN THE THREE METHODS  (same start, same tolerance)
% ========================================================================
disp(' ')
disp('--- PART 3 : the three methods -----------------------------------------')

gd = gradientDescent(f, gradf, x0, alphaFixed, tol, maxIter);
sd = steepestDescent(f, gradf, x0, tol, maxIter, lsMethod, lsTol);
nw = newtonMethod(f, gradf, hessf, x0, tol, maxIter);

names = {'Gradient descent (alpha=0.001)'; ...
         'Steepest descent (line search)'; ...
         'Newton''s method'};
res   = {gd, sd, nw};

fprintf('\n%-32s %6s %10s %13s %12s  %s\n', 'Method', 'Iter', 'Time (s)', ...
        'Final f', 'Final |g|', 'Converged?');
for i = 1:3
    r = res{i};
    if r.converged, cv = 'yes'; else, cv = 'NO (maxIter reached)'; end
    fprintf('%-32s %6d %10.5f %13.4e %12.4e  %s\n', names{i}, r.iters, r.time, ...
            r.f, r.gradNorm, cv);
end
fprintf('\nfinal points:\n');
for i = 1:3
    fprintf('  %-32s x = %s\n', names{i}, vec2str(res{i}.x));
end


%% ========================================================================
%  PART 4 - FIRST ITERATES OF EACH METHOD
% ========================================================================
disp(' ')
disp('--- PART 4 : first iterates --------------------------------------------')
showFirst(gd, 'Gradient descent', f, gradf, 5);
showFirst(sd, 'Steepest descent', f, gradf, 5);
showFirst(nw, 'Newton', f, gradf, nw.iters);


%% ========================================================================
%  PART 5 - TIMING AVERAGED OVER SEVERAL RUNS
%  (one tic/toc of a very short run, such as Newton's, is not very stable)
% ========================================================================
disp(' ')
disp('--- PART 5 : average time of 5 runs ------------------------------------')
nRep = 5;
tt = zeros(3, nRep);
for r = 1:nRep
    o1 = gradientDescent(f, gradf, x0, alphaFixed, tol, maxIter);   tt(1,r) = o1.time;
    o2 = steepestDescent(f, gradf, x0, tol, maxIter, lsMethod, lsTol); tt(2,r) = o2.time;
    o3 = newtonMethod(f, gradf, hessf, x0, tol, maxIter);           tt(3,r) = o3.time;
end
for i = 1:3
    fprintf('%-32s mean time = %.5f s   per iteration = %.2e s\n', names{i}, ...
            mean(tt(i,:)), mean(tt(i,:))/res{i}.iters);
end


%% ========================================================================
%  PART 6 - EXTRA EXPERIMENTS
% ========================================================================
disp(' ')
disp('--- PART 6a : fixed step size alpha (10000 iterations each) ------------')
alphaList = [0.0001 0.0005 0.001 0.0015 0.0019 0.0021 0.003 0.01];
fprintf('%10s %14s %14s   %s\n', 'alpha', 'final f', 'final |g|', 'comment');
for a = alphaList
    o = gradientDescent(f, gradf, x0, a, tol, maxIter);
    if ~isfinite(o.f)
        cm = 'DIVERGED (f is Inf/NaN)';
    elseif o.converged
        cm = 'converged';
    else
        cm = 'not converged';
    end
    fprintf('%10.4f %14.4e %14.4e   %s\n', a, o.f, o.gradNorm, cm);
end

disp(' ')
disp('--- PART 6b : steepest descent with fminbnd as line search -------------')
sdb = steepestDescent(f, gradf, x0, tol, maxIter, 'fminbnd', lsTol);
fprintf('golden section : iter = %d, f = %.4e, |g| = %.3e, time = %.3f s, f-evaluations = %d\n', ...
        sd.iters, sd.f, sd.gradNorm, sd.time, sd.nEval);
fprintf('fminbnd        : iter = %d, f = %.4e, |g| = %.3e, time = %.3f s, f-evaluations = %d\n', ...
        sdb.iters, sdb.f, sdb.gradNorm, sdb.time, sdb.nEval);

disp(' ')
disp('--- PART 6c : what if the iteration limit is raised to 50000 ? ---------')
gdBig = gradientDescent(f, gradf, x0, alphaFixed, tol, 50000);
sdBig = steepestDescent(f, gradf, x0, tol, 50000, lsMethod, lsTol);
fprintf('gradient descent : converged = %d after %d iterations, f = %.3e\n', ...
        gdBig.converged, gdBig.iters, gdBig.f);
fprintf('steepest descent : converged = %d after %d iterations, f = %.3e\n', ...
        sdBig.converged, sdBig.iters, sdBig.f);


%% ========================================================================
%  PART 7 - FIGURES
% ========================================================================
% ---- Figure 1 : ONE contour plot with the three paths (assignment item 3)
figure('Name', 'Rosenbrock - optimization paths', 'Color', 'w');
[X, Y] = meshgrid(linspace(-1.6, 1.4, 400), linspace(-3.6, 2.4, 400));
Z = (1 - X).^2 + 100*(Y - X.^2).^2;
contour(X, Y, Z, logspace(-1, 3.5, 16), 'LineColor', [0.60 0.65 0.70]);
hold on
plot(gd.x_path(1,:), gd.x_path(2,:), '-',  'Color', [0.18 0.46 0.71], 'LineWidth', 1.6);
plot(sd.x_path(1,:), sd.x_path(2,:), '-',  'Color', [0.88 0.54 0.00], 'LineWidth', 1.0);
plot(nw.x_path(1,:), nw.x_path(2,:), '-o', 'Color', [0.71 0.14 0.09], 'LineWidth', 1.8, ...
     'MarkerSize', 5, 'MarkerFaceColor', [0.71 0.14 0.09]);
plot(x0(1), x0(2), 'ko', 'MarkerFaceColor', 'k', 'MarkerSize', 8);
plot(1, 1, 'p', 'MarkerFaceColor', [0.10 0.50 0.30], 'MarkerEdgeColor', [0.10 0.50 0.30], ...
     'MarkerSize', 15);
xlabel('x'); ylabel('y');
title('Rosenbrock function - paths of the three methods (same start)');
legend({'contours of f', 'Gradient descent (\alpha = 0.001)', ...
        'Steepest descent (line search)', 'Newton', 'start (-1.2, 1)', ...
        'minimum (1, 1)'}, 'Location', 'southwest');
xlim([-1.6 1.4]); ylim([-3.6 2.4]);
if saveFigs, saveas(gcf, 'rosenbrock_paths.png'); end

% ---- Figure 2 : convergence curves (f and gradient norm against iteration)
figure('Name', 'Rosenbrock - convergence', 'Color', 'w');
cols = {[0.18 0.46 0.71], [0.88 0.54 0.00], [0.71 0.14 0.09]};
for i = 1:3
    P  = res{i}.x_path;
    fk = zeros(1, size(P,2));  gk = fk;
    for j = 1:size(P,2)
        fk(j) = max(f(P(:,j)), 1e-25);      % avoid log(0)
        gk(j) = norm(gradf(P(:,j)));
    end
    subplot(1,2,1); loglog(1:numel(fk), fk, '-', 'Color', cols{i}, 'LineWidth', 1.6); hold on
    subplot(1,2,2); loglog(1:numel(gk), gk, '-', 'Color', cols{i}, 'LineWidth', 1.6); hold on
end
subplot(1,2,1); title('f(x_k)');         xlabel('iteration k + 1'); grid on
legend(names, 'Location', 'southwest');
subplot(1,2,2); title('||grad f(x_k)||'); xlabel('iteration k + 1'); grid on
yline(tol, '--k', 'tolerance');
if saveFigs, saveas(gcf, 'rosenbrock_convergence.png'); end

disp(' ')
disp('=====================================================================')
disp(' DONE.  Figures saved: rosenbrock_paths.png, rosenbrock_convergence.png')
disp('=====================================================================')


%% ========================================================================
%  LOCAL FUNCTIONS (must stay at the end of the file)
% ========================================================================

function out = gradientDescent(f, gradf, x0, alpha, tol, maxIter)
% Gradient descent with a FIXED step:  x_{k+1} = x_k - alpha * grad f(x_k)
    x = x0;   g = gradf(x);
    x_path = zeros(2, maxIter + 1);   x_path(:,1) = x;
    k = 0;
    tic;
    while norm(g) >= tol && k < maxIter
        x = x - alpha*g;                 % the update
        k = k + 1;
        x_path(:,k+1) = x;
        g = gradf(x);
    end
    out.time      = toc;
    out.x         = x;
    out.f         = f(x);
    out.iters     = k;
    out.gradNorm  = norm(g);
    out.converged = norm(g) < tol;
    out.x_path    = x_path(:, 1:k+1);
    out.alphas    = alpha*ones(1, k);
end

function out = steepestDescent(f, gradf, x0, tol, maxIter, lsMethod, lsTol)
% Steepest descent with a LINE SEARCH:
%   d_k = -grad f(x_k),   alpha_k = argmin_{alpha>0} f(x_k + alpha d_k)
    x = x0;   g = gradf(x);
    x_path = zeros(2, maxIter + 1);   x_path(:,1) = x;
    alphas = zeros(1, maxIter);
    nEval  = 0;                          % number of f evaluations in the line search
    k = 0;
    tic;
    while norm(g) >= tol && k < maxIter
        d   = -g;
        phi = @(a) f(x + a*d);           % the 1-D function g(alpha) of the assignment
        hi  = bracketStep(phi);          % search interval is [0, hi]
        switch lsMethod
            case 'fminbnd'
                [a, ~, ~, info] = fminbnd(phi, 0, hi, optimset('TolX', lsTol));
                nEval = nEval + info.funcCount;
            otherwise                    % 'golden'
                [a, n] = goldenSection(phi, 0, hi, lsTol);
                nEval = nEval + n;
        end
        x = x + a*d;                     % the update
        k = k + 1;
        x_path(:,k+1) = x;
        alphas(k)     = a;
        g = gradf(x);
    end
    out.time      = toc;
    out.x         = x;
    out.f         = f(x);
    out.iters     = k;
    out.gradNorm  = norm(g);
    out.converged = norm(g) < tol;
    out.x_path    = x_path(:, 1:k+1);
    out.alphas    = alphas(1:k);
    out.nEval     = nEval;
end

function out = newtonMethod(f, gradf, hessf, x0, tol, maxIter)
% Newton's method:  solve H(x_k) p = -grad f(x_k),  x_{k+1} = x_k + p
    x = x0;   g = gradf(x);
    x_path = zeros(2, maxIter + 1);   x_path(:,1) = x;
    k = 0;
    tic;
    while norm(g) >= tol && k < maxIter
        p = -(hessf(x) \ g);             % Newton step (same as -inv(H)*g, but better)
        x = x + p;                       % the update (full step)
        k = k + 1;
        x_path(:,k+1) = x;
        g = gradf(x);
    end
    out.time      = toc;
    out.x         = x;
    out.f         = f(x);
    out.iters     = k;
    out.gradNorm  = norm(g);
    out.converged = norm(g) < tol;
    out.x_path    = x_path(:, 1:k+1);
    out.alphas    = ones(1, k);          % Newton uses the full step, alpha = 1
end

function hi = bracketStep(phi)
% Finds the right end of an interval [0, hi] that contains the first
% minimum of phi(alpha): double b until phi starts to increase.
    b = 1e-4;
    while phi(2*b) < phi(b) && b < 1e3
        b = 2*b;
    end
    hi = 2*b;
end

function [a, nEval] = goldenSection(phi, lo, hi, tol)
% GOLDEN SECTION SEARCH for the minimum of a unimodal function on [lo, hi].
% The interval shrinks by the factor 0.618 at every iteration and only ONE
% new function evaluation is needed per iteration (one point is reused).
    r  = (sqrt(5) - 1)/2;                % 0.618...
    x1 = hi - r*(hi - lo);   x2 = lo + r*(hi - lo);
    f1 = phi(x1);            f2 = phi(x2);
    nEval = 2;
    while (hi - lo) > tol
        if f1 < f2                       % minimum is in [lo, x2]
            hi = x2;   x2 = x1;   f2 = f1;
            x1 = hi - r*(hi - lo);   f1 = phi(x1);
        else                             % minimum is in [x1, hi]
            lo = x1;   x1 = x2;   f1 = f2;
            x2 = lo + r*(hi - lo);   f2 = phi(x2);
        end
        nEval = nEval + 1;
    end
    a = (lo + hi)/2;
end

function showFirst(out, name, f, gradf, m)
% prints the first m iterates of a method
    fprintf('\n%s - first iterates\n', name);
    fprintf('   k        x1           x2          f(x_k)      ||grad||     alpha_k\n');
    for k = 0:min(m, out.iters)
        xk = out.x_path(:, k+1);
        if k == 0
            fprintf('%4d  %11.6f  %11.6f  %12.5e  %11.4e          -\n', k, xk(1), xk(2), ...
                    f(xk), norm(gradf(xk)));
        else
            fprintf('%4d  %11.6f  %11.6f  %12.5e  %11.4e  %9.3e\n', k, xk(1), xk(2), ...
                    f(xk), norm(gradf(xk)), out.alphas(k));
        end
    end
end

function s = vec2str(v)
% turns a vector into text such as  (0.99, 0.98)
    v = v(:)';
    v(v == 0) = 0;                       % turns a printed "-0" into "0"
    parts = arrayfun(@(t) sprintf('%.6g', t), v, 'UniformOutput', false);
    s = ['(' strjoin(parts, ', ') ')'];
end
