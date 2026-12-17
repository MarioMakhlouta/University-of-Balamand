%% =======================================================================
%  ELEN401 - Optimization (BE Track)
%  ASSIGNMENT 3 : Branch and Bound for an Integer (0-1) Program
%                 using the MATLAB function  linprog  (simplex method)
%
%  Prepared by : Mario Makhlouta (A2220007)  &  Nancy Dahdah (A2211690)
%  Instructor  : Dr. Issam Dagher
%
%  PROBLEM (0-1 integer program)
%  -----------------------------
%     max   0.2 x1 + 0.3 x2 + 0.5 x3 + 0.1 x4
%     s.t.  0.5 x1 + 1.0 x2 + 1.5 x3 + 0.1 x4 <= 3.1
%           0.3 x1 + 0.8 x2 + 1.5 x3 + 0.4 x4 <= 2.5
%           0.2 x1 + 0.2 x2 + 0.3 x3 + 0.1 x4 <= 0.4
%           x1, x2, x3, x4  in {0, 1}
%
%  IDEA OF THE METHOD (big picture)
%  --------------------------------
%  1) RELAX : forget "x must be 0 or 1" and only ask 0 <= x <= 1.
%             This is an ordinary LP -> solve it with linprog (simplex).
%             For a MAX problem its value is an UPPER BOUND on the IP.
%  2) BRANCH: if some x_j is fractional (for example 0.5), split the problem
%             in two:   x_j = 0   and   x_j = 1   (two new LPs).
%  3) BOUND / PRUNE: a branch is cut off ("pruned") when
%             - its LP is infeasible, or
%             - its LP value is not better than the best integer solution
%               already found (it cannot win), or
%             - its LP solution is already integer (it is a candidate).
%  4) Repeat until no branch is left.  The best integer candidate is optimal.
%
%  WHAT THIS SCRIPT DOES
%     Part 1  data of the problem
%     Part 2  linprog options (simplex)
%     Part 3  the LP relaxation (root node) with its Lagrange multipliers
%     Part 4  the full branch and bound loop (prints every node)
%     Part 5  checks: all 2^4 = 16 binary points, and intlinprog
%     Part 6  draws the branch and bound tree
%
%  NOTE ON linprog : linprog always MINIMIZES.  To MAXIMIZE c'x we minimize
%                    -c'x and change the sign of the result at the end.
%  REQUIREMENTS : MATLAB with the Optimization Toolbox (linprog, intlinprog).
%  HOW TO RUN   : press "Run".  A PNG of the tree is saved in the same folder.
%
%  NOTE : the helper function vec2str is a LOCAL FUNCTION at the END of this
%         file (MATLAB requires local functions after all script commands).
% ========================================================================

clc; clear; close all;

saveFigs   = true;       % true -> the tree figure is also saved as a PNG
branchRule = 'first';    % which fractional variable to split on:
                         %   'first' = the one with the smallest index
                         %   'most'  = the one farthest from an integer
tolInt     = 1e-6;       % |x - round(x)| below this counts as an integer


%% ========================================================================
%  PART 1 - DATA OF THE PROBLEM
% ========================================================================
disp('=====================================================================')
disp(' BRANCH AND BOUND (0-1 integer program) with linprog')
disp('=====================================================================')

c  = [0.2 0.3 0.5 0.1];            % profit of each variable  (to MAXIMIZE)
A  = [0.5 1.0 1.5 0.1;             % constraint 1
      0.3 0.8 1.5 0.4;             % constraint 2
      0.2 0.2 0.3 0.1];            % constraint 3
b  = [3.1; 2.5; 0.4];              % right-hand sides   (A*x <= b)
n  = numel(c);                     % number of variables = 4

f   = -c(:);                       % linprog minimizes  ->  minimize -c'x
lb0 = zeros(n,1);                  % relaxation:  0 <= x <= 1
ub0 = ones(n,1);                   %   (instead of x in {0,1})


%% ========================================================================
%  PART 2 - linprog OPTIONS  (we ask for the simplex method)
% ========================================================================
%  Newer MATLAB releases call it 'dual-simplex-highs', older ones
%  'dual-simplex'.  The try/catch picks the one that exists.
try
    opts = optimoptions('linprog', 'Algorithm', 'dual-simplex-highs', ...
                        'Display', 'none');
