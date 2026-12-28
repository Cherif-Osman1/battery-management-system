function plot_study()
% Figures of the report and table of errors, from the files saved by run_study.
if ~isfolder('figures'), mkdir figures; end
L = @(n) load(fullfile('results', [n '.mat']));
est = {'soc_cc','soc_obs','soc_ekf'};  nam = {'Coulomb counting','Luenberger observer','EKF'};
err = @(r, f) 100*(r.(f) - r.soc_true);
cells = {'cell 1','cell 2','cell 3','cell 4'};

% 1. OCV curve and its slope
r = L('discharge_RT');  x = 100*r.bat.soc_tab;  s = diff(r.bat.ocv_tab)./diff(r.bat.soc_tab);
f = newfig(16, 6, 2);
nexttile; plot(x, r.bat.ocv_tab, '-o', 'LineWidth', 1.4, 'MarkerSize', 3); grid on
xlabel('SoC (%)'); ylabel('OCV (V)'); title('Open-circuit voltage')
nexttile; stairs(x, 0.1./[s s(end)], 'LineWidth', 1.4); grid on; xlabel('SoC (%)'); ylabel('% of SoC per mV'); title('SoC error caused by 1 mV')
savefig_(f, 'ocv');

% 2. The three estimators on the same measurements: constant discharge
f = newfig(16, 6.2, 3);
for k = 1:3
    nexttile; plot(r.t/60, err(r, est{k}), 'LineWidth', 1.2); grid on; ylim([-13 7]); xlim([0 40])
    title(nam{k}); xlabel('Time (min)'); if k == 1, ylabel('SoC error (%)'); end
end
legend(cells, 'Location', 'south', 'NumColumns', 2); savefig_(f, 'compare_discharge');

% 3. Same on the dynamic profile
r = L('dynamic_RT');  f = newfig(16, 6.2, 3);
for k = 1:3
    nexttile; plot(r.t/60, err(r, est{k}), 'LineWidth', 0.8); grid on; ylim([-14 7]); xlim([0 120])
    title(nam{k}); xlabel('Time (min)'); if k == 1, ylabel('SoC error (%)'); end
end
legend(cells, 'Location', 'south', 'NumColumns', 2); savefig_(f, 'compare_dynamic');

% 4. Effect of the temperature in the model
f = newfig(16, 6.2, 2);  a = {L('discharge_25C'), L('discharge_RT')};  ti = {'Constant 25 °C resistances','Resistances follow the temperature'};
for k = 1:2
    nexttile; h = plot(a{k}.t/60, err(a{k}, 'soc_ekf'), 'LineWidth', 1.2); hold on
    set(gca, 'ColorOrderIndex', 1); plot(a{k}.t/60, err(a{k}, 'soc_obs'), ':', 'LineWidth', 1.2); grid on
    ylim([-4 9]); xlim([0 40]); title(ti{k}); xlabel('Time (min)'); if k == 1, ylabel('SoC error (%)'); end
end
legend(h, cells, 'Location', 'northwest'); savefig_(f, 'temperature');

% 5. Joint EKF, offline on the same measurements
r = L('discharge_RT');  [s1, th] = joint_ekf(r, false);  ra = L('aged_nominal');  s2 = joint_ekf(ra, true);
f = newfig(16, 6.2, 3);  c = colororder(f);
nexttile; h = plot(r.t/60, th, 'LineWidth', 1.2); hold on; for n = 1:4, yline(r.bp.R0(n)/r.est.R0, '--', 'Color', c(n,:)); end
grid on; xlabel('Time (min)'); ylabel('R_0 / nominal R_0'); title('Constant current: R_0'); xlim([0 40]); ylim([0.4 1.8]); legend(h, cells, 'Location', 'northeast')
nexttile; plot(r.t/60, 100*(s1 - r.soc_true), 'LineWidth', 1.2); grid on; xlabel('Time (min)'); ylabel('SoC error (%)'); title('Constant current: SoC'); xlim([0 40]); ylim([-13 13])
nexttile; plot(ra.t/60, 100*(s2 - ra.soc_true), 'LineWidth', 1.2); grid on; xlabel('Time (min)'); title('Capacity test: SoC'); xlim([0 153]); ylim([-13 13])
savefig_(f, 'joint_ekf');

