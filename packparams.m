%% ---- Pack configuration ----
Ns = 4;                          % cells in series (change to 16 later)
rng(1);                          % fixed seed so results are reproducible
% Spread between cells (1 standard deviation)                  assumption
sig.Cn   = 0.01;                 % capacity, relative (1 %)
sig.R0   = 0.05;                 % ohmic resistance, relative (5 %)
sig.R1   = 0.05;                 % polarisation resistance, relative (5 %)
sig.SoC0 = 0.02;                 % initial SoC, absolute (2 points)
sig.T0   = 0;                    % initial temperature (C), 0 = all cells at T_amb

clip = @(x) max(min(x, 2), -2);  % limit draws to +/-2 std (no unrealistic cell)

bp.Cn   = bat.Cn * (1 + sig.Cn * clip(randn(Ns,1)));
bp.R0   = bat.R0 * (1 + sig.R0 * clip(randn(Ns,1)));
bp.R1   = bat.R1 * (1 + sig.R1 * clip(randn(Ns,1)));
bp.C1   = bat.tau1 ./ bp.R1;                       % same tau1 = 40 s for every cell
bp.SoC0 = SoC_mean(pack_test) + sig.SoC0 * clip(randn(Ns,1));
bp.SoC0 = min(max(bp.SoC0, 0), 1);                 % keep SoC in [0, 1]
bp.T0   = T_amb + sig.T0 * clip(randn(Ns,1));

% Print the drawn values
disp(table((1:Ns)', bp.Cn, 1e3*bp.R0, 1e3*bp.R1, bp.C1, 100*bp.SoC0, bp.T0, ...
    'VariableNames', {'Cell','Cn_Ah','R0_mOhm','R1_mOhm','C1_F','SoC0_pct','T0_C'}))
