function lab = tp_label(conf, short)
% TP_LABEL  Readable name of a throughput configuration, e.g.
%   'QPSK, 2 kHz, CP 128 ms, single training (default)'
%   '16-QAM, 4 kHz, CP 64 ms, periodic training (K = 10)'
    if conf.tp.M == 4
        mod_name = 'QPSK';
    else
        mod_name = sprintf('%d-QAM', conf.tp.M);
    end
    B = conf.ofdm.bandwidth;
    cp_ms = round(conf.ofdm.cplen / B * 1000);
    if isfield(conf.tp, 'default') && conf.tp.default
        est = 'single training (default)';
    else
        est = sprintf('periodic training (K = %d)', conf.tp.K);
    end
    if nargin > 1 && short                      % compact form for figures
        if isfield(conf.tp, 'default') && conf.tp.default, est = 'single'; else, est = 'periodic'; end
        lab = sprintf('%s %g kHz CP%d %s', mod_name, B / 1000, cp_ms, est);
    else
        lab = sprintf('%s, %g kHz, CP %d ms, %s', mod_name, B / 1000, cp_ms, est);
    end
end
