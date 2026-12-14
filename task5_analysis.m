clear; close all; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

% Load the full 50-symbol recording made with task5_record.m
load(fullfile(root, 'data', 'task5', 'task5_realtime_capture.mat'), 'rxsignal', 'txbits', 'conf');

% --- 1. Run receiver WITHOUT phase tracking (Single Training) ---
conf.enable_phase_tracking = false;
[rxb_no_pt, conf_no_pt] = rxofdm(rxsignal, conf);
ber_no_pt = mean(rxb_no_pt ~= txbits);

% --- 2. Run receiver WITH phase tracking ---
conf.enable_phase_tracking = true;
[rxb_pt, conf_pt] = rxofdm(rxsignal, conf);
ber_pt = mean(rxb_pt ~= txbits);

fprintf('Task 5 | Max |rx| = %.3f | BER (no PT) = %.5f | BER (with PT) = %.5f\n', ...
    max(abs(rxsignal)), ber_no_pt, ber_pt);

% =========================================================================
% FIGURE 1: Channel Frequency Response & Impulse Response (Sec. 3.1, Fig. 6)
% =========================================================================
N     = conf.ofdm.ncarrier;
cplen = conf.ofdm.cplen;
bw    = conf.ofdm.bandwidth;
fc    = conf.f_c;
df    = bw / N;

% conf.debug.H_est is already centered [-BW/2, +BW/2)
H_freq = conf_no_pt.debug.H_est(:);
H_fft  = ifftshift(H_freq);

f_pass      = fc + (-N/2 : N/2 - 1).' * df;
H_mag_db    = 20 * log10(abs(H_freq) + eps);
H_phase_deg = mod(rad2deg(angle(H_freq)), 360);

% Channel Impulse Response via IFFT (baseband sample period Ts = 1/BW = 0.5 ms)
h_cir = ifft(H_fft);
h_abs = abs(h_cir);
h_db  = 20 * log10(h_abs + eps);
t_ms  = (0 : N - 1).' / bw * 1e3;

% Estimate channel delay spread within the causal CP window using 5% peak threshold (-26.02 dB)
[peak_val, pk_idx] = max(h_abs(1:cplen));
thresh_val   = 0.05 * peak_val;
thresh_db    = 20 * log10(thresh_val + eps);
sig_taps     = find(h_abs(1:cplen) >= thresh_val);
est_len_samp = sig_taps(end) - sig_taps(1) + 1;
est_len_ms   = (est_len_samp - 1) / bw * 1e3;

fprintf('Main CIR peak at sample %d (%.1f ms, includes cp_margin=%d) | Est. channel length: %d samples (%.1f ms) vs. CP = %d samples (%.1f ms)\n', ...
    pk_idx, t_ms(pk_idx), conf_no_pt.cp_margin, est_len_samp, est_len_ms, cplen, cplen/bw*1e3);

figure('Name', 'Task 5 - Channel Characterization', 'Position', [80 100 1120 500]);

subplot(2, 2, 1);
plot(f_pass, H_mag_db, 'LineWidth', 1.2);
grid on;
xlim([fc - bw/2, fc + bw/2]);
xlabel('Frequency [Hz]');
ylabel('Magnitude [dB]');
title('Channel Frequency Response (Magnitude)');

subplot(2, 2, 3);
plot(f_pass, H_phase_deg, 'LineWidth', 1.2);
grid on;
xlim([fc - bw/2, fc + bw/2]);
ylim([0 360]);
xlabel('Frequency [Hz]');
ylabel('Phase [Degrees]');
title('Channel Frequency Response (Phase)');

subplot(2, 2, [2 4]);
plot(t_ms(1:cplen), h_db(1:cplen), 'LineWidth', 1.2);
hold on;
yline(thresh_db, '--r', sprintf('5%% peak (%.1f dB)', thresh_db), 'LabelHorizontalAlignment', 'right');
xline(t_ms(sig_taps(1)), ':k');
xline(t_ms(sig_taps(end)), '--r', sprintf('Span: %d taps (%.1f ms)', est_len_samp, est_len_ms), ...
      'LabelOrientation', 'aligned', 'LabelVerticalAlignment', 'bottom');
grid on;
xlim([0, min(60, t_ms(cplen))]);
xlabel('Time [ms]');
ylabel('Magnitude [dB]');
title(sprintf('Channel Impulse Response | Est. Length: %d / %d CP samples', est_len_samp, cplen));

% =========================================================================
% FIGURE 2: Equalized QPSK Constellations & BER (Sec. 4.2.1, Fig. 14a & 14c)
% =========================================================================
ideal_qpsk = (1/sqrt(2)) * [1+1j, 1-1j, -1+1j, -1-1j];
eq_no_pt   = conf_no_pt.debug.Y_eq(:);
eq_pt      = conf_pt.debug.Y_pre(:);  % without the tracker's self-correction of each symbol (see numbers below)

figure('Name', 'Task 5 - Equalized QPSK Constellations', 'Position', [100 120 1000 450]);

subplot(1, 2, 1);
plot(real(eq_no_pt), imag(eq_no_pt), 'o', 'MarkerSize', 3);
hold on;
plot(real(ideal_qpsk), imag(ideal_qpsk), 'rx', 'MarkerSize', 10, 'LineWidth', 2);
grid on; axis equal; xlim([-2 2]); ylim([-2 2]);
xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
title(sprintf('Single Training (No PT): BER = %.5f', ber_no_pt));

