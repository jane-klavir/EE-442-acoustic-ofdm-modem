function conf = tp_make_conf(M, B, N, cp_ms, nd, K)
% TP_MAKE_CONF  Configuration for the throughput extension.
%   M     : QAM order (4 = QPSK, 16, 64)
%   B     : OFDM bandwidth in Hz (2000 = default; 48000/B must be an integer)
%   N     : number of subcarriers (spacing B/N; 512 at 2 kHz = 3.9 Hz)
%   cp_ms : cyclic prefix length in ms (default system: 128 ms)
%   nd    : number of data OFDM symbols
%   K     : data symbols between training symbols (periodic training)
% Preamble, carrier and sampling rate are those of audiotrans.m.

    conf.audiosystem      = 'audio';
    conf.f_c              = 8000;
    conf.sc.f_sym         = 1000;
    conf.sc.nsyms         = 500;
    conf.f_s              = 48000;
    conf.bitsps           = 16;
    conf.ofdm.bandwidth   = B;
    conf.ofdm.ncarrier    = N;
    conf.ofdm.cplen       = round(cp_ms / 1000 * B);
    conf.ofdm.spacing     = B / N;
    conf.ofdm.os_factor   = conf.f_s / B;
    conf.sc.os_factor      = conf.f_s / conf.sc.f_sym;
    conf.sc.txpulse_length = 20 * conf.sc.os_factor;
    conf.sc.txpulse        = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);

    conf.tp.M  = M;
    conf.tp.K  = K;
    conf.tp.nd = nd;
    conf.modulation_order = log2(M);
    conf.nbits = nd * N * log2(M);

    if mod(conf.ofdm.os_factor, 1) ~= 0
        error('48000 / B must be an integer');
    end
end
