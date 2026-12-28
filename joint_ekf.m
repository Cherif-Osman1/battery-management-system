function [soc, th, C] = joint_ekf(r, est_q)
% Joint EKF on logged measurements: x = [SoC; V1; theta; q], theta = R0 factor, q = 1/C (1/Ah).
% r: struct saved by run_study. est_q = false freezes the capacity. Kept as an experiment: see the report.
e = r.ekf;  Ts = e.Ts;  Ns = size(r.V_meas,2);  N = numel(r.t);  N1h = 3600/Ts;
s_q = est_q * [0.05 0.001] / e.Cn;                       % initial 5 %, drift 0.1 % per hour
Q = diag([0.01^2/N1h, 1e-3^2*(1-e.a^2), 0.01^2/N1h, s_q(2)^2/N1h]);
soc = zeros(N,Ns);  th = soc;  C = soc;
for n = 1:Ns
    x = [r.est.SoC0(n); 0; 1; 1/e.Cn];
    P = diag([0.10^2, 1e-3^2, 0.10^2, s_q(1)^2]);
    for k = 1:N
        I = r.I_meas(k);  kT = exp(r.bat.Ea/e.Rg*(1/(r.T_meas(k,n)+273.15) - 1/298.15));
        z = min(max(x(1),0),1);
        j = min(find(e.soc_tab <= z, 1, 'last'), numel(e.soc_tab)-1);
        s = (e.ocv_tab(j+1)-e.ocv_tab(j)) / (e.soc_tab(j+1)-e.soc_tab(j));
        H = [s, -1, -kT*e.R0*I, 0];
        y = e.ocv_tab(j) + s*(z-e.soc_tab(j)) - x(2) - x(3)*kT*e.R0*I;
        K = P*H' / (H*P*H' + e.R);
        x = x + K*(r.V_meas(k,n) - y);  P = (eye(4) - K*H)*P;
        soc(k,n) = x(1);  th(k,n) = x(3);  C(k,n) = 1/x(4);
        a = exp(-Ts/(e.tau1*kT));
        F = [1 0 0 -Ts/3600*I; 0 a 0 0; 0 0 1 0; 0 0 0 1];
        x = [x(1) - Ts/3600*x(4)*I; a*x(2) + e.R1*kT*(1-a)*I; x(3); x(4)];
        P = F*P*F' + Q;
    end
end
end
