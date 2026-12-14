%% Extension 3 - Real data transmission: the cameraman image over the acoustic channel
% Sends the same image with several channel-estimation methods (Extension 1) and
% high-rate configurations (Extension 2), one recording each, on the LEFT speaker.
% Every recording is saved as img_<test>_<time>.mat; run_img_analysis.m shows the images.
clear; close all; clc;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fileparts(mfilename('fullpath')), fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

scenario   = 'static';      % 'static' or 'moving' (goes into the file name)
img_size   = 64;            % 64 x 64 pixels (32 768 bits); 128 makes every frame 4x longer
n_rep      = 5;             % header repetitions (majority vote)
use_usb_speaker = true;

% name, family, parameters, interleaving
%   family 'ce': QPSK, 2 kHz, CP 128 ms, channel estimation of Extension 1  {frame, K, P}
%   family 'tp': periodic training (K = 10), M-QAM of Extension 2         {M, B, N, CP ms}
tests = { 'single',        'ce', {'single',   [], []},      true;    % 1 single training (baseline)
          'periodicK5',    'ce', {'periodic',  5, []},      true;    % 2 periodic training
          'combP2',        'ce', {'comb',     [],  2},      true;    % 3+4 comb, linear and DFT
          '16QAM_6k',      'tp', {16, 6000, 1536, 64},      true;    % 5 fast
          '64QAM_6k',      'tp', {64, 6000, 1536, 64},      true;    % 6 fastest
          '64QAM_6k_noIL', 'tp', {64, 6000, 1536, 64},      false }; % 7 same, NO interleaving
run_list = 1 : size(tests, 1);

img = img_load(img_size);

% ---------------- Devices (as in audiotrans_task5.m) ----------------
audiodevreset;
info_dev = audiodevinfo;
outNames = {info_dev.output.Name};  inNames = {info_dev.input.Name};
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
if isempty(outIdx), error('Speaker not found.'); end
if isempty(inIdx),  disp(inNames.'); error('External 3.5 mm microphone not found.'); end
out_id = info_dev.output(outIdx).ID;  in_id = info_dev.input(inIdx).ID;

recobj = audiorecorder(48000, 16, 1, in_id);      % warm-up: skip the microphone start-up transient
recordblocking(recobj, 3);
clear recobj

stamp = datestr(now, 'yyyymmdd_HHMMSS');
for t = run_list
    name = tests{t, 1};  family = tests{t, 2};  p = tests{t, 3};  il = tests{t, 4};
    [bits, info] = img_to_bits(img, n_rep, il);
    nb = numel(bits);

    if strcmp(family, 'ce')
        conf = ce_make_conf(p{1}, nb, p{2}, p{3});
        txbits = bits;
        [txsignal, conf] = txofdm_ce(txbits, conf);
        n_sym = conf.ce.fr.n_sym;  B = conf.ofdm.bandwidth;
    else
        M = p{1};  B = p{2};  N = p{3};  cp_ms = p{4};
        nd = ceil(nb / (N * log2(M)));
        conf = tp_make_conf(M, B, N, cp_ms, nd, 10);
        txbits = [bits; randi([0 1], conf.nbits - nb, 1)];   % random filler, discarded at rx
        [txsignal, conf] = txofdm_tp(txbits, conf);
        n_sym = conf.tp.n_sym;
    end

    raw = [zeros(conf.f_s, 1); txsignal(:); zeros(conf.f_s, 1)];
    raw = 0.4 * raw / max(abs(raw));              % same level as Extensions 1 and 2
    rawtx = [raw, zeros(size(raw))];

    Tsym = (conf.ofdm.ncarrier + conf.ofdm.cplen) / B;
    fprintf('\n[%d/%d] %s | %d image bits, %d OFDM symbols | %.1f s of signal\n', t, size(tests, 1), ...
        name, nb, n_sym, conf.sc.nsyms / conf.sc.f_sym + n_sym * Tsym);

    playobj = audioplayer(rawtx, conf.f_s, conf.bitsps, out_id);
    recobj  = audiorecorder(conf.f_s, conf.bitsps, 1, in_id);
    record(recobj);
    pause(1.5);
    disp('Recording...');
    playblocking(playobj);
    pause(1.5);
    stop(recobj);
    rxsignal = double(getaudiodata(recobj, 'int16')) / double(intmax('int16'));

    fname = sprintf('img_%s_%s_%s.mat', scenario, name, stamp);
    save(fname, 'rxsignal', 'txbits', 'conf', 'info', 'img', 'name', 'family', 'scenario', 'nb');

    % quick result
    if strcmp(family, 'ce')
        res = rxofdm_ce(rxsignal, conf);  m = fieldnames(res);
        for i = 1 : numel(m)
            rb = res.(m{i}).rxbits;
            [~, ok] = bits_to_img(rb, info);
            fprintf('   %-9s image BER = %.5f | header %s\n', m{i}, mean(rb(1:nb) ~= bits), tern(ok));
        end
    else
        rb = rxofdm_tp(rxsignal, conf);
        [~, ok] = bits_to_img(rb, info);
        fprintf('   image BER = %.5f | header %s\n', mean(rb(1:nb) ~= bits), tern(ok));
    end
    fprintf('   saved %s (max |rx| = %.3f)\n', fname, max(abs(rxsignal)));
end

function s = tern(ok)
    if ok, s = 'OK'; else, s = 'WRONG'; end
end
