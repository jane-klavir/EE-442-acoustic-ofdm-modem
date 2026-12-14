%% Extension 1 - Analysis of the channel-estimation recordings
% Loads every ce_*.mat made by audiotrans_ce.m (static and moving) and compares the methods:
%   1 single training (baseline)   2 periodic training (K)
%   3 comb, P = 2, linear interpolation   4 comb, P = 2, DFT interpolation
clear; close all; clc;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fileparts(mfilename('fullpath')), fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

data_dir = fullfile(root, 'data', 'task6');   % recordings live in data/task6
d = dir(fullfile(data_dir, 'ce_*.mat'));
if isempty(d), error('No ce_*.mat recordings found. Run audiotrans_ce.m first.'); end

rows = {};                                     % scenario, label, BER, overhead, rate, file, method
R = struct();                                  % kept results for the figures
for f = 1 : numel(d)
    S = load(fullfile(data_dir, d(f).name));
    conf = S.conf;
    [res, c] = rxofdm_ce(S.rxsignal, conf);
    fr = c.ce.fr;
    T  = (conf.ofdm.ncarrier + conf.ofdm.cplen) / conf.ofdm.bandwidth;
    rate = conf.nbits / (conf.sc.nsyms / conf.sc.f_sym + fr.n_sym * T);   % net bit rate (bit/s)
    m = fieldnames(res);
    for i = 1 : numel(m)
        lab = method_label(m{i}, conf);
        ber = mean(res.(m{i}).rxbits ~= S.txbits);
        rows(end + 1, :) = {S.scenario, lab, ber, fr.overhead, rate, d(f).name, m{i}}; %#ok<AGROW>
        key = matlab.lang.makeValidName([S.scenario '_' lab]);
        R.(key) = struct('res', res.(m{i}), 'conf', c, 'txbits', S.txbits, 'label', lab, 'scenario', S.scenario, ...
                        'is_comb2', strcmp(m{i}, 'comb_dft') && conf.ce.P == 2);
    end
end

% ---------------- Table ----------------
[~, ord] = sortrows(rows(:, [1 2]));
rows = rows(ord, :);
fprintf('%-8s %-34s %10s %10s %12s %10s\n', 'Scenario', 'Method', 'BER', 'Overhead', 'Rate (b/s)', 'eta');
for r = 1 : size(rows, 1)
    fprintf('%-8s %-34s %10.5f %9.0f%% %12.0f %10.3f\n', rows{r, 1}, rows{r, 2}, rows{r, 3}, ...
        100 * rows{r, 4}, rows{r, 5}, rows{r, 5} / 2000);
end

% ---------------- Figure 1: BER per method, static vs moving ----------------
labs = unique(rows(:, 2), 'stable');  scen = unique(rows(:, 1), 'stable');
B = nan(numel(labs), numel(scen));
for r = 1 : size(rows, 1)
    B(strcmp(labs, rows{r, 2}), strcmp(scen, rows{r, 1})) = rows{r, 3};
end
figure('Name', 'Ext 1 - BER per method', 'Position', [60 60 1000 450]);
bar(categorical(labs, labs), max(B, 1e-5)); set(gca, 'YScale', 'log'); grid on;
yline(0.01, '--k', '1 %'); ylabel('BER (1e-5 = no errors)'); legend(scen, 'Location', 'northwest');
title('Channel estimation methods in the real acoustic channel');

% ---------------- Figure 2: trade-off BER vs net bit rate ----------------
figure('Name', 'Ext 1 - Trade-off', 'Position', [80 80 800 450]); hold on;
mk = {'o', 's'};
for s = 1 : numel(scen)
    sel = strcmp(rows(:, 1), scen{s});
    scatter([rows{sel, 5}], max([rows{sel, 3}], 1e-5), 60, mk{min(s, 2)}, 'filled');
    text([rows{sel, 5}] + 15, max([rows{sel, 3}], 1e-5), rows(sel, 2), 'FontSize', 8);
end
set(gca, 'YScale', 'log'); grid on; xlabel('Net bit rate (bit/s)'); ylabel('BER');
legend(scen, 'Location', 'best'); title('Accuracy vs. spectral efficiency of the training');

% ---------------- Figures 3+: constellations and channel over time, per scenario ----------------
keys = fieldnames(R);
for s = 1 : numel(scen)
    ks = keys(cellfun(@(k) strcmp(R.(k).scenario, scen{s}), keys));
    figure('Name', ['Ext 1 - constellations, ' scen{s}], 'Position', [100 100 1400 600]);
    for i = 1 : numel(ks)
        subplot(2, ceil(numel(ks) / 2), i);
        Y = R.(ks{i}).res.Y_data;
        plot(Y(:), '.', 'MarkerSize', 3); axis equal; grid on; xlim([-2 2]); ylim([-2 2]);
        title(sprintf('%s\nBER = %.4f', R.(ks{i}).label, mean(R.(ks{i}).res.rxbits ~= R.(ks{i}).txbits)), 'FontSize', 8);
    end

    % channel over time from the comb P = 2 recording (a fresh estimate in every symbol)
    kc = ks(cellfun(@(k) R.(k).is_comb2, ks));
    if ~isempty(kc)
        X = R.(kc{1});  H = X.res.H;  cf = X.conf;  N = cf.ofdm.ncarrier;
        Ts = (N + cf.ofdm.cplen) / cf.ofdm.bandwidth;
        t  = (0 : size(H, 2) - 1) * Ts;
        f  = cf.f_c + (-N/2 : N/2-1) * cf.ofdm.bandwidth / N;
        [~, srt] = sort(abs(H(:, 1)), 'descend');  st = srt(1 : N/2);
        rel = H(st, :) ./ H(st, 1);
        cph = unwrap(angle(sum(abs(H(st, 1)).^2 .* rel, 1)));
        figure('Name', ['Ext 1 - channel over time, ' scen{s}], 'Position', [120 120 1100 420]);
        subplot(1, 2, 1);
        imagesc(t, f, 20 * log10(abs(H))); axis xy; colorbar;
        xlabel('Time (s)'); ylabel('Frequency (Hz)'); title(sprintf('|H(t,f)| (dB), %s, comb P = 2 + DFT', scen{s}));
        subplot(1, 2, 2);
        yyaxis left;  plot(t, rad2deg(cph), '-'); ylabel('Common phase (deg)');
        yyaxis right; plot(t, rad2deg(rms(angle(rel .* exp(-1j * cph)), 1)), '-', ...
                           t, rms(20 * log10(abs(rel)), 1) * 10, '--');
        ylabel('phase spread (deg) / |H| change (dB x 10)');
        grid on; xlabel('Time (s)'); title('Channel change relative to the first symbol');
        legend('common phase', 'per-subcarrier phase spread', '|H| change x 10', 'Location', 'best');
        fprintf('\n%s: over %.1f s the common phase moved %.0f deg (mean offset %.3f Hz)\n', ...
            scen{s}, t(end), rad2deg(cph(end) - cph(1)), (cph(end) - cph(1)) / (2 * pi * t(end)));
    end
end

% ======================================================================
function lab = method_label(m, conf)
    switch m
        case 'single',     lab = '1 Single training (baseline)';
        case 'periodic',   lab = sprintf('2 Periodic training (K = %d)', conf.ce.K);
        case 'comb'
            lab = sprintf('3 Comb, linear interpolation (P = %d)', conf.ce.P);
        case 'comb_dft',   lab = sprintf('4 Comb + DFT interpolation (P = %d)', conf.ce.P);
    end
end
