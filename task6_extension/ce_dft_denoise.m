function Hd = ce_dft_denoise(H, n_keep, n_pre)
% CE_DFT_DENOISE  DFT-based channel estimate denoising (impulse-response truncation).
%   H      : N x M channel estimates in centered subcarrier order (-B/2 ... B/2)
%   n_keep : taps kept after the start of the window (main path + echoes)
%   n_pre  : taps kept at the end of the window (paths slightly before the sync point,
%            which wrap around to the end of the IFFT)
% The true impulse response is shorter than the CP, so every tap outside this window
% holds only noise. Zeroing them removes (1 - (n_keep+n_pre)/N) of the estimation noise.

    N = size(H, 1);
    h = ifft(ifftshift(H, 1), N, 1);
    w = false(N, 1);
    w(1 : min(n_keep, N)) = true;
    w(max(N - n_pre + 1, 1) : N) = true;
    h(~w, :) = 0;
    Hd = fftshift(fft(h, N, 1), 1);
end
