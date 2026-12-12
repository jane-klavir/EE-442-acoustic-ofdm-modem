% Task 2: phase tracking on emulated channel 2
clear; close all; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

% Default configuration (same as audiotrans.m)
conf.audiosystem  = 'emulator';
conf.emulator_idx = 2;
conf.emulator_snr = 100;
conf.nbits = 512*2*50;
conf.f_c   = 8000;
conf.sc.f_sym = 1000;
conf.sc.nsyms = 500;
conf.ofdm.bandwidth   = 2000;
conf.ofdm.ncarrier    = 512;
conf.ofdm.cplen       = 256;
conf.modulation_order = 2;
conf.f_s    = 48000;
conf.bitsps = 16;
conf.ofdm.spacing   = conf.ofdm.bandwidth/conf.ofdm.ncarrier;
conf.sc.os_factor   = conf.f_s/conf.sc.f_sym;
conf.ofdm.os_factor = conf.f_s/(conf.ofdm.ncarrier*conf.ofdm.spacing);
conf.sc.txpulse_length = 20*conf.sc.os_factor;
conf.sc.txpulse        = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);

% One frame through channel 2, decoded without and with tracking
rng(1);
txbits = randi([0 1], conf.nbits, 1);
[txsignal, conf] = txofdm(txbits, conf);
rxsignal = channel_emulator([zeros(conf.f_s,1); txsignal; zeros(conf.f_s,1)], conf);

conf.enable_phase_tracking = false;  rx0 = rxofdm(rxsignal, conf);
conf.enable_phase_tracking = true;   [rx1, confrx] = rxofdm(rxsignal, conf);

N   = conf.ofdm.ncarrier;
bps = N * conf.modulation_order;
ber0 = mean(reshape(rx0 ~= txbits, bps, []), 1);
ber1 = mean(reshape(rx1 ~= txbits, bps, []), 1);
first_err = @(b) find([b > 0, true], 1) - 1;
fprintf('No tracking:   %d error-free symbols, BER %.4f\n', first_err(ber0), mean(ber0));
fprintf('With tracking: %d error-free symbols, BER %.4f\n', first_err(ber1), mean(ber1));

% True phase step between symbols, from the known transmitted symbols
A    = reshape(qpsk_map(txbits), N, []);
ph   = unwrap(angle(sum((confrx.debug.Z_data ./ A) .* conj(confrx.debug.H_est), 1))) * 180/pi;
step = diff([0 ph]);
fprintf('Total phase rotation over the frame: %.0f deg\n', ph(end));
fprintf('First phase step above 45 deg: symbol %d\n', find(step > 45, 1));

figure;
subplot(1,2,1); plot(ber0, '-o'); hold on; plot(ber1, '-s'); grid on;
xlabel('OFDM symbol'); ylabel('BER per symbol'); legend('no tracking', 'tracking');
subplot(1,2,2); stem(step); yline(45, '--'); grid on;
xlabel('OFDM symbol'); ylabel('phase step [deg]');