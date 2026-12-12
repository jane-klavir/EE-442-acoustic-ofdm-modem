function [preamble_syms, train_syms] = get_known_sequences(conf)
% GET_KNOWN_SEQUENCES Deterministic BPSK preamble and QPSK OFDM training symbol.
% Uses isolated local RandStreams so global randi() (txbits) is never disturbed.

    % 1) Single-carrier BPSK preamble (+1 / -1)
    s_pre = RandStream('mt19937ar', 'Seed', 101);
    preamble_syms = 2 * randi(s_pre, [0 1], conf.sc.nsyms, 1) - 1;

    % 2) Known QPSK OFDM training symbol (1 symbol per subcarrier)
    s_trn = RandStream('mt19937ar', 'Seed', 202);
    train_bits = randi(s_trn, [0 1], conf.ofdm.ncarrier * 2, 1);
    train_syms = qpsk_map(train_bits);
end