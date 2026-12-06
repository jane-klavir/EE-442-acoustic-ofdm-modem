function symbols = ofdm_demod(s, conf)
% OFDM time signal -> symbols (remove CP + FFT)

    ncarrier = conf.ofdm.ncarrier;
    cplen = conf.ofdm.cplen;

    x = reshape(s, ncarrier + cplen, []);          
    x = x(cplen+1:end, :);                      % drop cyclic prefix    
    X = fftshift(fft(x), 1) / sqrt(ncarrier);   % freq domain      
    symbols = X(:);

end