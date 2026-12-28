%% ---- Luenberger observer (fixed gain) ----
% Model x(k+1) = A x(k) + B I(k), x = [SoC; V1], designed at 25 C
% Observer: x(k+1) = f(x, I, T) + L (V_meas - y_hat)   (obs_soc.m block)
obs.Ts = sens.Ts;
obs.a  = exp(-obs.Ts/est.tau1);
obs.A  = [1 0; 0 obs.a];
obs.B  = [-obs.Ts/(3600*est.Cn); est.R1*(1-obs.a)];

obs.s0 = 0.2;                    % design OCV slope dOCV/dSoC (V per unit SoC), LFP plateau
obs.C  = [obs.s0 -1];            % linearized output, used only to design L

obs.tau_soc = 300;               % desired SoC error time constant at s0 (s)
obs.tau_v1  = 20;                % desired V1 error time constant (s)
p_obs = exp(-obs.Ts ./ [obs.tau_soc obs.tau_v1]);   % discrete poles
obs.L = place(obs.A', obs.C', p_obs)';              % pole placement (duality)

%% ---- Observer checks ----
fprintf('Observability rank (one cell): %d\n', rank(obsv(obs.A, obs.C)));
fprintf('Observer gain L = [%.4e ; %.4e]\n', obs.L(1), obs.L(2));
fprintf('Observer poles: %s\n', mat2str(eig(obs.A - obs.L*obs.C), 6));
