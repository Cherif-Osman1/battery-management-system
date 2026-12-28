%% ---- Capacity estimator, method 1: Ah counting between rests (kept for comparison) ----
cap.Ts       = sens.Ts;
cap.C0       = est.Cn;        % initial capacity (Ah)
cap.I_rest   = 5;             % rest threshold (A), far above offset + noise
cap.t_rest   = 180;           % rest time before reading the OCV (s), ~4.5 tau1
cap.soc_low  = 0.15;          % OCV reliable below this SoC...
cap.soc_high = 0.90;          % ...and above this SoC
cap.dsoc_min = 0.50;          % minimum SoC window between two points
cap.alpha    = 0.3;           % filter weight of a new measurement
cap.soc_tab  = bat.soc_tab;  cap.ocv_tab = bat.ocv_tab;

%% ---- Capacity estimator, method 2: weighted least squares over many windows ----
capw.Ts        = sens.Ts;
capw.C0        = est.Cn;       % prior capacity (Ah)
capw.sigC0     = 0.05*est.Cn;  % prior uncertainty (14 Ah)
capw.sig_vm    = 3e-3;         % voltage model uncertainty (V): noise + model error
capw.sig_max = 0.0105;     % sigma_SoC <= ~1 %, includes the 20-30 % band
capw.sig_Ioff  = 0.5;          % current offset uncertainty (A)
capw.dsoc_ckpt = 0.03;         % new checkpoint every 3 % of SoC
capw.dx_min    = 0.30;         % minimum window (30 % of SoC)
capw.t_start   = 60;           % ignore the EKF start-up transient (s)
capw.soc_tab   = bat.soc_tab;  capw.ocv_tab = bat.ocv_tab;


%% ---- Resistance estimator (at current steps) ----
res.dI_step = 20;            % current change (A) counted as a step
res.beta    = 0.3;           % filter weight of a new measurement
res.R0      = est.R0;  res.Ea = bat.Ea;  res.Rg = Rg;