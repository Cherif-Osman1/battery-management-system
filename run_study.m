function run_study(names)
% Runs the test cases of the report and saves the signals in results/<case>.mat
%   run_study                  all cases
%   run_study("discharge_RT")  one case
% Every case logs coulomb counting, the observer and the EKF on the same measurements.
%         name              pack aged prof RT fb T_off
cases = {'discharge_25C',    1,   0,   3,  0, 0, 0
         'discharge_RT',     1,   0,   3,  1, 0, 0
         'discharge_Toff',   1,   0,   3,  1, 0, 0.5
         'dynamic_RT',       1,   0,   1,  1, 0, 0
         'aged_nominal',     3,   1,   2,  1, 0, 0
         'aged_feedback',    3,   1,   2,  1, 1, 0
         'new_nominal',      3,   0,   2,  1, 0, 0
         'new_feedback',     3,   0,   2,  1, 1, 0};
if nargin, cases = cases(ismember(cases(:,1), names), :); end
if ~isfolder('results'), mkdir results; end
for k = 1:size(cases,1)
    scenario = cell2struct(cases(k,2:7), {'pack_test','aged_test','prof_mode','use_RT','soh_fb','T_off'}, 2);
    assignin('base', 'scenario', scenario);          % read by bms_params (InitFcn)
    out = sim('battery_pack');
    t = (0:evalin('base','sens.Ts'):out.tout(end))';
    r = struct('t', t, 'scenario', scenario);
    for n = {'soc_true','T_meas','V_meas','I_meas','soc_cc','soc_obs','soc_ekf','C_rest','C_wls','theta'}
        s = out.logsout.get(n{1}).Values;  d = squeeze(s.Data);
        if size(d,1) ~= numel(s.Time), d = d'; end
        if n{1} == "soc_true", m = 'linear'; else, m = 'previous'; end
        [tu, iu] = unique(s.Time, 'last');
        r.(n{1}) = interp1(tu, d(iu,:), t, m, 'extrap');
    end
    for n = {'bp','est','ekf','bat','sens'}, r.(n{1}) = evalin('base', n{1}); end
    save(fullfile('results', [cases{k,1} '.mat']), '-struct', 'r');
    fprintf('%s done\n', cases{k,1});
end
evalin('base', 'clear scenario');
end