catch
    opts = optimoptions('linprog', 'Algorithm', 'dual-simplex', ...
                        'Display', 'none');
end


%% ========================================================================
%  PART 3 - ROOT NODE : the LP relaxation
%  max c'x  s.t.  A x <= b,  0 <= x <= 1
% ========================================================================
disp(' ')
disp('--- PART 3 : LP relaxation (root node) --------------------------------')
%   linprog(f, A, b, Aeq, beq, lb, ub, options)
%   - no equality constraints  -> Aeq = [], beq = []
%   - the limits 0 <= x <= 1 are given as lb and ub (not as extra rows of A)
[x0, fval0, flag0, ~, lam0] = linprog(f, A, b, [], [], lb0, ub0, opts);
fprintf('exitflag = %d  (1 means "optimal solution found")\n', flag0);
fprintf('x*       = %s\n', vec2str(x0));
fprintf('z*       = %.4f   (this is an UPPER bound for the integer problem)\n', -fval0);
fprintf('multipliers of A*x <= b : %s\n', vec2str(lam0.ineqlin));
fprintf('  -> only constraint 3 has a nonzero multiplier (it is the bottleneck).\n');
fprintf('slack  b - A*x          : %s\n', vec2str(b - A*x0(:)));
fprintf('x2 = %.2f is not 0 or 1  ->  we must BRANCH on x2.\n', x0(2));


%% ========================================================================
%  PART 4 - THE BRANCH AND BOUND LOOP
%  We keep a "stack" of problems still to be solved (depth-first search).
%  Each problem is described only by its bounds lb, ub:
%        x_j = 0  means  lb(j) = ub(j) = 0
%        x_j = 1  means  lb(j) = ub(j) = 1
% ========================================================================
disp(' ')
disp('--- PART 4 : branch and bound loop ------------------------------------')

bestZ = -Inf;                      % best integer value found so far
bestX = [];                        % best integer point found so far

stack = struct('lb', lb0, 'ub', ub0, 'parent', 0, 'label', 'root');

nNodes     = 0;                    % number of LPs solved
parentList = [];                   % parent of each node  (for the tree plot)
nodeText   = {};                   % text of each node    (for the tree plot)

while ~isempty(stack)

    % ---- take the last problem put on the stack (depth-first) ----------
    node  = stack(end);
    stack(end) = [];
    nNodes = nNodes + 1;
    id = nNodes;
    parentList(id) = node.parent;

    fprintf('\nNode %d   (parent = %d,  branch: %s)\n', id, node.parent, node.label);
    fprintf('   lb = %s    ub = %s\n', vec2str(node.lb), vec2str(node.ub));

    % ---- solve the LP of this node with linprog (simplex) --------------
    [x, fval, flag] = linprog(f, A, b, [], [], node.lb, node.ub, opts);

    % ---- CASE 1 : infeasible  -> prune ---------------------------------
    if flag ~= 1
        fprintf('   LP is INFEASIBLE (exitflag = %d)  ->  PRUNE\n', flag);
        nodeText{id} = sprintf('N%d  %s\nINFEASIBLE', id, node.label);
        continue
    end

    x = x(:);
    x(abs(x)   < 1e-9) = 0;        % clean tiny numerical noise
    x(abs(x-1) < 1e-9) = 1;
    z = -fval;                     % change the sign back: this is a MAX value
    fprintf('   LP solution  x = %s    z = %.4f\n', vec2str(x), z);

    % ---- CASE 2 : bound -> cannot beat the best integer solution -------
    if z <= bestZ + 1e-9
        fprintf('   z = %.4f <= best integer value %.4f  ->  PRUNE (bound)\n', z, bestZ);
        nodeText{id} = sprintf('N%d  %s\nx=%s\nz=%.3f  PRUNED', id, node.label, vec2str(x), z);
        continue
    end

    % ---- is the LP solution already integer? ---------------------------
    fracIdx = find(abs(x - round(x)) > tolInt);

    if isempty(fracIdx)
        % CASE 3 : integer and better than the incumbent -> new best
        bestZ = z;
        bestX = round(x);
        fprintf('   x is INTEGER  ->  new BEST solution: x = %s, z = %.4f\n', ...
                vec2str(bestX), bestZ);
        nodeText{id} = sprintf('N%d  %s\nx=%s\nz=%.3f  BEST', id, node.label, vec2str(x), z);
        continue
    end

    % ---- CASE 4 : fractional -> BRANCH ---------------------------------
    switch branchRule
        case 'most'
            dist = abs(x - round(x));
            [~, k] = max(dist(fracIdx));
            j = fracIdx(k);
        otherwise                  % 'first'
            j = fracIdx(1);
    end
    fprintf('   x%d = %.4f is fractional  ->  BRANCH on x%d  (x%d = 0  and  x%d = 1)\n', ...
            j, x(j), j, j, j);
    nodeText{id} = sprintf('N%d  %s\nx=%s\nz=%.3f  BRANCH x%d', id, node.label, vec2str(x), z, j);

    child1 = node;  child1.lb(j) = 1;  child1.ub(j) = 1;
    child1.parent = id;  child1.label = sprintf('x%d=1', j);

    child0 = node;  child0.lb(j) = 0;  child0.ub(j) = 0;
    child0.parent = id;  child0.label = sprintf('x%d=0', j);

    % push x_j = 1 first, so that x_j = 0 is solved first (last in, first out)
    stack(end+1) = child1;
    stack(end+1) = child0;
