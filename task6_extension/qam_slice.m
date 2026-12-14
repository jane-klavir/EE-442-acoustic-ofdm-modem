function d = qam_slice(y, M)
% QAM_SLICE  Nearest M-QAM point (unit energy) for each received value.
    L = sqrt(M);  a = sqrt(2 * (M - 1) / 3);
    q = @(x) min(max(2 * round((x * a + (L - 1)) / 2) - (L - 1), -(L - 1)), L - 1);
    d = (q(real(y)) + 1j * q(imag(y))) / a;
end
