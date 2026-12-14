function [rxbits, conf] = rxofdm_tp(rxsignal, conf)
% RXOFDM_TP  Receiver for the throughput extension (M-QAM, periodic training).
% Front end identical to rxofdm.m. Channel estimation = periodic training of the
% channel-estimation extension: DFT-denoised LS at every training symbol, interpolated
% in time (magnitude and phase), plus a per-symbol common-phase correction.
% Unlike QPSK, QAM needs the AMPLITUDE right too, so every symbol is equalized with
% the interpolated channel (magnitude and phase), not only phase-tracked.
%
% Diagnostics in conf.debug: Y_eq (N x nd), H (N x nd), snr_sc (per-subcarrier SNR, dB)

    if ~isfield(conf, 'cp_margin'), conf.cp_margin = 4; end
    rxsignal = rxsignal(:);
    [preamble_syms, T] = get_known_sequences(conf);
    N   = conf.ofdm.ncarrier;
    Ncp = conf.ofdm.cplen;
    nd  = conf.tp.nd;
    M   = conf.tp.M;
    is_tr = tp_layout(nd, conf.tp.K);
    ns  = numel(is_tr);
    tp  = find(is_tr);  dp = find(~is_tr);

    % ---------------- Front end (same as rxofdm.m) ----------------
    t = (0 : length(rxsignal) - 1).' / conf.f_s;
    rx_bb = ofdmlowpass(2 * rxsignal .* exp(-1j * 2 * pi * conf.f_c * t), conf, conf.ofdm.bandwidth);
    rx_mf = conv(rx_bb, conf.sc.txpulse, 'same');
    os = conf.sc.os_factor;
    p_up = upsample(preamble_syms, os);
    p_up = p_up(1 : (conf.sc.nsyms - 1) * os + 1);
    mask = double(p_up ~= 0);
    L_rx = length(rx_mf);  L_p = length(p_up);  n_val = L_rx - L_p + 1;
    Nfft = 2^nextpow2(L_rx + L_p - 1);
    corr_full   = ifft(fft(rx_mf, Nfft) .* conj(fft(p_up, Nfft)));
    energy_full = real(ifft(fft(abs(rx_mf).^2, Nfft) .* conj(fft(mask, Nfft))));
    corr_val   = corr_full(1 : n_val);
    energy_val = max(energy_full(1 : n_val), 0);
    sync_metric = abs(corr_val).^2 ./ (conf.sc.nsyms * (energy_val + 1e-3 * mean(energy_val)));
    [~, i_peak] = max(sync_metric);

    start = min(max(i_peak + conf.sc.nsyms * os + conf.sc.txpulse_length, 1), length(rx_bb));
    L_bb = ns * (N + Ncp);
    L_os = L_bb * conf.ofdm.os_factor;
    seg  = rx_bb(start : min(start + L_os - 1, end));
    seg  = [seg; zeros(L_os - length(seg), 1)];
    bb   = ofdm_rx_resampling(seg, conf);
    bb   = bb(:);
    bb   = [bb; zeros(max(L_bb - length(bb), 0), 1)];
    bb   = bb(1 : L_bb);

    m   = min(conf.cp_margin, Ncp);
    mat = reshape(bb, N + Ncp, ns);
    Za  = fftshift(fft(mat(Ncp - m + 1 : Ncp - m + N, :), N, 1) / sqrt(N), 1);
    Z   = Za(:, dp);

    % ---------------- Periodic training estimate ----------------
    keep = min(round(0.1 * conf.ofdm.bandwidth), N - 8);     % ~100 ms of impulse response
    Ht = ce_dft_denoise(Za(:, tp) ./ T, keep, 8);
    w  = abs(Ht(:, 1)).^2;
    % common-phase trajectory through all symbols (removed before interpolating)
    phi = zeros(1, ns);  acc = 0;
    for p = 2 : ns
        y = Za(:, p) ./ (Ht(:, 1) * exp(1j * acc));
        if is_tr(p)
            ref = T;
        else
            ref = qam_slice(y, M);
        end
        acc = acc + angle(sum(w .* y .* conj(ref)));
        phi(p) = acc;
    end
    Hr  = Ht .* exp(-1j * phi(tp));
    mag = abs(Hr);  ph = unwrap(angle(Hr), [], 2);
    H   = zeros(N, nd);
    for k = 1 : N
        H(k, :) = interp1(tp, mag(k, :), dp, 'linear', 'extrap') .* ...
                  exp(1j * interp1(tp, ph(k, :), dp, 'linear', 'extrap'));
    end
    H = H .* exp(1j * phi(dp));

    Y = zeros(N, nd);
    for n = 1 : nd
        y = Z(:, n) ./ H(:, n);
        d = angle(sum(w .* y .* conj(qam_slice(y, M))));       % residual common phase
        Y(:, n) = y * exp(-1j * d);
        H(:, n) = H(:, n) * exp(1j * d);
    end

    rxbits = qam_demap(Y(:), M);

    % per-subcarrier SNR from the decision error (for bit-loading discussion)
    err = Y - qam_slice(Y, M);
    conf.debug.snr_sc = -10 * log10(mean(abs(err).^2, 2));
    conf.debug.Y_eq   = Y;
    conf.debug.H      = H;
    conf.debug.i_peak = i_peak;
end
