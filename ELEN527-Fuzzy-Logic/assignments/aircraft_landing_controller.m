%% Fuzzy aircraft landing controller (Mamdani)
% Student : Mario Makhlouta (A2220007)
% Course  : ELEN 527 Fuzzy Logic Control
%
% Inputs  : height h (ft) and vertical velocity v (ft/s)
% Output  : net vertical control force f (lbf)
% Method  : Mamdani, min for AND and implication, max for aggregation,
%           centroid defuzzification.
% Needs   : MATLAB with the Fuzzy Logic Toolbox (object API: mamfis).
% Note    : simplified point-mass model, not a real autopilot.

clear; clc; close all;

%% 1. Simulation settings
dt    = 1;        % time step (s)
mass  = 1;        % slug, so acceleration = force
tEnd  = 600;      % total simulated time (s)
h0    = 1000;     % start height (ft)
v0    = -20;      % start velocity (ft/s), negative = going down
opts  = evalfisOptions('NumSamplePoints', 601);

%% 2. Fuzzy sets: {name, shape, parameters}
heightSets = {'NZ','trimf', [0 0 300];
              'S' ,'trimf', [100 300 500];
              'M' ,'trimf', [300 800 1300];
              'L' ,'trimf', [500 1000 1000]};

% velocity and force share the same five sets
speedSets  = {'DL','trapmf',[-30 -30 -20 -10];
              'DS','trimf', [-20 -10 0];
              'Z' ,'trimf', [-10 0 10];
              'US','trimf', [0 10 20];
              'UL','trapmf',[10 20 30 30]};

%% 3. Build the system
fis = mamfis('Name', 'FuzzyLanding', ...
             'AndMethod', 'min', 'OrMethod', 'max', ...
             'ImplicationMethod', 'min', 'AggregationMethod', 'max', ...
             'DefuzzificationMethod', 'centroid');

fis = addInput(fis,  [0 1000], 'Name', 'Height');
fis = addInput(fis,  [-30 30], 'Name', 'Velocity');
fis = addOutput(fis, [-30 30], 'Name', 'Force');

for k = 1:size(heightSets,1)
    fis = addMF(fis, 'Height', heightSets{k,2}, heightSets{k,3}, ...
                'Name', heightSets{k,1});
end
for k = 1:size(speedSets,1)
    fis = addMF(fis, 'Velocity', speedSets{k,2}, speedSets{k,3}, ...
                'Name', speedSets{k,1});
    fis = addMF(fis, 'Force',    speedSets{k,2}, speedSets{k,3}, ...
                'Name', speedSets{k,1});
end

%% 4. Rule table (rows = height set, columns = velocity set)
% Entries are force-set numbers: 1=DL 2=DS 3=Z 4=US 5=UL
%            DL DS Z US UL
famTable = [ 5  5  3  2  2;    % NZ
             5  4  3  2  1;    % S
             4  3  2  1  1;    % M
             3  2  1  1  1];   % L

ruleList = zeros(0,5);
for i = 1:size(famTable,1)
    for j = 1:size(famTable,2)
        % [height set, velocity set, force set, weight, AND]
        ruleList(end+1,:) = [i j famTable(i,j) 1 1]; %#ok<SAGROW>
    end
end
fis = addRule(fis, ruleList);
disp(showrule(fis));

%% 5. Test points and the defuzzification comparison
tests  = [1000 -20; 800 -10; 300 -10; 0 -20; 0 0; 1000 20];
forces = evalfis(fis, tests, opts);
disp(table(tests(:,1), tests(:,2), forces, ...
     'VariableNames', {'Height_ft','Velocity_ftps','Force_lbf'}));

fisMom = fis;
fisMom.DefuzzificationMethod = 'mom';
fprintf('Start point (1000 ft, -20 ft/s): centroid = %.4f lbf, MOM = %.4f lbf\n', ...
        forces(1), evalfis(fisMom, [1000 -20], opts));

%% 6. Plots of the fuzzy sets and the control surface
figure('Name', 'Fuzzy sets');
subplot(3,1,1); plotmf(fis, 'input', 1);  title('Height (ft)');
subplot(3,1,2); plotmf(fis, 'input', 2);  title('Velocity (ft/s)');
subplot(3,1,3); plotmf(fis, 'output', 1); title('Force (lbf)');

figure('Name', 'Control surface');
gensurf(fis);
title('Force as a function of height and velocity');

%% 7. Closed-loop simulation
% The new height uses the OLD velocity (explicit Euler step).
t = 0;  h = h0;  v = v0;
runLog = zeros(0,4);
status  = 'Time limit reached';

while t <= tEnd
    f = evalfis(fis, [h v], opts);
    runLog(end+1,:) = [t h v f]; %#ok<SAGROW>

    if h <= 1 && abs(v) <= 1
        status = 'Landed: h <= 1 ft and |v| <= 1 ft/s';
        break
    end

    hNew = h + v*dt;
    vNew = v + (f/mass)*dt;

    if hNew < 0
        status = 'Stopped: next step would be below the ground';
        break
    elseif hNew > 1000 || abs(vNew) > 30
        status = 'Stopped: state left the fuzzy input range';
        break
    end

    h = hNew;  v = vNew;  t = t + dt;
end

result = array2table(runLog, 'VariableNames', ...
         {'Time_s','Height_ft','Velocity_ftps','Force_lbf'});
disp(result(1:4,:));
fprintf('%s\n', status);
fprintf('At t = %d s: h = %.3f ft, v = %.4f ft/s\n', ...
        runLog(end,1), runLog(end,2), runLog(end,3));

figure('Name', 'Closed-loop response');
labels = {'Height (ft)', 'Velocity (ft/s)', 'Force (lbf)'};
for k = 1:3
    subplot(3,1,k);
    plot(runLog(:,1), runLog(:,k+1), 'LineWidth', 1.5);
    ylabel(labels{k}); grid on;
end
xlabel('Time (s)');
subplot(3,1,1); title(status);

%% 8. Save the results next to this script
folder = fileparts(mfilename('fullpath'));
if isempty(folder), folder = pwd; end
writetable(result, fullfile(folder, 'landing_log.csv'));
writeFIS(fis, fullfile(folder, 'fuzzy_landing'));