% 6. SoH estimates on the aged pack
r = L('aged_feedback');  f = newfig(16, 6.2, 2);  c = colororder(f);
nexttile; plot(r.t/60, r.C_wls, 'LineWidth', 1.3); hold on; for n = 1:4, yline(r.bp.Cn(n), '--', 'Color', c(n,:)); end
grid on; xlabel('Time (min)'); ylabel('Capacity (Ah)'); title('Capacity'); xlim([0 153])
nexttile; h = plot(r.t/60, r.theta, 'LineWidth', 1.3); hold on; for n = 1:4, yline(r.bp.R0(n)/r.est.R0, '--', 'Color', c(n,:)); end
grid on; xlabel('Time (min)'); ylabel('R_0 / nominal R_0'); title('Resistance'); xlim([0 153]); legend(h, cells, 'Location', 'east'); savefig_(f, 'soh');

% 7. SoC of the aged pack without and with the SoH feedback
f = newfig(16, 6.2, 2);  a = {L('aged_nominal'), r};  ti = {'EKF with nominal parameters','EKF with estimated C and R_0'};
for k = 1:2
    nexttile; plot(a{k}.t/60, err(a{k}, 'soc_ekf'), 'LineWidth', 1.2); grid on; ylim([-13 13]); xlim([0 153])
    title(ti{k}); xlabel('Time (min)'); if k == 1, ylabel('SoC error (%)'); end
end
legend(cells, 'Location', 'southeast'); savefig_(f, 'feedback');

% Table: error of each cell after 15 min, and time to come within 3 % for good
fprintf('\n%-16s %-8s %-34s %-34s %-26s %s\n', 'case', 'est', 'min error (%), t > 15 min', 'max error (%)', 'final (%)', 'rms (%)');
d = dir('results/*.mat');
for i = 1:numel(d)
    r = load(fullfile('results', d(i).name));
    for k = 1:3
        e = err(r, est{k});  q = r.t > 900;
        fprintf('%-16s %-8s %-34s %-34s %-26s %.2f\n', d(i).name(1:end-4), est{k}(5:end), mat2str(min(e(q,:)),3), mat2str(max(e(q,:)),3), mat2str(e(end,:),3), sqrt(mean(e(q,:).^2, 'all')));
        if startsWith(d(i).name, 'discharge_RT')
            tc = arrayfun(@(n) max([0; r.t(abs(e(:,n)) > 3)]), 1:4);
            fprintf('   last time above 3 %%: %s s\n', mat2str(tc, 4));
        end
    end
    if contains(d(i).name, 'feedback'), fprintf('   C_wls %s | C_rest %s | true %s\n   theta %s | true %s\n', mat2str(r.C_wls(end,:),4), mat2str(r.C_rest(end,:),4), mat2str(r.bp.Cn',4), mat2str(r.theta(end,:),3), mat2str(r.bp.R0'/r.est.R0,3)); end
end
end

function f = newfig(w, h, nc)
f = figure('Visible', 'off', 'Units', 'centimeters', 'Position', [2 2 w h], 'Color', 'w', 'DefaultAxesFontSize', 8);
try theme(f, 'light'); catch, end
colororder(f, [0 114 178; 213 94 0; 0 158 115; 204 121 167]/255);  % readable for colour-blind readers
tiledlayout(f, 1, nc, 'TileSpacing', 'compact', 'Padding', 'compact');
end
function savefig_(f, name), exportgraphics(f, fullfile('figures', [name '.png']), 'Resolution', 250); close(f); end
