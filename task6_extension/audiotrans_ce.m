%% Extension 1 - Channel estimation in a real acoustic channel (static / moving microphone)
% Plays one frame per frame type on the LEFT speaker, records each with the 3.5 mm microphone,
% saves every recording, and prints the BER of each estimation method.
%
% Frame types and the methods decoded from them:
%   'single'          -> 1) single training (baseline)
%   'periodic' (K)    -> 2) periodic training every K data symbols
%   'comb'     (P=2)  -> 3) comb: half of the subcarriers are pilots, linear interpolation
%                        4) comb + DFT interpolation (same recording)
% All frames carry the same number of data bits, so the BERs are comparable.
%
% Run it twice: scenario = 'static' (microphone still), then scenario = 'moving'
% (move the microphone slowly and steadily from "Recording..." until "Recording ended").
clear; close all; clc;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fileparts(mfilename('fullpath')), fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

% ---------------- Settings ----------------
scenario   = 'moving';          % 'static' or 'moving' (goes into the file name)
speed_note = 2;           % free text, e.g. 'slow, about 5 cm/s, back and forth'
nbits      = 512 * 2 * 20;      % data bits per frame (20 symbols of the single-training frame)
use_usb_speaker = true;

% {frame, K, P}: one recording each, played one after another
configs = { 'single',   [], [];
            'periodic', 5,  [];
            'comb',     [], 2 };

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

stamp = datestr(now, 'yyyymmdd_HHMMSS');
for c = 1 : size(configs, 1)
    conf = ce_make_conf(configs{c, 1}, nbits, configs{c, 2}, configs{c, 3});
    tag  = ce_tag(conf);

    txbits = randi([0 1], conf.nbits, 1);
    [txsignal, conf] = txofdm_ce(txbits, conf);
    raw = [zeros(conf.f_s, 1); txsignal(:); zeros(conf.f_s, 1)];
    raw = 0.9 * raw / max(abs(raw));
    rawtx = [raw, zeros(size(raw))];               % left speaker only

    fprintf('\n[%d/%d] %s | %s | %d OFDM symbols, overhead %.0f %% | %.1f s\n', c, size(configs, 1), ...
        scenario, tag, conf.ce.fr.n_sym, 100 * conf.ce.fr.overhead, length(rawtx) / conf.f_s);

    playobj = audioplayer(rawtx, conf.f_s, conf.bitsps, out_id);
    recobj  = audiorecorder(conf.f_s, conf.bitsps, 1, in_id);
    record(recobj);
    pause(1.5);
    disp('Recording...');
    playblocking(playobj);
    pause(1.5);
    stop(recobj);
    disp('Recording ended');
    rxsignal = double(getaudiodata(recobj, 'int16')) / double(intmax('int16'));
    fprintf('Max recorded |rx| = %.3f\n', max(abs(rxsignal)));

    fname = sprintf('ce_%s_%s_%s.mat', scenario, tag, stamp);
    save(fname, 'rxsignal', 'txbits', 'conf', 'scenario', 'speed_note');

    res = rxofdm_ce(rxsignal, conf);
    m = fieldnames(res);
    for i = 1 : numel(m)
        fprintf('   %-11s BER = %.5f\n', m{i}, mean(res.(m{i}).rxbits ~= txbits));
    end
    fprintf('   saved %s\n', fname);
end
