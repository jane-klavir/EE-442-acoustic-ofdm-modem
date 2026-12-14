function conf = ce_make_conf(frame, nbits, K, P)
% CE_MAKE_CONF  Configuration for the channel-estimation extension.
%   frame : 'single'   one training symbol at the start              (methods: single, single_dft, dd)
%           'periodic' a training symbol every K data symbols         (method : periodic)
%           'comb'     pilots on every P-th subcarrier of every symbol (method : comb, P = 2 -> half)
%   nbits : number of data bits (the same for every frame type, so BERs are comparable)
%   K     : data symbols between two training symbols ('periodic')
%   P     : pilot spacing in subcarriers, the "comb parameter" ('comb'); P = 2 = half the subcarriers
% All other values are the default configuration of audiotrans.m.

    if nargin < 3 || isempty(K), K = 5; end
    if nargin < 4 || isempty(P), P = 2; end

    conf.audiosystem      = 'audio';
    conf.f_c              = 8000;
    conf.sc.f_sym         = 1000;
    conf.sc.nsyms         = 500;
    conf.ofdm.bandwidth   = 2000;
    conf.ofdm.ncarrier    = 512;
    conf.ofdm.cplen       = 256;
    conf.modulation_order = 2;
    conf.f_s              = 48000;
    conf.bitsps           = 16;
    conf.nbits            = nbits;
    conf.ofdm.spacing      = conf.ofdm.bandwidth / conf.ofdm.ncarrier;
    conf.sc.os_factor      = conf.f_s / conf.sc.f_sym;
    conf.ofdm.os_factor    = conf.f_s / conf.ofdm.bandwidth;
    conf.sc.txpulse_length = 20 * conf.sc.os_factor;
    conf.sc.txpulse        = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);

    conf.ce.frame = frame;
    conf.ce.K     = K;
    conf.ce.P     = P;
    conf.ce.fr    = ce_frame_layout(conf);
end
