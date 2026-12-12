% SNR sweep (Task 1, question 3)
% Finds the lowest emulator SNR at which the default configuration still
% reaches BER < 1 %, and saves the results to output/snr_sweep_<timestamp>/.

clear; close all; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

%% Sweep settings
channel = 1;               % emulator channel (1 = AWGN)
snrs    = 0:1:20;          % dB
ntrials = 5;               % independent runs per SNR
target  = 0.01;            % BER threshold

%% Output folder
outdir = fullfile(root, 'output', ['snr_sweep_' char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'))]);
mkdir(outdir);

%% Sweep
ber   = zeros(size(snrs));
nerrs = zeros(size(snrs));
nbits = zeros(size(snrs));
tic;
for i = 1:numel(snrs)
    for t = 1:ntrials
        conf = make_conf(channel, snrs(i));                 % fresh config every trial
        txbits = randi([0 1], conf.nbits, 1);               % fresh random data

        [txsignal, conf] = txofdm(txbits, conf);
        rawtx    = [zeros(conf.f_s,1); txsignal; zeros(conf.f_s,1)];   % same padding as audiotrans
        rxsignal = channel_emulator(rawtx, conf);
        [rxbits, ~] = rxofdm(rxsignal, conf);

        nerrs(i) = nerrs(i) + sum(rxbits ~= txbits);
        nbits(i) = nbits(i) + numel(txbits);
    end
    ber(i) = nerrs(i) / nbits(i);
    fprintf('SNR %2d dB: BER %.5f  (%d errors / %d bits)  [%.0f s]\n', ...
            snrs(i), ber(i), nerrs(i), nbits(i), toc);
end

%% Threshold: lowest SNR from which the BER stays below target
ok = ber < target;
idx = find(~ok, 1, 'last') + 1;                 % first point after the last failing one
if isempty(idx), idx = 1; end
if idx <= numel(snrs)
    snr_min = snrs(idx);
    fprintf('\nBER < %.0f%% for SNR >= %d dB (channel %d)\n', 100*target, snr_min, channel);
else
    snr_min = NaN;
    fprintf('\nBER never stays below %.0f%% in this range\n', 100*target);
end

%% Plot (points with 0 errors are drawn at a floor so they stay visible)
floor_ber = 0.5 / max(nbits);
fig = figure('Name', 'SNR sweep');
semilogy(snrs, max(ber, floor_ber), 'o-', 'LineWidth', 1.2); grid on; hold on;
plot(snrs(nerrs == 0), floor_ber*ones(1, nnz(nerrs == 0)), 'v', 'MarkerFaceColor', 'w');
yline(target, 'r--', sprintf('BER = %g%%', 100*target));
if ~isnan(snr_min), xline(snr_min, 'k:', sprintf('%d dB', snr_min)); end
xlabel('Emulator SNR [dB]'); ylabel('BER');
title(sprintf('Channel %d, default config, %d trials x %d bits', channel, ntrials, conf.nbits));
legend({'BER', 'no errors (upper bound)'}, 'Location', 'southwest');

%% Save
conf_used = make_conf(channel, NaN);                         % settings, for the record
save(fullfile(outdir, 'results.mat'), 'snrs', 'ber', 'nerrs', 'nbits', ...
     'ntrials', 'channel', 'target', 'snr_min', 'conf_used');
writetable(table(snrs(:), ber(:), nerrs(:), nbits(:), ...
           'VariableNames', {'snr_db', 'ber', 'errors', 'bits'}), ...
           fullfile(outdir, 'results.csv'));
savefig(fig, fullfile(outdir, 'ber_vs_snr.fig'));
exportgraphics(fig, fullfile(outdir, 'ber_vs_snr.pdf'), 'ContentType', 'vector');
exportgraphics(fig, fullfile(outdir, 'ber_vs_snr.png'), 'Resolution', 200);
fprintf('Saved results to %s\n', outdir);


%% ------------------------------------------------------------------------
function conf = make_conf(channel, snr)
% Same configuration as audiotrans.m (keep the two in sync).
conf.audiosystem  = 'emulator';
conf.emulator_idx = channel;
conf.emulator_snr = snr;

conf.nbits = 512*2*50;
conf.f_c   = 8000;

conf.sc.f_sym = 1000;
conf.sc.nsyms = 500;

conf.ofdm.bandwidth   = 2000;
conf.ofdm.ncarrier    = 512;
conf.ofdm.cplen       = 256;
conf.modulation_order = 2;

conf.f_s    = 48000;
conf.bitsps = 16;

conf.ofdm.spacing   = conf.ofdm.bandwidth/conf.ofdm.ncarrier;
conf.sc.os_factor   = conf.f_s/conf.sc.f_sym;
conf.ofdm.os_factor = conf.f_s/(conf.ofdm.ncarrier*conf.ofdm.spacing);

conf.sc.txpulse_length = 20*conf.sc.os_factor;
conf.sc.txpulse        = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);
end
