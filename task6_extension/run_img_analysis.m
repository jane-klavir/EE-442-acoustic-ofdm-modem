%% Extension 3 - Received images, BER and PSNR for one run of audiotrans_img.m
% Analyses the NEWEST run by default; set run_stamp to choose another one.
clear; close all; clc;
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fileparts(mfilename('fullpath')), fullfile(root, 'provided'), genpath(fullfile(root, 'src')));

run_stamp = '';                    % '' = newest run, e.g. '20261213_170000'

data_dir = fullfile(root, 'data', 'task6');   % recordings live in data/task6
d = dir(fullfile(data_dir, 'img_*.mat'));
if isempty(d), error('No img_*.mat recordings found. Run audiotrans_img.m first.'); end
stamps = cellfun(@(s) s(end - 18 : end - 4), {d.name}, 'UniformOutput', false);
if isempty(run_stamp), us = sort(stamps); run_stamp = us{end}; end
d = d(strcmp(stamps, run_stamp));

R = struct('label', {}, 'img', {}, 'ber', {}, 'psnr', {}, 'hdr', {}, 'rate', {}, 'scenario', {});
for f = 1 : numel(d)
    S = load(fullfile(data_dir, d(f).name));
    conf = S.conf;  bits = S.txbits(1 : S.nb);
    if strcmp(S.family, 'ce')
        res = rxofdm_ce(S.rxsignal, conf);
        m = fieldnames(res);
        rbs = cellfun(@(k) res.(k).rxbits, m, 'UniformOutput', false);
        labs = cellfun(@(k) ce_label(k), m, 'UniformOutput', false);
        n_sym = conf.ce.fr.n_sym;
    else
        rbs  = {rxofdm_tp(S.rxsignal, conf)};
        labs = {sprintf('%d-QAM, %g kHz', conf.tp.M, conf.ofdm.bandwidth / 1000)};
        n_sym = conf.tp.n_sym;
    end
    Tsym = (conf.ofdm.ncarrier + conf.ofdm.cplen) / conf.ofdm.bandwidth;
    rate = S.nb / (conf.sc.nsyms / conf.sc.f_sym + n_sym * Tsym);
    for i = 1 : numel(rbs)
        rb = rbs{i};
        [im, ok] = bits_to_img(rb, S.info);
        mse = mean((double(im(:)) - double(S.img(:))).^2);
        lab = labs{i};
        if ~S.info.interleave, lab = [lab ', no interleaving']; else, lab = [lab ', interleaved']; end
        R(end + 1) = struct('label', lab, 'img', im, 'ber', mean(rb(1 : S.nb) ~= bits), ...
            'psnr', 10 * log10(255^2 / max(mse, eps)), 'hdr', ok, 'rate', rate, 'scenario', S.scenario); %#ok<SAGROW>
    end
    orig = S.img;
end

[~, o] = sort([R.rate]);  R = R(o);
fprintf('Run %s (%s)\n\n%-44s %9s %9s %10s %8s\n', run_stamp, R(1).scenario, 'Test', 'BER', 'PSNR dB', 'Rate b/s', 'Header');
for i = 1 : numel(R)
    h = 'OK';  if ~R(i).hdr, h = 'WRONG'; end
    fprintf('%-44s %9.5f %9.1f %10.0f %8s\n', R(i).label, R(i).ber, R(i).psnr, R(i).rate, h);
end

% ---------------- Figure: original + every received image ----------------
n = numel(R) + 1;  nc = ceil(n / 2);
figure('Name', 'Ext 3 - Received images', 'Position', [40 40 300 * nc 640]);
subplot(2, nc, 1); imagesc(orig, [0 255]); colormap(gray); axis image off; title('Original');
for i = 1 : numel(R)
    subplot(2, nc, i + 1);
    imagesc(R(i).img, [0 255]); colormap(gray); axis image off;
    title(sprintf('%s\nBER %.4f | PSNR %.1f dB | %.1f kbit/s', R(i).label, R(i).ber, R(i).psnr, R(i).rate / 1000), ...
        'FontSize', 8);
end

function lab = ce_label(k)
    switch k
        case 'single',   lab = 'QPSK, single training';
        case 'periodic', lab = 'QPSK, periodic training';
        case 'comb',     lab = 'QPSK, comb linear';
        case 'comb_dft', lab = 'QPSK, comb + DFT';
        otherwise,       lab = k;
    end
end
