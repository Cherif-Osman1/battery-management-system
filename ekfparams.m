%% ---- EKF model (shared with the observer) ----
ekf.Ts   = sens.Ts;
ekf.Cn   = est.Cn;   ekf.R0 = est.R0;   ekf.R1 = est.R1;   ekf.tau1 = est.tau1;
ekf.Ea   = bat.Ea*use_RT;   ekf.Rg = Rg;       % Ea = 0: constant 25 C resistances
ekf.soh_fb = soh_fb;
ekf.soc_tab = bat.soc_tab;   ekf.ocv_tab = bat.ocv_tab;
ekf.x0   = [est.SoC0'; zeros(1, Ns)];          % 2 x Ns initial SoC, V1 (used by observer too)
ekf.a    = exp(-ekf.Ts/ekf.tau1);

%% ---- Joint EKF tuning: x = [SoC; V1; theta; q], theta = R0 factor, q = 1/C ----
sig_soc_1h = 0.01;      % coulomb counting drift: 1 % SoC per hour           assumption
sig_v1     = 1e-3;      % V1 model error (V)                                 assumption
sig_th_1h  = 0.01;      % theta allowed drift: 1 %/h (sim only, real ageing is months)
sig_q_1h   = 0.001;     % capacity allowed drift: 0.1 %/h (sim only)
N1h        = 3600/ekf.Ts;                       % samples per hour

ekf.Q  = diag([ sig_soc_1h^2/N1h, ...
                sig_v1^2*(1 - ekf.a^2), ...
                sig_th_1h^2/N1h, ...
                0]);
ekf.R  = sens.V_sigma^2;                        % 4e-6 V^2

ekf.P0 = diag([ 0.10^2, ...                     % SoC +/-10 %
                (1e-3)^2, ...                   % V1 +/-1 mV (starts at rest)
                0.10^2, ...                     % theta +/-10 %
                0 ]);             % capacity +/-5 %
ekf.dI_step = 20;           % current change (A) counted as a step
sig_th_1h   = 1e-4;         % theta barely drifts between steps