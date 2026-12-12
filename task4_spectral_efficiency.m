%% Task 4: spectral efficiency of the default system
clear; close all; clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

% --- Default Configuration (matches audiotrans.m) ---
conf.audiosystem      = 'emulator';
conf.nbits            = 512 * 2 * 50;
conf.f_c              = 8000;
conf.sc.f_sym         = 1000;
conf.sc.nsyms         = 500;
conf.ofdm.bandwidth   = 2000;
conf.ofdm.ncarrier    = 512;
conf.ofdm.cplen       = 256;
conf.modulation_order = 2;
conf.f_s              = 48000;
conf.bitsps           = 16;

conf.ofdm.spacing      = conf.ofdm.bandwidth / conf.ofdm.ncarrier;
conf.sc.os_factor      = conf.f_s / conf.sc.f_sym;
conf.ofdm.os_factor    = conf.f_s / (conf.ofdm.ncarrier * conf.ofdm.spacing);
conf.sc.txpulse_length = 20 * conf.sc.os_factor;
conf.sc.txpulse        = rrc(conf.sc.os_factor, 0.22, conf.sc.txpulse_length);

N      = conf.ofdm.ncarrier;
Ncp    = conf.ofdm.cplen;
T_ofdm = (N + Ncp) / conf.ofdm.bandwidth; % 0.384 s

%% ================= TASK 4: Spectral Efficiency Calculations =================
n_data = 50; n_train = 1;
T_pre_nom  = conf.sc.nsyms / conf.sc.f_sym;                             % 0.500 s
T_pre_full = (conf.sc.nsyms * conf.sc.os_factor + 2 * conf.sc.txpulse_length) / conf.f_s; % 0.540 s
T_ofdm_tot = (n_train + n_data) * T_ofdm;                               % 19.584 s

Rb_full    = conf.nbits / (T_pre_nom + T_ofdm_tot);
eta_full   = Rb_full / conf.ofdm.bandwidth;
eta_tails  = (conf.nbits / (T_pre_full + T_ofdm_tot)) / conf.ofdm.bandwidth;
eta_ofdm   = conf.modulation_order * (N / (N + Ncp)) * (n_data / (n_data + n_train));

fprintf('\n=== TASK 4: Spectral Efficiency ===\n');
fprintf('Useful bits: %d | Active frame duration: %.3f s (%.3f s with RRC tails)\n', ...
    conf.nbits, T_pre_nom + T_ofdm_tot, T_pre_full + T_ofdm_tot);
fprintf('Effective bit rate: %.2f bit/s\n', Rb_full);
fprintf('Spectral efficiency (full frame, nominal preamble): %.4f bit/s/Hz\n', eta_full);
fprintf('Spectral efficiency (full frame, incl. RRC tails):  %.4f bit/s/Hz\n', eta_tails);
fprintf('Spectral efficiency (OFDM symbols only, no pre.):   %.4f bit/s/Hz\n', eta_ofdm);