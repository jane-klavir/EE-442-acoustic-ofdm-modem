function [txsignal, conf] = txofdm(txbits, conf)
% TXOFDM Acoustic OFDM transmitter with a single-carrier BPSK preamble.
%
%   txbits   : Column vector of information bits
%   conf     : System configuration structure
%   txsignal : Real passband audio signal normalized to [-1, 1]

    % --- 1. Load deterministic preamble and OFDM training symbol ---
    [preamble_syms, train_syms] = get_known_sequences(conf);

    % --- 2. Single-Carrier Preamble Branch (at f_s = 48 kHz) ---
    % Upsample BPSK symbols by os_factor (48) and apply RRC pulse shaping.
    % 'full' convolution keeps filter tails intact so preamble and OFDM do not overlap.
    preamble_up = upsample(preamble_syms, conf.sc.os_factor);
    preamble_bb = conv(preamble_up, conf.sc.txpulse, 'full');

    % --- 3. OFDM Data Branch (at native baseband rate B = 2 kHz) ---
    N   = conf.ofdm.ncarrier;
    Ncp = conf.ofdm.cplen;

    data_syms = qpsk_map(txbits);
    n_data_syms = length(data_syms) / N;
    if mod(n_data_syms, 1) ~= 0
        error('Number of QPSK symbols must be an integer multiple of conf.ofdm.ncarrier.');
    end

    % Serial-to-Parallel + prepend 1 known OFDM training symbol
    % Matrix size: N x (1 + n_data_syms)
    ofdm_freq_grid = [train_syms, reshape(data_syms, N, n_data_syms)];

    % IDFT (columns): ifftshift maps [-B/2 ... +B/2) to MATLAB's FFT bin order.
    % Multiplying by sqrt(N) preserves energy between frequency and time domains.
    ofdm_time = sqrt(N) * ifft(ifftshift(ofdm_freq_grid, 1), N, 1);

    % Prepend Cyclic Prefix (last Ncp samples copied to the front of every OFDM symbol)
    ofdm_cp = [ofdm_time(end - Ncp + 1 : end, :); ofdm_time];

    % Parallel-to-Serial conversion
    ofdm_bb_lowrate = ofdm_cp(:);

    % Resample OFDM baseband from B = 2 kHz to soundcard rate f_s = 48 kHz
    ofdm_bb_os = ofdm_tx_resampling(ofdm_bb_lowrate, conf);
    ofdm_bb_os = ofdm_bb_os(:);

    % --- 4. Power Equalization & Frame Assembly ---
    % Match average RMS power of preamble and OFDM payload
    preamble_bb = preamble_bb / sqrt(mean(abs(preamble_bb).^2));
    ofdm_bb_os  = ofdm_bb_os  / sqrt(mean(abs(ofdm_bb_os).^2));

    tx_bb = [preamble_bb; ofdm_bb_os];

    % --- 5. Digital Upconversion to Carrier Frequency f_c (8 kHz) ---
    t = (0 : length(tx_bb) - 1).' / conf.f_s;
    txsignal = real(tx_bb .* exp(1j * 2 * pi * conf.f_c * t));

    % --- 6. Peak Normalization to [-1, 1] (prevents DAC/speaker clipping) ---
    txsignal = txsignal / (max(abs(txsignal)) + eps);

    % Save metadata for diagnostics
    conf.ofdm.n_data_syms = n_data_syms;
end