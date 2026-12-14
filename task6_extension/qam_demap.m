function bits = qam_demap(s, M)
% QAM_DEMAP  Hard-decision demapper for qam_map.m (Gray-coded square M-QAM).
    k = log2(M) / 2;  L = sqrt(M);
    s = s(:) * sqrt(2 * (M - 1) / 3);
    bI = unpam(real(s), L, k);
    bQ = unpam(imag(s), L, k);
    bits = reshape([bI, bQ].', [], 1);
end

function g = unpam(x, L, k)
    idx = min(max(round((x + (L - 1)) / 2), 0), L - 1);
    bin = zeros(numel(x), k);
    for c = k : -1 : 1
        bin(:, c) = mod(idx, 2);
        idx = floor(idx / 2);
    end
    g = bin;                                   % binary -> Gray
    for c = 2 : k
        g(:, c) = xor(bin(:, c - 1), bin(:, c));
    end
end
