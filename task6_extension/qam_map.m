function s = qam_map(bits, M)
% QAM_MAP  Gray-coded square M-QAM (M = 4, 16, 64) with unit average energy.
%   bits : column vector, length a multiple of log2(M)
%   Each axis carries log2(M)/2 Gray-coded bits (first half -> I, second half -> Q).

    k = log2(M) / 2;  L = sqrt(M);
    b = reshape(bits(:), 2 * k, []).';
    s = (pam(b(:, 1 : k), L) + 1j * pam(b(:, k + 1 : end), L)) / sqrt(2 * (M - 1) / 3);
end

function x = pam(g, L)
% Gray bits (rows, MSB first) -> PAM level in {-(L-1), ..., L-1}
    bin = g;                                   % Gray -> binary
    for c = 2 : size(g, 2)
        bin(:, c) = xor(bin(:, c - 1), g(:, c));
    end
    idx = bin * (2 .^ (size(g, 2) - 1 : -1 : 0)).';
    x = 2 * idx - (L - 1);
end
