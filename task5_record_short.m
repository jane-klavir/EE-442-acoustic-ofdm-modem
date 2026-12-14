%% Task 5: Real Acoustic Channel Verification (Computer Speaker & Microphone)
clear; close all; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));
if ~exist(fullfile(root, 'output'), 'dir'), mkdir(fullfile(root, 'output')); end % new recordings go here (ignored by git)

% --- Configuration (shortened to 15 OFDM data symbols -> ~6.3 s active audio) ---
conf.audiosystem           = 'audio';
conf.ofdm.bandwidth        = 2000;
conf.ofdm.ncarrier         = 512;
conf.ofdm.cplen            = 256;
conf.modulation_order      = 2;
n_data_syms                = 15;
conf.nbits                 = conf.ofdm.ncarrier * conf.modulation_order * n_data_syms;
conf.f_c                   = 8000;

conf.sc.f_sym              = 1000;
conf.sc.nsyms              = 500;
conf.f_s                   = 48000;
conf.bitsps                = 16;

conf.ofdm.spacing          = conf.ofdm.bandwidth / conf.ofdm.ncarrier;
conf.sc.os_factor          = conf.f_s / conf.sc.f_sym;
conf.ofdm.os_factor        = conf.f_s / (conf.ofdm.ncarrier * conf.ofdm.spacing);
conf.sc.txpulse_length     = 20 * conf.sc.os_factor;
conf.sc.txpulse            = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);
conf.cp_margin             = 8; % Extra CP backoff for real-room acoustic timing jitter

% --- 1. Generate & Transmit Signal ---
txbits = randi([0 1], conf.nbits, 1);
[txsignal, conf] = txofdm(txbits, conf);

rawtxsignal = [zeros(conf.f_s, 1); txsignal; zeros(conf.f_s, 1)];
rawtxsignal = [rawtxsignal, rawtxsignal]; % Drive both stereo channels
audiowrite('out.wav', rawtxsignal, conf.f_s);

% Device IDs from your audiodevinfo output:
%   out_id: 5 = External USB Speaker, 6 = Laptop Realtek Speaker
%   in_id : 2 = Laptop Built-in Mic,  1 = External USB Mic
out_id = 4;
in_id  = 2;

playobj = audioplayer(rawtxsignal, conf.f_s, conf.bitsps, out_id);
recobj  = audiorecorder(conf.f_s, conf.bitsps, 1, in_id);

disp('Starting real acoustic recording (keep hands off laptop & stay quiet)...');
record(recobj);
pause(1.5);
playblocking(playobj);
pause(1.5);
stop(recobj);
disp('Recording complete.');

rawrx = double(getaudiodata(recobj, 'int16')) / double(intmax('int16'));
peak_val = max(abs(rawrx));
fprintf('\nMax recorded |rx| = %.3f (target 0.10 to 0.85; >=0.99 indicates clipping)\n', peak_val);

% Save raw recording for offline debugging and regenerating report plots
save(fullfile(root, 'output', 'real_audio_capture.mat'), 'rawrx', 'txbits', 'conf', 'n_data_syms');

% --- 2. Decode (Compare Static Equalization vs. Phase Tracking) ---
conf.enable_phase_tracking = false;
[rxbits_noPT, ~] = rxofdm(rawrx, conf);

conf.enable_phase_tracking = true;
[rxbits_PT, conf_rx] = rxofdm(rawrx, conf);

ber_noPT = mean(rxbits_noPT ~= txbits);
ber_PT   = mean(rxbits_PT   ~= txbits);
fprintf('Real Acoustic Channel BER:\n');
fprintf('  Without Phase Tracking: %.5f (%d / %d bit errors)\n', ...
    ber_noPT, sum(rxbits_noPT ~= txbits), conf.nbits);
fprintf('  With Phase Tracking:    %.5f (%d / %d bit errors)\n', ...
    ber_PT, sum(rxbits_PT ~= txbits), conf.nbits);

% --- 3. Real Channel Characterization Plots ---
N      = conf.ofdm.ncarrier;
Ncp    = conf.ofdm.cplen;
f_axis = linspace(-conf.ofdm.bandwidth/2, conf.ofdm.bandwidth/2 - conf.ofdm.spacing, N);
tau_ms = (0 : N - 1) / conf.ofdm.bandwidth * 1000;
a_true = reshape(qpsk_map(txbits), N, []);

H_tf = conf_rx.debug.Z_data ./ a_true;
H0   = conf_rx.debug.H_est;
cir  = abs(ifft(ifftshift(H0)));
cir_n = cir / max(cir);

% Shift PDP back by cp_margin so main acoustic peak sits near 0 ms
cir_aligned = circshift(cir_n, -conf.cp_margin);
sig_taps = find(cir_aligned(1:N/2) >= 0.05);
fprintf('Estimated real-room delay spread (>5%% peak): %.1f ms (%d baseband samples)\n', ...
    (max(sig_taps) - 1)/conf.ofdm.bandwidth*1000, max(sig_taps));

figure('Name', 'Task 5: Real Acoustic Channel Results', 'Position', [80 80 1200 760]);

subplot(2, 3, 1);
plot(conf_rx.debug.sync_metric); grid on;
xlabel('Sample Index'); ylabel('Normalized Metric');
title('Frame Sync Correlation Peak');

subplot(2, 3, 2);
plot(f_axis, 20*log10(abs(H0) / max(abs(H0)) + 1e-12), 'LineWidth', 1.2); grid on;
xlabel('Baseband Frequency (Hz)'); ylabel('Magnitude (dB)');
title('Measured Frequency Response |H(f)|');

subplot(2, 3, 3);
plot(tau_ms, 20*log10(cir_aligned + 1e-12), 'LineWidth', 1.2); hold on;
xline(Ncp / conf.ofdm.bandwidth * 1000, '--r', 'CP (128 ms)');
yline(-26, ':k', '5% Threshold');
grid on; ylim([-50 5]); xlabel('Relative Delay (ms)'); ylabel('Normalized Power (dB)');
title('Measured Power Delay Profile (Room Echoes)');

subplot(2, 3, 4);
imagesc(1:n_data_syms, f_axis, 20*log10(abs(H_tf) + 1e-12));
axis xy; colorbar; xlabel('OFDM Symbol Index'); ylabel('Baseband Freq (Hz)');
title('|H(n,f)| Evolution Over Time (dB)');

subplot(2, 3, 5);
sc_idx = [64, 256, 448];
phase_evol = unwrap(angle(H_tf(sc_idx, :) ./ H_tf(sc_idx, 1)), [], 2);
plot(1:n_data_syms, phase_evol.', 'LineWidth', 1.4); grid on;
xlabel('OFDM Symbol Index'); ylabel('Unwrapped Phase (rad)');
legend('Low SC', 'Mid SC', 'High SC', 'Location', 'best');
title('Phase Evolution Over Time');

subplot(2, 3, 6);
scatter(real(conf_rx.debug.Y_eq(:)), imag(conf_rx.debug.Y_eq(:)), 8, '.');
axis equal; grid on; xlim([-2 2]); ylim([-2 2]);
xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
title(sprintf('Equalized QPSK Constellation (BER = %.4f)', ber_PT));