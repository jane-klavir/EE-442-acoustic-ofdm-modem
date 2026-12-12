function syms = qpsk_map(bits)
% QPSK_MAP Gray-coded QPSK modulation with unit average energy.
% Mapping: 00 -> (+1+1j)/sqrt(2), 01 -> (+1-1j)/sqrt(2),
%          10 -> (-1+1j)/sqrt(2), 11 -> (-1-1j)/sqrt(2)

    bits = bits(:);
    if mod(length(bits), 2) ~= 0
        error('Input bit vector length must be even for QPSK.');
    end

    b = reshape(bits, 2, []);
    I = 1 - 2 * b(1, :).';   % 0 -> +1, 1 -> -1
    Q = 1 - 2 * b(2, :).';   % 0 -> +1, 1 -> -1
    syms = (I + 1j * Q) / sqrt(2);
end