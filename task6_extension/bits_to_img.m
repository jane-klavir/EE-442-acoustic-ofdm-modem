function [img, hdr_ok, r, c] = bits_to_img(bits, info)
% BITS_TO_IMG  Inverse of img_to_bits: majority vote on the header, de-interleave, rebuild.
%   hdr_ok = true if the voted header gives the size that was sent.
%   If the header is wrong the image is still rebuilt with the true size (info), so the
%   pixel errors can be shown; in a real system a wrong header would lose the image.
    bits = double(bits(:));
    h = reshape(bits(1 : info.n_hdr), 32, info.n_rep);
    h = sum(h, 2) > info.n_rep / 2;             % majority vote
    w = 2 .^ (15 : -1 : 0);
    r = w * h(1 : 16);  c = w * h(17 : 32);
    hdr_ok = (r == info.rows) && (c == info.cols);

    n_px = info.rows * info.cols;
    pb = bits(info.n_hdr + 1 : info.n_hdr + 8 * n_px);
    if info.interleave
        tmp = zeros(size(pb));  tmp(info.perm) = pb;  pb = tmp;
    end
    pb = reshape(pb, 8, n_px);
    px = (2 .^ (7 : -1 : 0)) * pb;
    img = uint8(reshape(px, info.rows, info.cols));
end
