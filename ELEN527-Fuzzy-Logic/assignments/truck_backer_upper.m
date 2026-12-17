%% Fuzzy truck backer-upper (Mamdani)
% Course   : ELEN 527 Fuzzy Logic Control  (Dr. Issam Dagher)
% Students : Mario Makhlouta (A2220007) and Rabih Kiwan   (pair work)
% Task     : back a truck to the loading dock so that it arrives with
%            x = 10 and phi = 90 degrees.
%
% Inputs  : x   = horizontal position, range [0 20]
%           phi = truck angle with the horizontal, range [-90 270] (degrees)
% Output  : theta = steering angle, range [-40 40] (degrees)
% Method  : Mamdani, min (AND), min (implication), max (aggregation),
%           centroid defuzzification, 25 rules (5 x 5 FAM table).
% Needs   : MATLAB with the Fuzzy Logic Toolbox (object API: mamfis).
% Same system can be built with the "fuzzy" designer window and saved as
% truck.fis (see the report).

clear; clc; close all;

%% 1. Settings
b        = 4;        % truck length
x0       = 1;        % start position x(1)
phi0     = 0;        % start angle phi(1) (degrees)
y0       = 0;        % start y(1) (only used for the plot)
maxSteps = 200;      % safety limit on the number of steps
yDock    = 15;       % ASSUMED: the dock line is at y = 15 (stop there)
opts     = evalfisOptions('NumSamplePoints', 801);

%% 2. Fuzzy sets {name, shape, parameters}
xSets   = {'LL','trapmf',[0 0 4 6];
           'L' ,'trimf', [4 7 10];
           'CE','trimf', [8 10 12];
           'R' ,'trimf', [10 13 16];
           'RR','trapmf',[14 16 20 20]};

phiSets = {'VRR','trapmf',[-90 -90 0 45];
           'VR' ,'trimf', [0 45 90];
           'VE' ,'trimf', [75 90 105];
           'VL' ,'trimf', [90 135 180];
           'VLL','trapmf',[135 180 270 270]};

thSets  = {'NN','trapmf',[-40 -40 -20 -10];
           'N' ,'trimf', [-20 -10 -5];
           'NS','trimf', [-10 -5 0];
           'Z' ,'trimf', [-5 0 5];
           'PS','trimf', [0 5 10];
           'P' ,'trimf', [5 10 20];
           'PP','trapmf',[10 20 40 40]};

%% 3. Build the system
fis = mamfis('Name', 'truck', ...
             'AndMethod', 'min', 'OrMethod', 'max', ...
             'ImplicationMethod', 'min', 'AggregationMethod', 'max', ...
             'DefuzzificationMethod', 'centroid');

fis = addInput(fis,  [0 20],    'Name', 'x');
fis = addInput(fis,  [-90 270], 'Name', 'phi');
fis = addOutput(fis, [-40 40],  'Name', 'theta');

for k = 1:size(xSets,1)
    fis = addMF(fis, 'x',   xSets{k,2},   xSets{k,3},   'Name', xSets{k,1});
end
for k = 1:size(phiSets,1)
    fis = addMF(fis, 'phi', phiSets{k,2}, phiSets{k,3}, 'Name', phiSets{k,1});
end
for k = 1:size(thSets,1)
    fis = addMF(fis, 'theta', thSets{k,2}, thSets{k,3}, 'Name', thSets{k,1});
end

%% 4. Rules: FAM table (rows = phi set, columns = x set)
% theta-set numbers: 1=NN 2=N 3=NS 4=Z 5=PS 6=P 7=PP
%            LL  L CE  R RR
fam = [      2  1  1  1  2;     % VRR
             3  2  2  2  3;     % VR
             5  5  4  3  3;     % VE
             5  6  6  6  5;     % VL
             6  7  7  7  6];    % VLL

ruleList = zeros(0,5);
for p = 1:5            % phi set
    for q = 1:5        % x set
        % [x set, phi set, theta set, weight, AND]
        ruleList(end+1,:) = [q p fam(p,q) 1 1]; %#ok<SAGROW>
    end
end
fis = addRule(fis, ruleList);
fprintf('Number of rules: %d\n', numel(fis.Rules));

%% 5. Fuzzy sets and control surface
figure('Name','Fuzzy sets');
subplot(3,1,1); plotmf(fis,'input',1);  title('x');
subplot(3,1,2); plotmf(fis,'input',2);  title('phi (deg)');
subplot(3,1,3); plotmf(fis,'output',1); title('theta (deg)');

figure('Name','Control surface');
gensurf(fis);
title('theta as a function of x and phi');

%% 6. Check: first step from x = 1, phi = 0
th1 = evalfis(fis, [x0 phi0], opts);
fprintf('theta(1) for (x=%g, phi=%g) = %.4f deg (should be negative)\n', ...
        x0, phi0, th1);

%% 7. Closed-loop simulation (the handwritten algorithm)
x     = zeros(1, maxSteps+1);   phi = x;   y = x;   theta = zeros(1, maxSteps);
x(1)  = x0;   phi(1) = phi0;   y(1) = y0;
nSteps = maxSteps;

for i = 1:maxSteps
    theta(i) = evalfis(fis, [x(i) phi(i)], opts);

    x(i+1)   = x(i) + cosd(phi(i) + theta(i)) + sind(theta(i))*sind(phi(i));
    phi(i+1) = phi(i) - asind(2*sind(theta(i))/b);
    y(i+1)   = y(i) + sind(phi(i) + theta(i)) - sind(theta(i))*cosd(phi(i));

    if y(i+1) >= yDock          % the truck reached the dock line
        nSteps = i;
        break
    end
end

x = x(1:nSteps+1);  phi = phi(1:nSteps+1);  y = y(1:nSteps+1);
theta = theta(1:nSteps);

fprintf('Stopped after %d steps at y = %.2f\n', nSteps, y(end));
fprintf('Final state: x = %.3f (target 10), phi = %.3f deg (target 90)\n', ...
        x(end), phi(end));

result = table((1:nSteps+1).', x.', phi.', y.', [theta NaN].', ...
         'VariableNames', {'Step','x','phi_deg','y','theta_deg'});
disp(result(1:8,:));

%% 8. Plots
figure('Name','Truck path');
plot(x, y, 'b-o', 'LineWidth', 1.3, 'MarkerSize', 4); hold on;
plot(x(1), y(1), 'gs', 'MarkerFaceColor', 'g');
plot(10, yDock, 'rx', 'MarkerSize', 10, 'LineWidth', 2);
xlabel('x'); ylabel('y'); grid on; axis equal;
legend('path', 'start', 'target (x = 10)', 'Location', 'best');
title('Truck path');

figure('Name','States and control');
subplot(3,1,1); plot(0:nSteps, x,   'LineWidth', 1.3); ylabel('x');         grid on;
subplot(3,1,2); plot(0:nSteps, phi, 'LineWidth', 1.3); ylabel('phi (deg)'); grid on;
subplot(3,1,3); plot(1:nSteps, theta, 'LineWidth', 1.3); ylabel('theta (deg)'); grid on;
xlabel('step');

%% 9. Save the controller (same name as in the handwritten notes)
folder = fileparts(mfilename('fullpath'));
if isempty(folder), folder = pwd; end
writeFIS(fis, fullfile(folder, 'truck'));       % creates truck.fis
writetable(result, fullfile(folder, 'truck_log.csv'));
