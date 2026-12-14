%% Extension 2 - Maximize throughput in the real acoustic channel
% Plays one frame per configuration on the LEFT speaker, records it with the 3.5 mm
% microphone, saves every recording and prints BER and net bit rate.
% Every frame: 20 data OFDM symbols, periodic training every K = 10 data symbols
% (amplitude + phase estimate, needed for 16/64-QAM).
% Keep the speaker volume and microphone exactly as in the channel-estimation runs.
clear; close all; clc;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fileparts(mfilename('fullpath')), fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

use_usb_speaker = true;
nd = 20;      % data OFDM symbols per frame
K  = 10;      % data symbols between training symbols

% {M (QAM order), B (Hz), N (subcarriers), CP (ms), receiver} - spacing B/N = 3.9 Hz in every case
% receiver: 0 = DEFAULT system (your txofdm.m / rxofdm.m: single training + phase tracking)
%           1 = periodic training every K data symbols (txofdm_tp.m / rxofdm_tp.m)
configs = [ 4   2000   512  128  0 ;   % 1  default system (baseline)
            4   2000   512  128  1 ;   % 2  QPSK, periodic training
            4   2000   512   64  1 ;   % 3  shorter CP (measured channel ~63-75 ms at -30 dB)
           16   2000   512  128  1 ;   % 4  16-QAM with the full CP (reference)
           16   2000   512   64  1 ;   % 5  16-QAM
           16   2000   512   32  1 ;   % 6  16-QAM, CP 32 ms (some ISI expected)
           64   2000   512   64  1 ;   % 7  64-QAM
           16   4000  1024   64  1 ;   % 8  4 kHz bandwidth (6-10 kHz)
           64   4000  1024   64  1 ;   % 9  4 kHz, 64-QAM
           16   6000  1536   64  1 ;   % 10 6 kHz bandwidth (5-11 kHz)
           64   6000  1536   64  1 ;   % 11 6 kHz, 64-QAM
           16   8000  2048   64  1 ];  % 12 8 kHz bandwidth (4-12 kHz)

% Which configurations to record: all of them (recommended, same conditions for all),
% or e.g. run_list = [1 11 12] to record only some of them.
run_list = 1 : size(configs, 1);

% ---------------- Devices (as in audiotrans_task5.m) ----------------
audiodevreset;
info = audiodevinfo;
outNames = {info.output.Name};  inNames = {info.input.Name};
if use_usb_speaker
    outIdx = find(contains(outNames, 'USB', 'IgnoreCase', true), 1);
else
    outIdx = find(contains(outNames, 'Realtek', 'IgnoreCase', true), 1);
end
inIdx = find(contains(inNames, 'Harici Mikrofon', 'IgnoreCase', true), 1);
if isempty(inIdx)
    inIdx = find(contains(inNames, 'Realtek', 'IgnoreCase', true) & ...
                 ~contains(inNames, 'Stereo', 'IgnoreCase', true), 1);
end
if isempty(outIdx), error('Speaker not found. Check the connection or use_usb_speaker.'); end
if isempty(inIdx),  disp(inNames.'); error('External 3.5 mm microphone not found.'); end
out_id = info.output(outIdx).ID;  in_id = info.input(inIdx).ID;
fprintf('Output: %s\nInput : %s\n', info.output(outIdx).Name, info.input(inIdx).Name);

% Warm-up: the first recording after audiodevreset starts with ~2 s of microphone
% start-up transient that saturates the input; record and discard 3 s first.
recobj = audiorecorder(48000, 16, 1, in_id);
recordblocking(recobj, 3);
clear recobj

stamp = datestr(now, 'yyyymmdd_HHMMSS');
for c = run_list
    M = configs(c, 1);  B = configs(c, 2);  N = configs(c, 3);  cp_ms = configs(c, 4);
    conf = tp_make_conf(M, B, N, cp_ms, nd, K);
    conf.tp.default = (configs(c, 5) == 0);
    if conf.tp.default
        conf.tp.n_sym = nd + 1;                     % 1 training + nd data symbols
        tag = 'default';
    else
        tag = sprintf('M%d_B%d_CP%d', M, B / 1000, cp_ms);
    end

    txbits = randi([0 1], conf.nbits, 1);
    if conf.tp.default
        [txsignal, conf] = txofdm(txbits, conf);
    else
        [txsignal, conf] = txofdm_tp(txbits, conf);
    end
    raw = [zeros(conf.f_s, 1); txsignal(:); zeros(conf.f_s, 1)];
    raw = 0.4 * raw / max(abs(raw));               % same level as the channel-estimation runs
    rawtx = [raw, zeros(size(raw))];               % left speaker only

    Tsym = (N + conf.ofdm.cplen) / B;
    rate = conf.nbits / (conf.sc.nsyms / conf.sc.f_sym + conf.tp.n_sym * Tsym);
    fprintf('\n[%d/%d] %s | N = %d | %d bits, %.0f bit/s | %.1f s\n', ...
        c, size(configs, 1), tp_label(conf), N, conf.nbits, rate, length(rawtx) / conf.f_s);

    playobj = audioplayer(rawtx, conf.f_s, conf.bitsps, out_id);
    recobj  = audiorecorder(conf.f_s, conf.bitsps, 1, in_id);
    record(recobj);
    pause(1.5);
    disp('Recording...');
    playblocking(playobj);
    pause(1.5);
    stop(recobj);
    rxsignal = double(getaudiodata(recobj, 'int16')) / double(intmax('int16'));

    fname = sprintf('tp_%s_%s.mat', tag, stamp);
    save(fname, 'rxsignal', 'txbits', 'conf');

    if conf.tp.default
        conf.enable_phase_tracking = true;
        rxbits = rxofdm(rxsignal, conf);
        fprintf('   max |rx| = %.3f | BER = %.5f | saved %s\n', max(abs(rxsignal)), mean(rxbits ~= txbits), fname);
    else
        [rxbits, cr] = rxofdm_tp(rxsignal, conf);
        fprintf('   max |rx| = %.3f | BER = %.5f | median SNR per subcarrier = %.1f dB | saved %s\n', ...
            max(abs(rxsignal)), mean(rxbits ~= txbits), median(cr.debug.snr_sc), fname);
    end
end
