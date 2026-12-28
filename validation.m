%% validation.m - Values for the validation tables of the report
% 1) Run the simulation for one test
% 2) Set "test" below to 1, 2 or 3, then run this script
% Needs the To Workspace signals I_cell, V_cell, SoC_cell (Timeseries, sample time 0)

test = 2;   % 1 = discharge 0.5C, 2 = pulses, 3 = charge 0.5C

if exist('out', 'var')   % if "Single simulation output" is enabled
    I_cell = out.I_cell;  V_cell = out.V_cell;  SoC_cell = out.SoC_cell;
end

t   = I_cell.Time;
i   = I_cell.Data(:);
v   = V_cell.Data(:);
soc = SoC_cell.Data(:);

switch test
    case {1, 3}   % constant-current tests
        duration_h = (t(end) - t(1)) / 3600;
        Q_Ah = trapz(t, i) / 3600;             % > 0 in discharge, < 0 in charge
        E_Wh = trapz(t, v .* i) / 3600;
        fprintf('Duration        : %.2f h\n', duration_h);
        fprintf('Charge          : %.1f Ah\n', abs(Q_Ah));
        fprintf('Energy          : %.0f Wh\n', abs(E_Wh));
        fprintf('Final SoC       : %.1f %%\n', 100*soc(end));
        fprintf('Final voltage   : %.3f V\n', v(end));

    case 2        % pulse test: first pulse only
        on    = i > 0.5*max(i);
        k_on  = find(diff(on) == 1, 1) + 1;    % first sample with current
        k_off = find(diff(on) == -1, 1) + 1;   % first sample after the pulse
        Ip    = mean(i(k_on:k_off-1));         % pulse current (A)
        Tp    = t(k_off) - t(k_on);            % pulse duration (s)

        % --- Voltage response ---
        drop_instant = v(k_on-1) - v(k_on);    % jump when the current starts
        drop_slow    = v(k_on) - v(k_off-1);   % extra drop during the pulse
        rise_instant = v(k_off) - v(k_off-1);  % jump when the current stops

        fprintf('Pulse            : %.0f A for %.1f s\n', Ip, Tp);
        fprintf('Instant drop     : %.1f mV (expected %.1f)\n', ...
                1e3*drop_instant, 1e3*bat.R0*Ip);
        fprintf('Drop during pulse: %.1f mV (expected %.1f)\n', ...
                1e3*drop_slow, 1e3*bat.R1*Ip*(1 - exp(-Tp/bat.tau1)));
        fprintf('Instant rise     : %.1f mV\n', 1e3*rise_instant);

        % --- Parameter identification ---
        % R0 from the instantaneous jump at the end of the pulse
        R0 = rise_instant / Ip;

        % Relaxation after the pulse: V(t) = Vinf - A*exp(-(t - t_off)/tau)
        k_end = find(t > t(k_off) + 300, 1);   % 300 s of relaxation
        tr    = t(k_off:k_end) - t(k_off);
        vr    = v(k_off:k_end);
        Vinf  = vr(end);
        cost  = @(p) sum((Vinf - vr - p(1)*exp(-tr/p(2))).^2);
        p     = fminsearch(cost, [Vinf - vr(1), 30]);
        A     = p(1);  tau1 = p(2);

        % R1 from the relaxation amplitude: A = R1*Ip*(1 - exp(-Tp/tau1))
        R1 = A / (Ip * (1 - exp(-Tp/tau1)));
        C1 = tau1 / R1;

        fprintf('\nIdentified parameters (model values in brackets):\n');
        fprintf('R0   = %.3f mOhm  (%.3f)\n', 1e3*R0, 1e3*bat.R0);
        fprintf('R1   = %.3f mOhm  (%.3f)\n', 1e3*R1, 1e3*bat.R1);
        fprintf('tau1 = %.1f s      (%.1f)\n', tau1, bat.tau1);
        fprintf('C1   = %.0f F   (%.0f)\n', C1, bat.C1);
end