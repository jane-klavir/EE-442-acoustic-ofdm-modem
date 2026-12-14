function fr = ce_frame_layout(conf)
% CE_FRAME_LAYOUT  Where training symbols, pilots and data go in the OFDM frame.
%   fr.is_train  : 1 x n_sym logical, true for a full training OFDM symbol
%   fr.pilot_idx : subcarriers carrying pilots in every data symbol (comb only)
%   fr.data_idx  : subcarriers carrying data in every data symbol
%   fr.n_data_sym: number of data OFDM symbols
%   fr.n_pad     : filler bits appended to fill the last data symbol (removed at the receiver)
%   fr.overhead  : fraction of all subcarrier slots used for training/pilots

    N = conf.ofdm.ncarrier;
    switch conf.ce.frame
        case {'single', 'periodic'}
            fr.pilot_idx = zeros(0, 1);
            fr.data_idx  = (1 : N).';
        case 'comb'
            P = conf.ce.P;
            fr.pilot_idx = unique([(1 : P : N).'; N]);   % last subcarrier too: no extrapolation at the edge
            fr.data_idx  = setdiff((1 : N).', fr.pilot_idx);
        otherwise
            error('Unknown frame type ''%s''', conf.ce.frame);
    end

    bits_per_sym  = 2 * numel(fr.data_idx);
    fr.n_data_sym = ceil(conf.nbits / bits_per_sym);
    fr.n_pad      = fr.n_data_sym * bits_per_sym - conf.nbits;

    nd = fr.n_data_sym;
    switch conf.ce.frame
        case 'single'
            is_train = [true, false(1, nd)];
        case 'periodic'
            K = conf.ce.K;  is_train = true;  left = nd;
            while left > 0
                nb = min(K, left);
                is_train = [is_train, false(1, nb), true]; %#ok<AGROW>
                left = left - nb;
            end
        case 'comb'
            is_train = false(1, nd);                      % pilots only, no training symbol
    end
    fr.is_train  = is_train;
    fr.n_sym     = numel(is_train);
    fr.train_pos = find(is_train);
    fr.data_pos  = find(~is_train);
    fr.overhead  = 1 - (nd * numel(fr.data_idx)) / (fr.n_sym * N);
end
