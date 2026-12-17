%% =====================================================================
%  Fuzzy obstacle avoidance
%  A robot moves in the plane and there is one obstacle that never moves.
%
%  What the program does, in short:
%  At every step the robot checks how far the obstacle is (d) and on
%  which side it is (theta). A fuzzy system takes these two numbers and
%  decides two things: how fast to drive (v) and how fast to turn (w).
%  Then the robot moves a tiny bit, and we measure d and theta again.
%  We repeat this 20 times and plot everything.
%
%  Data given in the assignment:
%    xobs, yobs, delta t = 0.1 s, x(0), y(0), phi(0) = 0
%    phi(k+1) = phi(k) + w(k)*dt
%    x(k+1)   = x(k) + v(k)*cos(phi(k+1))*dt
%    y(k+1)   = y(k) + v(k)*sin(phi(k+1))*dt
%    d(k+1)     = sqrt((xobs - x(k+1))^2 + (yobs - y(k+1))^2)
%    theta(k+1) = atan2(yobs - y(k+1), xobs - x(k+1)) - phi(k+1)
%
%  About w: it is the angular velocity (how fast the robot turns, in
%  rad/s). It is not an acceleration. You can see it in the first
%  equation: w*dt is an angle that gets added to the heading phi.
%
%  Things I decided myself, because the assignment does not give them:
%   - The membership functions (their shapes and numbers) and the rules.
%     If your teacher gave graphs, only change those numbers.
%   - theta > 0 means the obstacle is on the LEFT of the robot,
%     theta < 0 means it is on the RIGHT.
%   - w > 0 means the robot turns LEFT, w < 0 means it turns RIGHT.
%
%  You need MATLAB R2018b or newer with the Fuzzy Logic Toolbox.
%% =====================================================================
clear; clc; close all;

%% ---------------------------------------------------------------------
%  PART 1: Initial values
%% ---------------------------------------------------------------------
xobs = 3;          % x position of the obstacle
yobs = 3;          % y position of the obstacle
dt   = 0.1;        % delta t: time between two measurements (seconds)
x0   = 1;          % starting x of the robot
y0   = 1;          % starting y of the robot
phi0 = 0;          % starting heading (radians). 0 = looking along the x axis

N    = 20;         % number of steps to simulate.
                   % 20 steps of 0.1 s is only 2 seconds, so the robot
                   % does not travel far. Put 150 here if you want to see
                   % the robot going all the way around the obstacle.

dMax = 4;          % biggest distance the fuzzy system knows (metres).
                   % If the real distance is bigger, we just use 4.
obsR = 0.25;       % radius of the obstacle. I only use it to draw the
                   % red circle and to check for a collision at the end.

%% ---------------------------------------------------------------------
%  PART 2: The fuzzy system
%  It is one system with 2 inputs (d, theta) and 2 outputs (v, w),
%  like the block in the assignment. It is a Mamdani system, which means
%  the output of each rule is a fuzzy set (a shape), not a single number.
%% ---------------------------------------------------------------------
fis = mamfis('Name', 'ObstacleAvoidance');

% These are the methods the system uses. They are already the default
% ones in MATLAB, but I write them so I can explain them in the report.
fis.AndMethod              = "min";      % "A and B" gives the smaller of the two
fis.OrMethod               = "max";      % "A or B" gives the bigger of the two
fis.ImplicationMethod      = "min";      % cuts each rule's output shape at the rule strength
fis.AggregationMethod      = "max";      % puts all the cut shapes together (takes the highest)
fis.DefuzzificationMethod  = "centroid"; % turns the final shape into one number

% ------------------------ membership functions -----------------------
% A membership function tells how much a value belongs to a word.
% For example, a distance of 0.3 m belongs 100% to "Near", but a
% distance of 2.8 m belongs mostly to "Far" and a little to "Medium".
%
% trimf  = triangle,  numbers are [left foot, top, right foot]
% trapmf = trapezoid, numbers are [left foot, left top, right top, right foot]

