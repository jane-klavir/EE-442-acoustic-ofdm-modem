function bits = qpsk_demap(syms)
% QPSK_DEMAP Hard-decision Gray-coded QPSK demodulation.

    syms = syms(:);
    b1 = real(syms) < 0;     % Negative real part -> bit 1 = 1
    b2 = imag(syms) < 0;     % Negative imag part -> bit 2 = 1
    bits = double(reshape([b1.'; b2.'], [], 1));
end