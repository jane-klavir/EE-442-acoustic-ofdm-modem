function [res, conf] = rxofdm_ce(rxsignal, conf)
% RXOFDM_CE  Receiver for the channel-estimation extension.
% Front end (downconversion, lowpass, preamble sync, resampling, FFT) is identical to rxofdm.m.
% The estimators that are run depend on the transmitted frame (conf.ce.frame):
%
%   frame 'single'  ->  res.single     1) single training + phase tracking   (baseline = Task 5 receiver)
%   frame 'periodic'->  res.periodic   2) training every K symbols, channel interpolated in time
%   frame 'comb'    ->  res.comb       3) pilots on every P-th subcarrier (P = 2: half), linear interpolation
%                       res.comb_dft   7) same pilots, DFT (impulse-response) interpolation
%
% Each res.<method> holds: rxbits (padding removed), Y_eq (equalized data), H (channel used, N x n_data_sym)
% Options: conf.cp_margin (4), conf.pt_alpha (0.25), conf.ce.cir_keep (192 taps = 96 ms),
%          conf.ce.cir_pre (8 taps)

    if ~isfield(conf, 'cp_margin'), conf.cp_margin = 4; end
    if ~isfield(conf, 'pt_alpha'),  conf.pt_alpha  = 0.25; end
    ce = conf.ce;
    if ~isfield(ce, 'cir_keep'), ce.cir_keep = 192; end
    if ~isfield(ce, 'cir_pre'),  ce.cir_pre  = 8;   end

    fr = ce_frame_layout(conf);
    [preamble_syms, T] = get_known_sequences(conf);
    N   = conf.ofdm.ncarrier;
    Ncp = conf.ofdm.cplen;

    % ---------------- Front end (same as rxofdm.m) ----------------
    rxsignal = rxsignal(:);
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
    L_bb = fr.n_sym * (N + Ncp);
    L_os = L_bb * conf.ofdm.os_factor;
    seg  = rx_bb(start : min(start + L_os - 1, end));
    seg  = [seg; zeros(L_os - length(seg), 1)];
    bb   = ofdm_rx_resampling(seg, conf);
    bb   = bb(:);
    bb   = [bb; zeros(max(L_bb - length(bb), 0), 1)];
    bb   = bb(1 : L_bb);

    mat = reshape(bb, N + Ncp, fr.n_sym);
    m   = conf.cp_margin;
    Za  = fftshift(fft(mat(Ncp - m + 1 : Ncp - m + N, :), N, 1) / sqrt(N), 1);   % all OFDM symbols
    Z   = Za(:, fr.data_pos);                                                   % data OFDM symbols
    nd  = fr.n_data_sym;

    switch conf.ce.frame
        % ============================================================ single
        case 'single'
            H_ls = Za(:, 1) ./ T;

            % 1) Baseline: LS from the training symbol + two-stage phase tracking (rxofdm.m)
            [res.single.Y_eq, res.single.H] = phase_track(Z, H_ls, conf.pt_alpha);

        % ============================================================ periodic
        case 'periodic'
            tp = fr.train_pos;  dp = fr.data_pos;
            Ht = ce_dft_denoise(Za(:, tp) ./ T, ce.cir_keep, ce.cir_pre);   % estimate at each training
            % Common-phase trajectory through all symbols, removed before interpolating so that
            % fast common rotation (frequency offset, movement) does not alias between trainings
            w = abs(Ht(:, 1)).^2;  phi = zeros(1, fr.n_sym);  acc = 0;
            for p = 2 : fr.n_sym
                y = Za(:, p) ./ (Ht(:, 1) * exp(1j * acc));
                if fr.is_train(p), d = angle(sum(w .* y .* conj(T))); else, d = cpe(y, w); end
                acc = acc + d;  phi(p) = acc;
            end
            Hr  = Ht .* exp(-1j * phi(tp));
            mag = abs(Hr);  ph = unwrap(angle(Hr), [], 2);
            Hc  = zeros(N, nd);
            for k = 1 : N
                Hc(k, :) = interp1(tp, mag(k, :), dp, 'linear', 'extrap') .* ...
                           exp(1j * interp1(tp, ph(k, :), dp, 'linear', 'extrap'));
            end
            Hc = Hc .* exp(1j * phi(dp));
            Y = zeros(N, nd);
            for n = 1 : nd
                y = Z(:, n) ./ Hc(:, n);
                d = cpe(y, w);                      % small residual common phase
                Y(:, n) = y * exp(-1j * d);
                Hc(:, n) = Hc(:, n) * exp(1j * d);
            end
            res.periodic.Y_eq = Y;  res.periodic.H = Hc;

        % ============================================================ comb
        case 'comb'
            pi_ = fr.pilot_idx;
            Hp  = Z(pi_, :) ./ T(pi_);               % LS at the pilots of every symbol
            Hc  = zeros(N, nd);
            for n = 1 : nd                          % linear interpolation across frequency
                Hc(:, n) = interp1(pi_, Hp(:, n), (1 : N).', 'linear', 'extrap');
            end
            res.comb.Y_eq = Z ./ Hc;
            res.comb.H    = Hc;

            % 7) Comb + DFT interpolation: the pilots every P subcarriers give an N/P-tap impulse
            %    response (IFFT), which is zero-padded to N taps and transformed back (FFT).
            %    Exact as long as the channel is shorter than N/P samples (P = 2: 128 ms).
            P  = conf.ce.P;  M = N / P;
            pc = (1 : P : N).';                     % regular pilot grid (centered order)
            npre = min(ce.cir_pre, floor(M / 4));   % taps before the sync point (wrap-around)
            Hd = zeros(N, nd);
            for n = 1 : nd
                Hg = zeros(N, 1);
                Hg(pc) = Z(pc, n) ./ T(pc);
                Hp = ifftshift(Hg);                 % DC first; the pilots sit on 1:P:N here too
                hp = ifft(Hp(1 : P : N));           % M-tap (time-aliased) impulse response
                h  = zeros(N, 1);
                h(1 : M - npre)     = hp(1 : M - npre);
                h(N - npre + 1 : N) = hp(M - npre + 1 : M);
                Hd(:, n) = fftshift(fft(h));
            end
            res.comb_dft.Y_eq = Z ./ Hd;
            res.comb_dft.H    = Hd;
    end

    % ---------------- Demap data subcarriers, remove filler bits ----------------
    names = fieldnames(res);
    for i = 1 : numel(names)
        Yd = res.(names{i}).Y_eq(fr.data_idx, :);
        b  = qpsk_demap(Yd(:));
        res.(names{i}).rxbits = b(1 : conf.nbits);
        res.(names{i}).Y_data = Yd;
    end

    conf.ce = ce;
    conf.ce.fr = fr;
    conf.debug.i_peak = i_peak;
    conf.debug.Z_all  = Za;
end

% ======================================================================
function d = cpe(y, w)
% Common phase error of QPSK symbols (4th power, weighted), range +-45 deg.
    yu = y ./ (abs(y) + eps);
    d  = 0.25 * angle(sum(w .* (-(yu.^4))));
end

function [Y, Hh] = phase_track(Z, H0, alpha)
% Two-stage phase tracker of rxofdm.m (global CPE + per-subcarrier refinement).
    [N, nd] = size(Z);
    Hm = abs(H0);  theta = angle(H0);  w = Hm.^2;
    Y = zeros(N, nd);  Hh = zeros(N, nd);
    for n = 1 : nd
        y = Z(:, n) ./ (Hm .* exp(1j * theta));
        d = cpe(y, w);
        theta = theta + d;
        y = y * exp(-1j * d);
        Y(:, n) = y;  Hh(:, n) = Hm .* exp(1j * theta);
        yu = y ./ (abs(y) + eps);
        theta = theta + alpha * 0.25 * angle(-(yu.^4));
    end
end