% INPUT 1: distance d, from 0 to dMax metres.
% The words are numbered in the order I add them (needed for the rules):
%   1 = Near     2 = Medium     3 = Far
fis = addInput(fis, [0 dMax], 'Name', 'd');
fis = addMF(fis, 'd', 'trapmf', [0    0    0.5  1.2 ], 'Name', 'Near');   % fully near until 0.5 m, gone at 1.2 m
fis = addMF(fis, 'd', 'trimf',  [0.6  1.5  2.5      ], 'Name', 'Medium'); % best at 1.5 m
fis = addMF(fis, 'd', 'trapmf', [1.8  3    dMax dMax], 'Name', 'Far');    % starts at 1.8 m, fully far from 3 m

% INPUT 2: angle theta, from -180 to 180 degrees.
% This is the angle between where the robot is looking and where the
% obstacle is. The words are numbered like this:
%   1 = NB (negative big):   obstacle far on the right, or behind on the right
%   2 = NS (negative small): obstacle on the right, in front
%   3 = ZE (zero):           obstacle straight ahead
%   4 = PS (positive small): obstacle on the left, in front
%   5 = PB (positive big):   obstacle far on the left, or behind on the left
fis = addInput(fis, [-180 180], 'Name', 'theta');
fis = addMF(fis, 'theta', 'trapmf', [-180 -180 -120  -60], 'Name', 'NB');
fis = addMF(fis, 'theta', 'trimf',  [-120  -60    0      ], 'Name', 'NS');
fis = addMF(fis, 'theta', 'trimf',  [ -30    0   30      ], 'Name', 'ZE');
fis = addMF(fis, 'theta', 'trimf',  [   0   60  120      ], 'Name', 'PS');
fis = addMF(fis, 'theta', 'trapmf', [  60  120  180   180], 'Name', 'PB');

% OUTPUT 1: forward speed v, from 0 to 1 m/s.
%   1 = Slow     2 = Medium     3 = Fast
fis = addOutput(fis, [0 1], 'Name', 'v');
fis = addMF(fis, 'v', 'trimf', [0    0    0.4], 'Name', 'Slow');
fis = addMF(fis, 'v', 'trimf', [0.2  0.5  0.8], 'Name', 'Medium');
fis = addMF(fis, 'v', 'trimf', [0.6  1    1  ], 'Name', 'Fast');

% OUTPUT 2: turning speed w, from -1.5 to 1.5 rad/s.
%   1 = NB (turn a lot to the right)    2 = NS (turn a little to the right)
%   3 = ZE (go straight)
%   4 = PS (turn a little to the left)  5 = PB (turn a lot to the left)
fis = addOutput(fis, [-1.5 1.5], 'Name', 'w');
fis = addMF(fis, 'w', 'trimf', [-1.5 -1.5 -0.75], 'Name', 'NB');
fis = addMF(fis, 'w', 'trimf', [-1.2 -0.6  0   ], 'Name', 'NS');
fis = addMF(fis, 'w', 'trimf', [-0.4  0    0.4 ], 'Name', 'ZE');
fis = addMF(fis, 'w', 'trimf', [ 0    0.6  1.2 ], 'Name', 'PS');
fis = addMF(fis, 'w', 'trimf', [ 0.75 1.5  1.5 ], 'Name', 'PB');

% ------------------------------- rules --------------------------------
% Every row is one rule and has 6 numbers:
%     [ d   theta   v   w   weight   connector ]
% The first four numbers are the word numbers I wrote above.
% weight = 1 means the rule is fully used.
% connector = 1 means the two inputs are joined with AND.
%
% The idea behind the rules:
%  - For v: if the obstacle is near and in front of the robot, go slow.
%    If it is far away, or on the side or behind, there is no danger, so
%    go fast.
%  - For w: turn away from the obstacle. Obstacle on the left, turn
%    right. Obstacle on the right, turn left. Far away or behind, go
%    straight.
%  - Special case, obstacle exactly in front (theta = ZE): I chose to turn
%    left. If I did not choose a side, the "turn right" and "turn left"
%    rules would cancel each other, w would be 0 and the robot would
%    drive straight into the obstacle.
%
%   d       theta   v          w
rules = [
    1       1       2          3      1  1;   % Near   and NB : v Medium, w ZE
    1       2       1          5      1  1;   % Near   and NS : v Slow,   w PB
    1       3       1          5      1  1;   % Near   and ZE : v Slow,   w PB
    1       4       1          1      1  1;   % Near   and PS : v Slow,   w NB
    1       5       2          3      1  1;   % Near   and PB : v Medium, w ZE
    2       1       3          3      1  1;   % Medium and NB : v Fast,   w ZE
    2       2       2          4      1  1;   % Medium and NS : v Medium, w PS
    2       3       1          5      1  1;   % Medium and ZE : v Slow,   w PB
    2       4       2          2      1  1;   % Medium and PS : v Medium, w NS
    2       5       3          3      1  1;   % Medium and PB : v Fast,   w ZE
    3       1       3          3      1  1;   % Far    and NB : v Fast,   w ZE
    3       2       3          3      1  1;   % Far    and NS : v Fast,   w ZE
    3       3       3          3      1  1;   % Far    and ZE : v Fast,   w ZE
    3       4       3          3      1  1;   % Far    and PS : v Fast,   w ZE
    3       5       3          3      1  1;   % Far    and PB : v Fast,   w ZE
];
fis = addRule(fis, rules);

