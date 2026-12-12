%% Task 3: characterize emulated channels 2 to 5
clear; close all; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

% --- Default Configuration (matches audiotrans.m) ---
conf.audiosystem      = 'emulator';
conf.nbits            = 512 * 2 * 50;
conf.f_c              = 8000;
conf.sc.f_sym         = 1000;
conf.sc.nsyms         = 500;
conf.ofdm.bandwidth   = 2000;
conf.ofdm.ncarrier    = 512;
conf.ofdm.cplen       = 256;
conf.modulation_order = 2;
conf.f_s              = 48000;
conf.bitsps           = 16;

conf.ofdm.spacing      = conf.ofdm.bandwidth / conf.ofdm.ncarrier;
conf.sc.os_factor      = conf.f_s / conf.sc.f_sym;
conf.ofdm.os_factor    = conf.f_s / (conf.ofdm.ncarrier * conf.ofdm.spacing);
conf.sc.txpulse_length = 20 * conf.sc.os_factor;
conf.sc.txpulse        = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);

N      = conf.ofdm.ncarrier;
Ncp    = conf.ofdm.cplen;
T_ofdm = (N + Ncp) / conf.ofdm.bandwidth; % 0.384 s
f_axis = linspace(-conf.ofdm.bandwidth/2, conf.ofdm.bandwidth/2 - conf.ofdm.spacing, N);
tau_ms = (0 : N - 1) / conf.ofdm.bandwidth * 1000;

% Generate one baseline frame
rng(1); % Reproducible results for report figures
txbits = randi([0 1], conf.nbits, 1);
[txsignal, conf] = txofdm(txbits, conf);
rawtxsignal = [zeros(conf.f_s, 1); txsignal; zeros(conf.f_s, 1)];
a_true = reshape(qpsk_map(txbits), N, []);

bits_per_sym = N * conf.modulation_order;

%% ================= TASK 3: Characterize Channels ID 2 to 5 =================
fprintf('\n=== TASK 3 (Channels 2 to 5 @ 100 dB SNR) ===\n');

for ch = 2 : 5
    conf.emulator_idx = ch;
    conf.emulator_snr = 100;
    conf.enable_phase_tracking = true;
    conf.cp_margin = 0; % Set to 0 for exact absolute delay readout in PDP

    rx_ch = channel_emulator(rawtxsignal, conf);
    [rxb_ch, conf_ch] = rxofdm(rx_ch, conf);

    H_tf = conf_ch.debug.Z_data ./ a_true;
    H0   = conf_ch.debug.H_est;

    % Impulse response & 5% amplitude delay spread (-26 dB threshold)
    cir    = abs(ifft(ifftshift(H0)));
    cir_n  = cir / max(cir);
    pdp_db = 20 * log10(cir_n + 1e-12);
    % Consider causal region (first half of IFFT = 0..128 ms) for delay spread
    sig_taps = find(cir_n(1:N/2) >= 0.05);
    delay_spread_ms = (max(sig_taps) - 1) / conf.ofdm.bandwidth * 1000;

    fprintf('Ch %d -> BER (with PT) = %.4f | Delay spread (>5%% peak) = %.1f ms (%d samples)\n', ...
        ch, mean(rxb_ch ~= txbits), delay_spread_ms, max(sig_taps));

    sc_idx = [64, 256, 448];
    phase_evol = unwrap(angle(H_tf(sc_idx, :) ./ H_tf(sc_idx, 1)), [], 2);

    figure('Name', sprintf('Task 3: Channel ID %d', ch), 'Position', [100 100 1100 720]);
    subplot(2, 2, 1);
    plot(f_axis, 20*log10(abs(H0) / max(abs(H0)) + 1e-12), 'LineWidth', 1.2);
    grid on; xlabel('Baseband Frequency (Hz)'); ylabel('Magnitude (dB)');
    title(sprintf('Ch %d: Frequency Response |H(f)|', ch));

    subplot(2, 2, 2);
    plot(tau_ms, pdp_db, 'LineWidth', 1.2); hold on;
    xline(Ncp / conf.ofdm.bandwidth * 1000, '--r', 'CP (128 ms)');
    yline(-26, ':k', '5% Threshold');
    grid on; ylim([-60 5]); xlabel('Delay (ms)'); ylabel('Normalized Power (dB)');
    title(sprintf('Ch %d: Power Delay Profile (CIR)', ch));

    subplot(2, 2, 3);
    imagesc(1:50, f_axis, 20*log10(abs(H_tf) + 1e-12));
    axis xy; colorbar; xlabel('OFDM Symbol Index'); ylabel('Baseband Freq (Hz)');
    title(sprintf('Ch %d: |H(n,f)| Over Time (dB)', ch));

    subplot(2, 2, 4);
    plot(1:50, phase_evol.', 'LineWidth', 1.4);
    grid on; xlabel('OFDM Symbol Index'); ylabel('Unwrapped Phase (rad)');
    legend('SC 64 (Low)', 'SC 256 (Mid)', 'SC 448 (High)', 'Location', 'best');
    title(sprintf('Ch %d: Phase Evolution Over Time', ch));

    % Extra targeted diagnostics for Channels 3, 4, and 5
    if ch == 3
        [pks, locs] = findpeaks(pdp_db(1:N/2), 'MinPeakHeight', -30);
        disp(table((locs - 1)/conf.ofdm.bandwidth*1000, pks, ...
            'VariableNames', {'Ch3_TapDelay_ms', 'Power_dB'}));
    elseif ch == 4
        err4 = reshape(rxb_ch ~= txbits, 2, N, []);
        ber_sc4 = squeeze(mean(mean(err4, 1), 3));
        figure('Name', 'Task 3: Ch 4 Per-Subcarrier BER');
        plot(f_axis, ber_sc4, 'LineWidth', 1.3); grid on;
        xlabel('Baseband Frequency (Hz)'); ylabel('BER');
        title('Channel 4: BER per Subcarrier (Notch Isolation)');
    elseif ch == 5
        ber_sym5 = mean(reshape(rxb_ch ~= txbits, bits_per_sym, []), 1);
        figure('Name', 'Task 3: Ch 5 Gain Bursts & Envelope');
        subplot(3, 1, 1);
        plot((0:length(rx_ch)-1)/conf.f_s, abs(rx_ch)); grid on;
        xlabel('Time (s)'); ylabel('|rxsignal|'); title('Ch 5: Passband Envelope');
        subplot(3, 1, 2);
        plot(1:50, 20*log10(mean(abs(H_tf), 1)), '-o', 'LineWidth', 1.3); grid on;
        xlabel('OFDM Symbol Index'); ylabel('Mean |H| (dB)'); title('Ch 5: Mean Gain per Symbol');
        subplot(3, 1, 3);
        plot(1:50, ber_sym5, '-r', 'LineWidth', 1.3); grid on;
        xlabel('OFDM Symbol Index'); ylabel('Symbol BER'); title('Ch 5: Symbol BER');
    end
end
conf.cp_margin = 4; % Restore default