subplot(1, 2, 2);
plot(real(eq_pt), imag(eq_pt), 'o', 'MarkerSize', 3);
hold on;
plot(real(ideal_qpsk), imag(ideal_qpsk), 'rx', 'MarkerSize', 10, 'LineWidth', 2);
grid on; axis equal; xlim([-2 2]); ylim([-2 2]);
xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
title(sprintf('With Phase Tracking: BER = %.5f', ber_pt));

% =========================================================================
% FIGURE 3: Tracked Phase Drift Across OFDM Symbols (Channel Time Stability)
% =========================================================================
theta_init  = angle(conf_pt.debug.H_est(:));
phase_drift = conf_pt.debug.theta_hist - theta_init; % N x n_data_syms

% Use top 50% highest-magnitude subcarriers to avoid noisy deep-fade notches
[~, sort_idx] = sort(abs(conf_pt.debug.H_est(:)), 'descend');
strong_idx    = sort_idx(1 : round(N/2));
med_drift     = median(phase_drift(strong_idx, :), 1);

n_syms  = size(phase_drift, 2);
sym_idx = 1 : n_syms;

figure('Name', 'Task 5 - Phase Drift Over Time', 'Position', [120 140 760 380]);
plot(sym_idx, phase_drift(strong_idx(1:20:end), :).', 'Color', [0.75 0.85 0.95]);
hold on;
plot(sym_idx, med_drift, 'b-', 'LineWidth', 2);
yline(pi/4, '--r', '+\pi/4 QPSK boundary');
yline(-pi/4, '--r', '-\pi/4 QPSK boundary');
grid on;
xlabel('OFDM Data Symbol Index');
ylabel('Tracked Phase Change [rad]');
title('Per-Subcarrier Phase Drift Relative to Training Symbol');
legend('Sample Strong Subcarriers', 'Median Drift (Top 50% Subcarriers)', 'Location', 'best');
% =========================================================================
% NUMBERS FOR THE REPORT (Sec. V)
% =========================================================================
fs   = conf.f_s;
A    = reshape(qpsk_map(txbits), N, []);        % sent data symbols
H0   = conf_no_pt.debug.H_est;

% Frequency selectivity across the band
fprintf('\n|H| varies by %.1f dB across the band; weakest subcarrier at %.0f Hz (%.1f dB below median)\n', ...
    max(H_mag_db) - min(H_mag_db), f_pass(H_mag_db == min(H_mag_db)), median(H_mag_db) - min(H_mag_db));
weak = f_pass(H_mag_db < median(H_mag_db) - 5);
fprintf('Subcarriers more than 5 dB below median: %d, between %.0f and %.0f Hz\n', numel(weak), min(weak), max(weak));

% In-band (7-9 kHz) SNR: frame vs. the silence recorded before it
bp       = bandpass(rxsignal(:), [fc - bw/2, fc + bw/2], fs);
frame_s  = conf_no_pt.debug.i_peak - conf.sc.txpulse_length;      % approx. first preamble sample
T_frame  = (conf.sc.nsyms * conf.sc.os_factor + 2 * conf.sc.txpulse_length) / fs ...
           + (size(A, 2) + 1) * (N + cplen) / bw;
P_noise  = mean(bp(round(0.2 * fs) : frame_s - round(0.3 * fs)).^2);
P_rx     = mean(bp(frame_s + round(0.6 * fs) : frame_s + round((T_frame - 0.1) * fs)).^2);
fprintf('Frame length %.1f s | in-band SNR (received vs. silence) %.1f dB\n', T_frame, 10*log10((P_rx - P_noise) / P_noise));

% SNR and phase error after equalization (all bits are correct, so the sent symbols are the reference).
% 'with PT' uses Y_pre: the per-subcarrier step of the tracker, applied to the symbol it was measured
% on, only pulls points toward their own decision (it can never change one), so it is left out.
for k = 1:2
    if k == 1, Y = conf_no_pt.debug.Y_eq; lab = 'no PT  '; else, Y = conf_pt.debug.Y_pre; lab = 'with PT'; end
    err_db = 10*log10(mean(abs(A(:)).^2) / mean(abs(Y(:) - A(:)).^2));
    fprintf('%s: SNR after equalization %.1f dB | largest phase error %.1f deg (QPSK limit 45)\n', ...
        lab, err_db, max(abs(angle(Y(:) ./ A(:)))) * 180/pi);
end

% Stability over the frame: common phase and gain of the strong half of the subcarriers
Ht   = conf_no_pt.debug.Z_data ./ A;
ph   = angle(sum(Ht(strong_idx, :) .* conj(H0(strong_idx)), 1)) * 180/pi;
gain = 20*log10(mean(abs(Ht(strong_idx, :)), 1) / mean(abs(H0(strong_idx))));
fprintf('Over the frame: common phase within %.1f deg of the training symbol (RMS %.1f deg) | gain RMS %.2f dB (range %.2f dB)\n', ...
    max(abs(ph)), rms(ph), rms(gain), max(gain) - min(gain));