%% ---------------------------------------------------------------------
%  PART 3: Arrays to store the results
%  MATLAB starts counting at 1, not at 0. So x(1) is the starting value
%  (step 0 in the assignment), x(2) is step 1, and so on.
%  That is why the state arrays have N+1 places (steps 0 to N) and v and w
%  have N places (one command for each step).
%% ---------------------------------------------------------------------
x     = zeros(1, N+1);   % robot x
y     = zeros(1, N+1);   % robot y
phi   = zeros(1, N+1);   % robot heading (radians)
d     = zeros(1, N+1);   % distance to the obstacle (metres)
theta = zeros(1, N+1);   % angle of the obstacle (degrees)
v     = zeros(1, N);     % speed given by the fuzzy system
w     = zeros(1, N);     % turning speed given by the fuzzy system

% Put the starting values in the first place of each array.
x(1)   = x0;
y(1)   = y0;
phi(1) = phi0;

% The fuzzy system needs d and theta to start, so I compute them for the
% starting position with the same two formulas from the assignment.
d(1) = sqrt((xobs - x(1))^2 + (yobs - y(1))^2);
t0   = atan2(yobs - y(1), xobs - x(1)) - phi(1);
t0   = atan2(sin(t0), cos(t0));      % keeps the angle between -180 and 180 (explained below)
theta(1) = rad2deg(t0);              % the fuzzy system works in degrees

%% ---------------------------------------------------------------------
%  PART 4: Main loop (one turn of the loop = one step of 0.1 s)
%% ---------------------------------------------------------------------
for k = 1:N

    % (a) Ask the fuzzy system what to do.
    % First I make sure d is not bigger than dMax, because the system
    % only knows distances from 0 to dMax.
    d_in = min(d(k), dMax);
    out  = evalfis(fis, [d_in, theta(k)]);   % gives two numbers: [v w]
    v(k) = out(1);
    w(k) = out(2);

    % (b) Move the robot with the three equations from the assignment.
    % The order matters. The heading phi is updated first, and then the
    % new heading is used to update x and y.
    phi(k+1) = phi(k) + w(k) * dt;
    x(k+1)   = x(k)   + v(k) * cos(phi(k+1)) * dt;
    y(k+1)   = y(k)   + v(k) * sin(phi(k+1)) * dt;

    % (c) Measure d and theta again from the new position. These two
    % values will be the inputs of the next step.
    d(k+1) = sqrt((xobs - x(k+1))^2 + (yobs - y(k+1))^2);

    th = atan2(yobs - y(k+1), xobs - x(k+1)) - phi(k+1);
    % The assignment does not have this next line, I added it. The
    % subtraction can give an angle outside -180..180, for example 350
    % degrees, when in reality it means -10 degrees (a small turn to the
    % right). The fuzzy system would read 350 and turn the wrong way. This
    % line brings the angle back into the correct range. With only 20
    % steps it makes no difference, but on a long run it prevents mistakes.
    th = atan2(sin(th), cos(th));
    theta(k+1) = rad2deg(th);
end

