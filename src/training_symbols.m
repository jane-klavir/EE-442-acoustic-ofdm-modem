function t = training_symbols(conf)
% N known BPSK values for OFDM channel estimation.

    bits = lfsr_framesync(conf.sc.nsyms + conf.ofdm.ncarrier);
    bits = bits(conf.sc.nsyms+1 : end);     % skip preamble
    t = 1 - 2*bits;                         % BPSK mapping

end