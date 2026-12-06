function x = qpsk_map(b)

    c = [-1-1j, -1+1j, 1-1j, 1+1j] / sqrt(2);
    b = reshape(b, 2, []).';
    x = c(bi2de(b, 'left-msb') + 1).';

end