%% ---------------------------------------------------------------------
%  PART 5: Print a table of the results and check for a collision
%% ---------------------------------------------------------------------
fprintf('\n step |    v     |    w     |    x     |    y     | phi(deg) |    d     | theta(deg)\n');
fprintf('------+----------+----------+----------+----------+----------+----------+-----------\n');
for k = 1:N+1
    % v and w only exist for steps 0 to N-1, so the last row has no value
    if k <= N, vk = v(k); wk = w(k); else, vk = NaN; wk = NaN; end
    fprintf(' %4d | %8.4f | %8.4f | %8.4f | %8.4f | %8.2f | %8.4f | %9.2f\n', ...
            k-1, vk, wk, x(k), y(k), rad2deg(phi(k)), d(k), theta(k));
end

% The smallest distance reached during the whole run
[dMin, kMin] = min(d);
fprintf('\nClosest distance to the obstacle: %.3f m (step %d)\n', dMin, kMin-1);
if dMin > obsR
    fprintf('No collision (obstacle radius %.2f m).\n', obsR);
else
    fprintf('COLLISION: change the rules or the membership functions.\n');
end

%% ---------------------------------------------------------------------
%  PART 6: Plots
%% ---------------------------------------------------------------------
steps = 0:N;                 % step numbers, used for the x axis

% Figure 1: the path of the robot in the plane
figure('Name', 'Trajectory', 'Color', 'w');
hold on; grid on; axis equal;
plot(x, y, 'b.-', 'LineWidth', 1.5, 'MarkerSize', 10);               % path
plot(x0, y0, 'go', 'MarkerSize', 11, 'MarkerFaceColor', 'g');        % start point
plot(x(end), y(end), 'bs', 'MarkerSize', 9, 'MarkerFaceColor', 'b'); % end point
a = linspace(0, 2*pi, 100);
fill(xobs + obsR*cos(a), yobs + obsR*sin(a), 'r', 'EdgeColor', 'k'); % obstacle as a circle
quiver(x(1:N), y(1:N), cos(phi(1:N)), sin(phi(1:N)), 0.3, 'k');      % small arrows = heading
xlabel('x (m)'); ylabel('y (m)');
title(sprintf('Fuzzy obstacle avoidance - %d steps', N));
legend('Path', 'Start (1,1)', 'End', 'Obstacle (3,3)', 'Heading', ...
       'Location', 'best');

% Figure 2: how d, theta, v and w change from step to step
figure('Name', 'Signals', 'Color', 'w');
subplot(4,1,1); plot(steps, d, 'o-', 'LineWidth', 1.3); grid on;
ylabel('d (m)');        title('Distance to the obstacle');
subplot(4,1,2); plot(steps, theta, 'o-', 'LineWidth', 1.3); grid on;
ylabel('\theta (deg)'); title('Angle of the obstacle relative to the heading');
subplot(4,1,3); stairs(0:N-1, v, 'LineWidth', 1.5); grid on;
ylabel('v (m/s)');      title('Fuzzy output 1: linear velocity v_k');
subplot(4,1,4); stairs(0:N-1, w, 'LineWidth', 1.5); grid on;
ylabel('w (rad/s)');    xlabel('step k');
title('Fuzzy output 2: angular velocity w_k (negative = turning right)');

% Figure 3: membership functions of the two inputs
figure('Name', 'Input MFs', 'Color', 'w');
subplot(2,1,1); plotmf(fis, 'input', 1); title('Input 1: distance d (m)');
subplot(2,1,2); plotmf(fis, 'input', 2); title('Input 2: angle \theta (deg)');

% Figure 4: membership functions of the two outputs
figure('Name', 'Output MFs', 'Color', 'w');
subplot(2,1,1); plotmf(fis, 'output', 1); title('Output 1: velocity v (m/s)');
subplot(2,1,2); plotmf(fis, 'output', 2); title('Output 2: angular velocity w (rad/s)');

% Figures 5 and 6: control surfaces.
% A control surface shows the output for every possible pair (d, theta).
% gensurf(fis, [1 2], 1) means: use inputs 1 and 2, and show output 1.
figure('Name', 'Surface v', 'Color', 'w');
gensurf(fis, [1 2], 1);  title('Control surface: v = f(d, \theta)');
figure('Name', 'Surface w', 'Color', 'w');
gensurf(fis, [1 2], 2);  title('Control surface: w = f(d, \theta)');

% If you want to see the rules working, remove the % below:
% ruleview(fis);
