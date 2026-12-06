function b = qpsk_demap(a)

    a = a(:);
    b = [real(a) imag(a)] > 0;
    b = b.';
    b = b(:);
    b = double(b);

end