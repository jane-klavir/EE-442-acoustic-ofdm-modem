function [rxbits, conf] = rxofdm(rxsignal, conf)
% RXOFDM Complete causal acoustic OFDM receiver with per-subcarrier phase tracking.
%
% Optional conf fields:
%   conf.enable_phase_tracking : true (default) or false (static equalization)
%   conf.cp_margin             : baseband samples to back off into the CP (default = 4)

    if ~isfield(conf, 'enable_phase_tracking')
        conf.enable_phase_tracking = false;
    end
    if ~isfield(conf, 'cp_margin')
        conf.cp_margin = 4;
    end

    rxsignal = rxsignal(:);
    [preamble_syms, train_syms] = get_known_sequences(conf);

    N   = conf.ofdm.ncarrier;
    Ncp = conf.ofdm.cplen;
    n_data_syms  = conf.nbits / (N * conf.modulation_order);
    n_total_ofdm = 1 + n_data_syms; % 1 training symbol + data symbols

    % --- 1. Digital Downconversion & Lowpass Filtering ---
    % Factor of 2 compensates for taking real() during upconversion
    t = (0 : length(rxsignal) - 1).' / conf.f_s;
    rx_bb_raw = 2 * rxsignal .* exp(-1j * 2 * pi * conf.f_c * t);
    rx_bb = ofdmlowpass(rx_bb_raw, conf, conf.ofdm.bandwidth);

    % --- 2. Preamble Matched Filtering & Fast Normalized Frame Sync ---
    % RRC matched filter ('same' keeps zero group delay for symmetric odd-length filter)
    rx_mf = conv(rx_bb, conf.sc.txpulse, 'same');

    % Upsampled BPSK preamble template ending on the last preamble symbol
    os = conf.sc.os_factor;
    p_up = upsample(preamble_syms, os);
    p_up = p_up(1 : (conf.sc.nsyms - 1) * os + 1);
    mask = double(p_up ~= 0);

    % FFT-based normalized cross-correlation (runs ~100x faster than a for-loop)
    L_rx  = length(rx_mf);
    L_p   = length(p_up);
    n_val = L_rx - L_p + 1;
    Nfft  = 2^nextpow2(L_rx + L_p - 1);

    corr_full   = ifft(fft(rx_mf, Nfft) .* conj(fft(p_up, Nfft)));
    energy_full = real(ifft(fft(abs(rx_mf).^2, Nfft) .* conj(fft(mask, Nfft))));

    corr_val   = corr_full(1 : n_val);
    energy_val = max(energy_full(1 : n_val), 0);

    % Small regularization prevents noise spikes inside the silent 1-second padding
    reg = 1e-3 * mean(energy_val);
    sync_metric = (abs(corr_val).^2) ./ (conf.sc.nsyms * (energy_val + reg));

    [~, i_peak] = max(sync_metric);

    % Exact start index of the OFDM payload right after the 'full'-convolved preamble:
    % preamble_bb has length nsyms*os + 2*M, and symbol 1 peaks at S + M,
    % so OFDM starts at S + nsyms*os + 2*M = i_peak + nsyms*os + M.
    ofdm_start_idx = i_peak + conf.sc.nsyms * os + conf.sc.txpulse_length;
    ofdm_start_idx = min(max(ofdm_start_idx, 1), length(rx_bb));

    % --- 3. Extract OFDM Segment & Resample Back to Baseband Rate (2 kHz) ---
    ofdm_bb_len_target = n_total_ofdm * (N + Ncp);
    ofdm_os_len_target = ofdm_bb_len_target * conf.ofdm.os_factor;

    ofdm_end_idx = ofdm_start_idx + ofdm_os_len_target - 1;
    if ofdm_end_idx > length(rx_bb)
        ofdm_os_rx = [rx_bb(ofdm_start_idx : end); zeros(ofdm_end_idx - length(rx_bb), 1)];
    else
        ofdm_os_rx = rx_bb(ofdm_start_idx : ofdm_end_idx);
    end

    ofdm_bb_rx = ofdm_rx_resampling(ofdm_os_rx, conf);
    ofdm_bb_rx = ofdm_bb_rx(:);

    if length(ofdm_bb_rx) < ofdm_bb_len_target
        ofdm_bb_rx = [ofdm_bb_rx; zeros(ofdm_bb_len_target - length(ofdm_bb_rx), 1)];
    else
        ofdm_bb_rx = ofdm_bb_rx(1 : ofdm_bb_len_target);
    end

    % --- 4. Serial-to-Parallel, CP Removal & FFT ---
    ofdm_mat = reshape(ofdm_bb_rx, N + Ncp, n_total_ofdm);

    % Back off into the end of the CP by cp_margin samples to guard against late-sync ISI
    m = conf.cp_margin;
    ofdm_nocp = ofdm_mat(Ncp - m + 1 : Ncp - m + N, :);

    % Frequency-domain conversion (exact inverse of sqrt(N)*ifft(ifftshift(.)))
    Z_all = fftshift(fft(ofdm_nocp, N, 1) / sqrt(N), 1);

    Z_train = Z_all(:, 1);
    Z_data  = Z_all(:, 2 : end);

    % --- 5. Initial Per-Subcarrier Channel Estimation ---
    H_est = Z_train ./ train_syms;
    H_mag = abs(H_est);
    theta = angle(H_est);

    % --- 6. Equalization & two-stage phase tracking (Task 2) ---
    Y_eq       = zeros(N, n_data_syms);
    Y_pre      = zeros(N, n_data_syms);  % before the per-subcarrier step is applied to its own symbol
    theta_hist = zeros(N, n_data_syms);
    w      = H_mag.^2;     % strong subcarriers count more
    phi_c  = 0;            % phase common to all subcarriers
    theta  = zeros(N, 1);  % remaining phase of each subcarrier
    alpha  = 0.25;         % per-subcarrier step size

    for n = 1 : n_data_syms
        if conf.enable_phase_tracking
            y = Z_data(:, n) ./ (H_est .* exp(1j * (phi_c + theta)));
            % Stage 1: common phase from all subcarriers (4th power removes the QPSK data)
            d_c   = 0.25 * angle(sum(w .* -(y.^4)));
            phi_c = phi_c + d_c;
            y     = y * exp(-1j * d_c);
            % Stage 2: small per-subcarrier correction of what is left
            d_sc  = alpha * 0.25 * angle(-(y.^4));
            theta = theta + d_sc;
            Y_pre(:, n) = y;
            Y_eq(:, n) = y .* exp(-1j * d_sc);
        else
            Y_eq(:, n) = Z_data(:, n) ./ H_est;
            Y_pre(:, n) = Y_eq(:, n);
        end
        theta_hist(:, n) = angle(H_est) + phi_c + theta;
    end

    % --- 7. Gray-Coded QPSK Demapping ---
    rxbits = qpsk_demap(Y_eq(:));

    % Store internal diagnostics for Task 1, 2, 3, and 5 analysis/plots
    conf.debug.i_peak      = i_peak;
    conf.debug.sync_metric = sync_metric;
    conf.debug.H_est       = H_est;
    conf.debug.Z_data      = Z_data;
    conf.debug.Y_eq        = Y_eq;
    conf.debug.Y_pre       = Y_pre;
    conf.debug.theta_hist  = theta_hist;
end
