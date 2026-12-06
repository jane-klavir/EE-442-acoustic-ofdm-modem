function s = ofdm_mod(symbols, conf)
%QPSK symbols -> OFDM time signal (IFFT, cyclic prefix)

    ncarrier   = conf.ofdm.ncarrier;
    cplen = conf.ofdm.cplen;

    X = reshape(symbols, ncarrier, []);              % one OFDM symbol per column
    x = ifft(ifftshift(X, 1)) * sqrt(ncarrier);      % to time domain
    x = [x(end-cplen+1:end, :); x];                  % add cyclic prefix
    s = x(:);
    
end