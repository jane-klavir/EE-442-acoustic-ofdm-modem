function is_train = tp_layout(nd, K)
% TP_LAYOUT  true where a training OFDM symbol is sent: [T, K data, T, K data, ..., T]
    is_train = true;  left = nd;
    while left > 0
        nb = min(K, left);
        is_train = [is_train, false(1, nb), true]; %#ok<AGROW>
        left = left - nb;
    end
end
