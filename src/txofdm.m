function [txsignal, conf] = txofdm(txbits,conf)
% Digital Transmitter
%
%   [txsignal conf] = tx(txbits,conf) implements a complete transmitter
%   using a single carrier preamble followed by OFDM data in digital domain.
%
%   txbits  : Information bits
%   conf    : Universal configuration structure

    txsignal = zeros(10000,1);

    % generate preamble, map BPSK, upsample, apply RRC filter
    pre_bits = lfsr_framesync(conf.sc.nsyms);              % known pseudorandom sequence
    pre_syms = 1 - 2*pre_bits;                             % BPSK
    conf.sc.preamble = pre_syms;
    
    pre_up   = upsample(pre_syms, conf.sc.os_factor);      % zero-fill upsample
    preamble = conv(pre_up, conf.sc.txpulse, 'same');      % pulse shaping filter
    
    % OFDM: training + data symbols, IFFT + CP, resample to f_s
    train = training_symbols(conf);                        % N known BPSK values
    data  = qpsk_map(txbits);                              % 25600 QPSK symbols
    
    ofdm_bb = ofdm_mod([train; data], conf);               % at bandwidth rate (2 kHz)
    ofdm_os = ofdm_tx_resampling(ofdm_bb, conf);           % at f_s (48 kHz)
    ofdm_os = ofdm_os(:);                   
    
    conf.ofdm.nsyms   = length([train; data]) / conf.ofdm.ncarrier;  % 51 (1 training + 50 data)
    conf.ofdm.len_bb  = length(ofdm_bb);                   % samples at 2 kHz
    conf.ofdm.len_os  = length(ofdm_os);                   % samples at 48 kHz
    conf.sc.len_os    = length(preamble);                  % preamble samples at 48 kHz
    
    % normalize preamble and OFDM, concatenate
    preamble = preamble / sqrt(mean(abs(preamble).^2));
    ofdm_os  = ofdm_os  / sqrt(mean(abs(ofdm_os).^2));
    bb = [preamble; ofdm_os];                              % complex baseband at f_s
    
    % upconvert to carrier, take real
    n = (0:length(bb)-1).';
    txsignal = real(bb .* exp(1j*2*pi*conf.f_c/conf.f_s*n));
    
    % scale
    txsignal = txsignal / max(abs(txsignal));



end