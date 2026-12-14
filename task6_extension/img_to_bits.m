function [bits, info] = img_to_bits(img, n_rep, interleave)
% IMG_TO_BITS  Image -> bit stream:  [ header (repeated) | pixel bits ]
%   header     : rows and columns as 16-bit numbers (32 bits), repeated n_rep times
%                (the receiver takes a majority vote, so one wrong copy does no harm)
%   pixel bits : every pixel as 8 bits, MSB first, pixels in column order
%   interleave : true -> the pixel bits are shuffled with a fixed pseudo-random
%                permutation, so a burst of errors becomes isolated dots in the image
    [r, c] = size(img);
    hdr = [bitget(uint16(r), 16:-1:1), bitget(uint16(c), 16:-1:1)].';
    hdr = repmat(double(hdr), n_rep, 1);

    px  = double(img(:));
    pb  = zeros(8, numel(px));
    for k = 1 : 8
        pb(k, :) = bitget(px, 9 - k);           % row 1 = MSB
    end
    pb = pb(:);
    info.perm = (1 : numel(pb)).';
    if interleave
        s = RandStream('mt19937ar', 'Seed', 777);
        info.perm = randperm(s, numel(pb)).';
        pb = pb(info.perm);
    end
    bits = [hdr; pb];
    info.n_hdr = numel(hdr);  info.n_rep = n_rep;  info.interleave = interleave;
    info.rows = r;  info.cols = c;
end
