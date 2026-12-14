%% Extension 2 - Throughput analysis of one run of audiotrans_tp.m
% By default analyses only the NEWEST run (all tp_*.mat files with the latest time stamp).
% To analyse other runs, list their stamps, e.g. run_stamp = {'20261213_030700', '20261213_033000'}
% (useful when only some configurations were recorded again in a second run).
clear; close all; clc;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fileparts(mfilename('fullpath')), fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

run_stamp = {};                                   % {} = newest run in data/task6

data_dir = fullfile(root, 'data', 'task6');   % recordings live in data/task6
d = dir(fullfile(data_dir, 'tp_*.mat'));
if isempty(d), error('No tp_*.mat recordings found. Run audiotrans_tp.m first.'); end
stamps = cellfun(@(s) s(end - 18 : end - 4), {d.name}, 'UniformOutput', false);
if isempty(run_stamp)
    us = sort(stamps);  run_stamp = us(end);    % yyyymmdd_HHMMSS sorts by time
end
if ischar(run_stamp), run_stamp = {run_stamp}; end
d = d(ismember(stamps, run_stamp));
fprintf('Run(s) %s: %d recordings\n\n', strjoin(run_stamp, ', '), numel(d));

n = numel(d);
lab = cell(n, 1);  sl = cell(n, 1);
BER = zeros(n, 1);  RATE = zeros(n, 1);  ETA = zeros(n, 1);  SNR = zeros(n, 1);
Y = cell(n, 1);  S = cell(n, 1);  F = cell(n, 1);  Mv = zeros(n, 1);  Bv = zeros(n, 1);  DEF = false(n, 1);
for i = 1 : n
    L = load(fullfile(data_dir, d(i).name));  conf = L.conf;
    DEF(i) = isfield(conf.tp, 'default') && conf.tp.default;
    if DEF(i)                                     % default system: your rxofdm.m
        conf.enable_phase_tracking = true;
        [rb, c] = rxofdm(L.rxsignal, conf);
        A = reshape(qpsk_map(L.txbits), conf.ofdm.ncarrier, []);
        c.debug.snr_sc = -10 * log10(mean(abs(c.debug.Y_eq - A).^2, 2));
        conf.tp.n_sym = conf.tp.nd + 1;
    else
        [rb, c] = rxofdm_tp(L.rxsignal, conf);
    end
    B = conf.ofdm.bandwidth;  N = conf.ofdm.ncarrier;
    Tsym = (N + conf.ofdm.cplen) / B;
    RATE(i) = conf.nbits / (conf.sc.nsyms / conf.sc.f_sym + conf.tp.n_sym * Tsym);
    ETA(i)  = RATE(i) / B;
    BER(i)  = mean(rb ~= L.txbits);
    SNR(i)  = median(c.debug.snr_sc);
    lab{i}  = tp_label(conf);  sl{i} = tp_label(conf, true);
    Mv(i) = conf.tp.M;  Bv(i) = B;
    Y{i} = c.debug.Y_eq;  S{i} = c.debug.snr_sc;
    F{i} = conf.f_c + (-N/2 : N/2-1).' * B / N;
end

% ---------------- Table ----------------
[~, o] = sort(RATE);
fprintf('%-52s %9s %9s %6s %9s\n', 'Configuration', 'BER', 'Rate b/s', 'eta', 'SNR dB');
for i = o.'
    flag = '';
    if BER(i) < 0.01, flag = '  < 1 %'; elseif BER(i) < 0.10, flag = '  < 10 %'; end
    fprintf('%-52s %9.5f %9.0f %6.2f %9.1f%s\n', lab{i}, BER(i), RATE(i), ETA(i), SNR(i), flag);
end
ok = find(BER < 0.10);  [~, j] = max(RATE(ok));  j = ok(j);
fprintf('\nHighest rate with BER < 10 %%: %s -> %.0f bit/s, BER %.4f\n', lab{j}, RATE(j), BER(j));
ok = find(BER < 0.01);
if ~isempty(ok), [~, j] = max(RATE(ok)); j = ok(j);
    fprintf('Highest rate with BER < 1 %%:  %s -> %.0f bit/s, BER %.4f\n', lab{j}, RATE(j), BER(j)); end

% ---------------- Figure 1: rate vs BER (one point per configuration) ----------------
figure('Name', 'Ext 2 - Throughput vs BER', 'Position', [60 60 900 480]);
semilogy(RATE / 1000, max(BER, 1e-5), 'o', 'MarkerSize', 8, 'MarkerFaceColor', [0 0.45 0.74]); hold on;
text(RATE / 1000 + 0.25, max(BER, 1e-5), sl, 'FontSize', 8);
yline(0.10, '--r', 'BER = 10 %');  yline(0.01, ':k', 'BER = 1 %');
grid on; xlabel('Net bit rate (kbit/s)'); ylabel('BER'); xlim([0 1.25 * max(RATE) / 1000]);
title('Throughput vs. BER (real acoustic channel)');

% ---------------- Figure 2: SNR across the widest band ----------------
[~, w] = max(Bv);
figure('Name', 'Ext 2 - SNR across the band', 'Position', [80 80 900 380]);
plot(F{w} / 1000, movmean(S{w}, 15), 'LineWidth', 1.3); hold on;
xline((8000 - 1000) / 1000, ':k'); xline((8000 + 1000) / 1000, ':k', 'default 2 kHz band');
grid on; xlabel('Frequency (kHz)'); ylabel('SNR per subcarrier (dB, smoothed)');
title(sprintf('Effective SNR across the band (%s)', sl{w}));

% ---------------- Figure 3: four representative constellations ----------------
ok = find(BER < 0.10);  [~, best] = max(RATE(ok));  best = ok(best);   % best configuration
pick = unique([find(DEF, 1), ...
               find(Mv == 16 & Bv == 2000 & ~DEF, 1), ...
               find(Mv == 64 & Bv == 2000, 1), ...
               best], 'stable');
figure('Name', 'Ext 2 - Constellations', 'Position', [100 100 900 800]);
for k = 1 : numel(pick)
    i = pick(k);
    subplot(2, ceil(numel(pick) / 2), k);
    plot(Y{i}(:), '.', 'MarkerSize', 2); axis equal; grid on; xlim([-1.6 1.6]); ylim([-1.6 1.6]);
    title(sprintf('%s\nBER = %.4f', sl{i}, BER(i)));
    if i == best, title(sprintf('BEST: %s\nBER = %.4f', sl{i}, BER(i))); end
end
