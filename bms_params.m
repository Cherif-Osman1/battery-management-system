%% bms_params.m - Cell and pack parameters for the BMS project
% Structures: bat = cell parameters, bp = pack parameters
% (cell and pack are built-in MATLAB functions, do not use them as names)
% Cell: CATL 280 Ah LFP, model CB310 (specification Rev 1.0, B-sample)
% Values marked SPEC come from the specification; the others are from
% literature and must be cited separately in the report.
% Sign convention: I > 0 = discharge, I < 0 = charge
clearvars -except scenario; clc;   % scenario: optional overrides set by run_study.m

%% ---- Test settings (change only here) ----
pack_test  = 3;                  % initial SoC: 1 = ~90 %, 2 = ~20 %, 3 = ~96 % (capacity test)
SoC_mean   = [0.90 0.20 0.96];   % mean initial SoC for each pack_test
aged_test  = 1;                  % 0 = normal pack, 1 = cell 2 R0 x1.5, cell 3 capacity x0.85
prof_mode  = 2;                  % 1 = dynamic profile, 2 = capacity test, 3 = constant 140 A
use_RT     = 1;                  % 1 = estimators correct R0, R1 with the measured temperature
soh_fb     = 1;                  % 1 = estimated capacity and resistance are fed to the EKF
T_off      = 0;                  % temperature sensor offset (C), 0.5 for the robustness test
if exist('scenario', 'var')
    for f = fieldnames(scenario)', eval([f{1} ' = scenario.' f{1} ';']); end
end

%% ---- Cell ----
cellparams;

%% ---- BMS protection thresholds (per cell) ----            SPEC 4.5
prot.U_stop_charge   = 3.65;     % request end of charge (V)
prot.U_ovp1          = 3.69;     % 1st overcharge protection: force stop (V)
prot.U_ovp2          = 3.80;     % 2nd overcharge protection: stop + lock (V)
prot.U_stop_dis      = 2.60;     % request end of discharge / reduce current (V)
prot.U_uvp1          = 2.50;     % 1st over-discharge protection: force stop (V)
prot.U_uvp2          = 2.00;     % 2nd over-discharge protection: stop + lock (V)
prot.t_charge_max    = 8*3600;   % charging time-out (s)                    SPEC 4.5.10

%% ---- Pack (draws bp with rng(1)) ----
packparams;

% Aged cells, applied after the random draws
if aged_test
    bp.R0(2) = 1.5  * bp.R0(2);  % cell 2: resistance +50 %
    bp.Cn(3) = 0.85 * bp.Cn(3);  % cell 3: capacity -15 %
    fprintf('Aged test: R0(2) = %.4f mOhm, Cn(3) = %.1f Ah\n', 1e3*bp.R0(2), bp.Cn(3));
end

fprintf('Pack %dS of CATL 280 Ah: Unom = %.1f V, E = %.2f kWh\n', ...
    Ns, Ns*bat.Unom, Ns*bat.E/1000);
fprintf('Max continuous current: charge %.0f A, discharge %.0f A\n', ...
    bat.Imax_c, bat.Imax_d);

%% ---- Sensors ----                                    assumption
sens.Ts      = 0.1;      % BMS sample time (s)
sens.I_sigma = 0.5;      % current noise, 1 std (A)
sens.I_off   = 0.5;      % current offset (A)
sens.V_sigma = 2e-3;     % cell voltage noise, 1 std (V)
sens.V_off   = 0;        % cell voltage offset (V), set 2e-3 for the bias test
sens.T_off   = T_off;    % temperature sensor offset (C)
sens.T_sigma = 0.5;      % temperature noise, 1 std (C)

%% ---- BMS estimator settings (what the BMS believes, nominal values) ----
est.Cn   = bat.Cn;               % 280 Ah, not the true bp.Cn
est.R0   = bat.R0;
est.R1   = bat.R1;
est.tau1 = bat.tau1;
est.SoC0 = 0.80*ones(Ns,1);      % initial SoC guess: bp.SoC0 = perfect start, 0.80 = wrong start

%% ---- Estimators ----
ekfparams;          % EKF model + joint EKF tuning (keep q frozen: 4th entries of Q, P0 = 0)
obsparams;          % Luenberger observer gain
sohestimator;       % slow capacity estimator (cap struct)

%% ---- Current profile ----                             positive = discharge
prof.Tstep = 10;                                      % duration of each value (s)
switch prof_mode
    case 1   % dynamic profile, repeats every 700 s
        prof.I = [   0*ones(1,6),  ...               % 60 s rest first: SoC from OCV
                   140*ones(1,30), ...               % 300 s discharge at 0.5C
                     0*ones(1,6),  ...               % 60 s rest
                   280*ones(1,2),  ...               % 20 s pulse at 1C
                   140*ones(1,20), ...               % 200 s discharge
                  -140*ones(1,6) ];                  % 60 s charge
        Tsim = 2*3600;
    case 2   % capacity test: deep discharge then charge, runs once
        prof.I = [   0*ones(1,30),  ...              % 300 s rest  -> first OCV point (> 90 %)
                   140*ones(1,500), ...              % 5000 s discharge at 0.5C
                     0*ones(1,60),  ...              % 600 s rest  -> second OCV point (cell 3 ~13 %)
                  -140*ones(1,300), ...              % 3000 s charge -> feedback test
                     0*ones(1,30) ];                 % 300 s rest
        Tsim = numel(prof.I)*prof.Tstep;             % 9200 s
    case 3   % constant discharge at 0.5C
        prof.I = 140*ones(1,240);
        Tsim = 2400;
end
fprintf('Profile %d: length %.0f s, mean current %.1f A, Tsim = %.0f s\n', ...
        prof_mode, numel(prof.I)*prof.Tstep, mean(prof.I), Tsim);