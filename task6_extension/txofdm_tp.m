function [txsignal, conf] = txofdm_tp(txbits, conf)
% TXOFDM_TP  OFDM transmitter for the throughput extension.
% Same preamble, resampling, upconversion and normalization as txofdm.m, but with
% M-QAM data (conf.tp.M), any bandwidth / N / CP, and a training symbol every
% conf.tp.K data symbols (periodic training, as in the channel-estimation extension):
%   [T  D..D  T  D..D  T ... T]

    [preamble_syms, train_syms] = get_known_sequences(conf);
    N   = conf.ofdm.ncarrier;
    Ncp = conf.ofdm.cplen;
    nd  = conf.tp.nd;
    is_train = tp_layout(nd, conf.tp.K);

    preamble_bb = conv(upsample(preamble_syms, conf.sc.os_factor), conf.sc.txpulse, 'full');

    grid = zeros(N, numel(is_train));
    grid(:, is_train)  = repmat(train_syms, 1, sum(is_train));
    grid(:, ~is_train) = reshape(qam_map(txbits, conf.tp.M), N, nd);

    ofdm_time = sqrt(N) * ifft(ifftshift(grid, 1), N, 1);
    ofdm_cp   = [ofdm_time(end - Ncp + 1 : end, :); ofdm_time];
    ofdm_bb_os = ofdm_tx_resampling(ofdm_cp(:), conf);
    ofdm_bb_os = ofdm_bb_os(:);

    preamble_bb = preamble_bb / sqrt(mean(abs(preamble_bb).^2));
    ofdm_bb_os  = ofdm_bb_os  / sqrt(mean(abs(ofdm_bb_os).^2));
    tx_bb = [preamble_bb; ofdm_bb_os];
    t = (0 : length(tx_bb) - 1).' / conf.f_s;
    txsignal = real(tx_bb .* exp(1j * 2 * pi * conf.f_c * t));
    txsignal = txsignal / (max(abs(txsignal)) + eps);

    conf.tp.is_train = is_train;
    conf.tp.n_sym    = numel(is_train);
end