end

if isempty(bestX)
    disp('No integer feasible point exists for this problem.');
    return
end

disp(' ')
disp('=====================================================================')
fprintf(' RESULT :  x* =%s    z* = %.4f\n', vec2str(bestX), bestZ);
fprintf(' Number of LPs solved by linprog = %d\n', nNodes);
fprintf(' Constraint values A*x* = %s   (limits %s)\n', vec2str(A*bestX(:)), vec2str(b));
disp('=====================================================================')


%% ========================================================================
%  PART 5 - CHECKS
% ========================================================================
disp(' ')
disp('--- PART 5a : check by trying all 2^4 = 16 binary points ---------------')
allX  = dec2bin(0:2^n-1, n) - '0';          % 16 x 4 matrix of 0/1 rows
feas  = all(A*allX' <= b + 1e-9, 1)';       % which rows satisfy A*x <= b
Xf    = allX(feas, :);
Zf    = Xf * c(:);
[Zf, order] = sort(Zf, 'descend');
Xf    = Xf(order, :);
fprintf('%d of the 16 points are feasible. The best ones:\n', size(Xf,1));
fprintf('     x1 x2 x3 x4     z\n');
for k = 1:min(5, size(Xf,1))
    fprintf('      %d  %d  %d  %d    %.2f\n', Xf(k,:), Zf(k));
end

disp(' ')
disp('--- PART 5b : check with MATLAB''s own integer solver intlinprog -------')
try
    iopts = optimoptions('intlinprog', 'Display', 'off');
    [xi, fi] = intlinprog(f, 1:n, A, b, [], [], lb0, ub0, iopts);
    fprintf('intlinprog:  x = %s    z = %.4f\n', vec2str(xi), -fi);
catch ME
    fprintf('intlinprog could not be run here (%s)\n', ME.message);
end


%% ========================================================================
%  PART 6 - DRAW THE BRANCH AND BOUND TREE
%  treeplot / treelayout draw a tree from the vector of parents.
% ========================================================================
figure('Name', 'Branch and bound tree', 'Color', 'w');
treeplot(parentList);
[xp, yp] = treelayout(parentList);
hold on
for i = 1:nNodes
    text(xp(i), yp(i), nodeText{i}, 'HorizontalAlignment', 'center', ...
         'VerticalAlignment', 'top', 'FontSize', 8, 'BackgroundColor', 'w', ...
         'EdgeColor', [0.3 0.3 0.3], 'Margin', 2);
end
title(sprintf('Branch and bound tree  -  best x* = %s,  z* = %.3f', ...
              vec2str(bestX), bestZ));
if saveFigs
    saveas(gcf, 'bb_tree.png');
end


%% ========================================================================
%  LOCAL FUNCTION (must stay at the end of the file)
% ========================================================================
function s = vec2str(v)
% turns a vector into text such as  (0, 0.5, 1, 0)
    v = v(:)';
    v(v == 0) = 0;                 % turns a printed "-0" into "0"
    parts = arrayfun(@(t) sprintf('%.4g', t), v, 'UniformOutput', false);
    s = ['(' strjoin(parts, ', ') ')'];
end
