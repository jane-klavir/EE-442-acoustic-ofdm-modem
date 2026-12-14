function [txsignal, conf] = txofdm_ce(txbits, conf)
% TXOFDM_CE  OFDM transmitter for the channel-estimation extension.
% Same preamble, training symbol, resampling and upconversion as txofdm.m.
% The OFDM part follows conf.ce.frame (see ce_frame_layout.m):
%   'single'   [T D D D ... D]
%   'periodic' [T D..D T D..D T ... T]      (K data symbols between trainings)
%   'comb'     [D D D ... D]  where every P-th subcarrier of each symbol is a known pilot
% Training symbols and pilots use the known training sequence of get_known_sequences.m.

    fr = ce_frame_layout(conf);
    [preamble_syms, train_syms] = get_known_sequences(conf);
    N   = conf.ofdm.ncarrier;
    Ncp = conf.ofdm.cplen;

    % --- Single-carrier preamble (identical to txofdm.m) ---
    preamble_bb = conv(upsample(preamble_syms, conf.sc.os_factor), conf.sc.txpulse, 'full');

    % --- Fill the OFDM grid ---
    % Filler bits complete the last data symbol. They must be RANDOM: zeros would put the same
    % QPSK point on hundreds of subcarriers, creating one huge peak that the peak normalization
    % then uses to scale down the whole frame. The receiver discards them.
    bits = [txbits(:); randi([0 1], fr.n_pad, 1)];
    data = reshape(qpsk_map(bits), numel(fr.data_idx), fr.n_data_sym);
    grid = zeros(N, fr.n_sym);
    grid(:, fr.is_train) = repmat(train_syms, 1, sum(fr.is_train));
    D = zeros(N, fr.n_data_sym);
    D(fr.data_idx, :)  = data;
    D(fr.pilot_idx, :) = repmat(train_syms(fr.pilot_idx), 1, fr.n_data_sym);
    grid(:, ~fr.is_train) = D;

    % --- IFFT, CP, resampling (identical to txofdm.m) ---
    ofdm_time = sqrt(N) * ifft(ifftshift(grid, 1), N, 1);
    ofdm_cp   = [ofdm_time(end - Ncp + 1 : end, :); ofdm_time];
    ofdm_bb_os = ofdm_tx_resampling(ofdm_cp(:), conf);
    ofdm_bb_os = ofdm_bb_os(:);

    % --- Power equalization, frame, upconversion, peak normalization ---
    preamble_bb = preamble_bb / sqrt(mean(abs(preamble_bb).^2));
    ofdm_bb_os  = ofdm_bb_os  / sqrt(mean(abs(ofdm_bb_os).^2));
    tx_bb = [preamble_bb; ofdm_bb_os];
    t = (0 : length(tx_bb) - 1).' / conf.f_s;
    txsignal = real(tx_bb .* exp(1j * 2 * pi * conf.f_c * t));
    txsignal = txsignal / (max(abs(txsignal)) + eps);

    conf.ce.fr = fr;
end
