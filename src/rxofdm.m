function [rxbits, conf] = rxofdm(rxsignal,conf)
% Digital Receiver
%
%   [txsignal conf] = tx(txbits,conf) implements a complete causal
%   receiver in digital domain.
%
%   rxsignal    : received signal
%   conf        : configuration structure
%
%   rxbits      : received bits
%

    rxbits = zeros(conf.nbits,1);

    % downconvert
    rxsignal = rxsignal(:);
    n  = (0:length(rxsignal)-1).';
    bb = rxsignal .* exp(-1j*2*pi*conf.f_c/conf.f_s*n);
    bb = ofdmlowpass(bb, conf, conf.ofdm.bandwidth);
    
    % frame synchronization (matched filter is same RRC pulse as tx),
    % then correlate w/ known preamble
    os  = conf.sc.os_factor;
    mf  = conv(bb, conf.sc.txpulse, 'same');
    tpl = upsample(conf.sc.preamble, os);                 % 500*48 = 24000 samples
    c   = filter(flipud(tpl), 1, mf);                     % slide correlation
    [~, peak] = max(abs(c));
    
    pre_start  = peak - length(tpl) + 1;                  % first preamble sample in bb
    ofdm_start = pre_start + conf.sc.len_os;              % first OFDM sample (i.e. first CP sample)
    conf.rx.corr = c;                               
    conf.rx.ofdm_start = ofdm_start;
    
    % cut OFDM part, resample to OFDM rate
    ofdm_end = ofdm_start + conf.ofdm.len_os - 1;
    if ofdm_end > length(bb)                              % pad if recording too short
        bb(end+1:ofdm_end) = 0;
    end
    ofdm_os = bb(ofdm_start:ofdm_end);
    ofdm_bb = ofdm_rx_resampling(ofdm_os, conf);          % 48 kHz -> 2 kHz
    ofdm_bb = ofdm_bb(1:conf.ofdm.len_bb);                % #symbols*(#carriers+lencp)
    
    % remove CP, FFT  ->  subcarrier values, N x nsyms
    Z = reshape(ofdm_demod(ofdm_bb, conf), conf.ofdm.ncarrier, []);
    
    % channel estimation from training symbol (i.e. 1st col)
    H = Z(:,1) ./ training_symbols(conf);                 % one complex gain per subcarrier
    conf.rx.H = H;
    
    % equalize data symbols, demap
    Zdata = Z(:,2:end) ./ H;                              % divide each column by H
    conf.rx.eq_symbols = Zdata(:);
    rxbits = qpsk_demap(Zdata(:));
    rxbits = rxbits(1:conf.nbits);

end
