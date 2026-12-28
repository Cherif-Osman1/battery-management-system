
%% ---- Cell parameters ----
bat.Cn      = 280;              % typical capacity (Ah)                    SPEC 2.1.1
bat.E       = 896;              % typical energy (Wh)                      SPEC 2.1.2
bat.Unom    = bat.E/bat.Cn;   % nominal voltage = 3.2 V
bat.Umax    = 3.65;             % charge cut-off, 100 % SoC (V)            SPEC 2.1.3
bat.Umin    = 2.5;              % discharge cut-off, 0 % SoC, T > 0 C (V)   SPEC 2.1.3
bat.Umin_cold = 2.0;            % discharge cut-off for T <= 0 C (V)        SPEC 2.3.3
bat.mass    = 5.36;             % cell mass (kg)                           SPEC 2.1.9
bat.Rth = 1.5; %assumption
bat.cp = 1000; %assumption
T_amb = 25;
bat.T0 = T_amb;

% Power limits are given in P (1P = 896 W). Currents at nominal voltage:
bat.Pmax_c  = 0.5*bat.E;       % standard charge power 0.5P (W)           SPEC 2.2.1
bat.Pmax_d  = 1.0*bat.E;       % max continuous discharge power 1.0P (W)  SPEC 2.3.2
bat.Imax_c  = bat.Pmax_c/bat.Unom;   % = 140 A
bat.Imax_d  = bat.Pmax_d/bat.Unom;   % = 280 A
bat.Ipulse  = 500;              % pulse discharge 500 A for 10 s (A)       SPEC 2.5.2

% Resistance. The spec gives the 1 kHz AC impedance, which is lower than
% the DC resistance seen by the model. Use it as a starting point and
% increase R0 if you find DC/HPPC data for this bat.
bat.R0      = 0.16e-3;          % 1 kHz impedance, fresh, 40 % SoC (ohm)   SPEC 2.1.4
bat.R1      = 0.30e-3;          % polarisation resistance (ohm)            literature
bat.tau1    = 40;               % RC time constant (s)                     literature
bat.C1      = bat.tau1/bat.R1;
bat.eta_c   = 0.995;            % coulombic efficiency in charge           assumption
bat.SoC0    = 0.5;              % initial SoC for single-cell tests

% OCV(SoC) for LFP (representative curve, replace with a published one)
bat.soc_tab = [0 0.05 0.10 0.20 0.30 0.40 0.50 0.60 0.70 0.80 0.90 0.95 1.00];
bat.ocv_tab = [2.50 3.00 3.18 3.24 3.27 3.29 3.30 3.31 3.32 3.33 3.35 3.40 3.60];

%% ---- Temperature limits and derating (in P, 1P = 896 W) ----
bat.Tmax       = 60;            % absolute max cell temperature (C)        SPEC 5.2
bat.Tch_range  = [0 60];        % charging allowed (C)                     SPEC 2.2.5
bat.Tdis_range = [-20 60];      % discharging allowed (C)                  SPEC 2.3.5
derate.T        = [0    5    10   15   20   25   45   50   55   60];
derate.Pch      = [0    0.12 0.3  0.5  0.8  1.0  0.8  0.5  0.25 0];  % SPEC 2.2.7.1
derate.Pdis     = [0.2  0.2  0.3  1.0  1.0  1.0  1.0  0.5  0.5  0];  % SPEC D-rate table

%% ---- Ageing and end of life ----
bat.EOL_capacity = 0.60*bat.Cn;  % stop using below 168 Ah               SPEC 3.1
bat.EOL_R_factor = 2.0;           % or resistance above 200 % of initial  SPEC 3.1
bat.cycle_life   = 6000;          % cycles at 25 C, standard conditions   SPEC 2.1.14
bat.self_dis     = 0.035;         % self-discharge per month (max)        SPEC 2.1.6

bat.Ea   = 25e3;      % activation energy for R0, R1 (J/mol)        assumption (typical LFP)
bat.Tref = 25;        % reference temperature of R0, R1 (C)
Rg       = 8.314;     % gas constant (J/(mol K))