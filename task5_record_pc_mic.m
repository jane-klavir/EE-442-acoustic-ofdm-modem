% % % % %
% Wireless Receivers: algorithms and architectures
% Audio Transmission Framework 

clear all;
close all;
clc;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'provided'), genpath(fullfile(root, 'src')));
if ~exist(fullfile(root, 'output'), 'dir'), mkdir(fullfile(root, 'output')); end % new recordings go here (ignored by git)

% Configuration Values

% Options for transmission are : 
% emulator: use a channel emulator with 5 different configurations.
% audio: use the loudspeaker and microphone for the data transmission
conf.audiosystem = 'audio'; 

% Speaker selection for audio mode
use_usb_speaker = true; % true = USB speaker, false = PC built-in Realtek speaker

% Emulator configuration
conf.emulator_idx = 1; % 1 to 5 yields different channels
conf.emulator_snr = 100;

% General parameters 
n_data_syms = 10;                             % number of OFDM data symbols (try 10 or 15)
conf.nbits  = 512 * 2 * n_data_syms;
conf.f_c     = 8000;

% Preamble
conf.sc.f_sym = 1000;  % symbol rate
conf.sc.nsyms = 500;   % number of preamble symbols

% OFDM
conf.ofdm.bandwidth   = 2000; % f_s/bw should be an integer for resampling
conf.ofdm.ncarrier    = 512;
conf.ofdm.cplen       = 256;
conf.modulation_order = 2;    % 2 for QPSK

% Fix audio settings 
conf.f_s    = 48000; % audio sampling rate, fixed by audiocard
conf.bitsps = 16;    % bits per audio sample

% all calculations that you only have to do once
conf.ofdm.spacing = conf.ofdm.bandwidth/conf.ofdm.ncarrier;
conf.sc.os_factor = conf.f_s/conf.sc.f_sym;

if mod(conf.sc.os_factor,1) ~= 0
   disp('WARNING: Sampling rate must be a multiple of the symbol rate for single carrier system'); 
end

conf.ofdm.os_factor = conf.f_s/(conf.ofdm.ncarrier*conf.ofdm.spacing);

% Pregenerate useful data
conf.sc.txpulse_length = 20*conf.sc.os_factor;
conf.sc.txpulse        = rrc(conf.sc.os_factor,0.22,conf.sc.txpulse_length);

disp('Start OFDM Transmission')

% Generate random data
txbits = randi([0 1],conf.nbits,1);

% Transmit Function
[txsignal, conf] = txofdm(txbits,conf);

rawtxsignal = [ zeros(conf.f_s,1) ; txsignal(:) ; zeros(conf.f_s,1) ];
rawtxsignal = [ rawtxsignal  zeros(size(rawtxsignal)) ]; % left speaker channel only

% MATLAB audio mode
switch(conf.audiosystem)
    case 'emulator'
        rxsignal = channel_emulator(rawtxsignal(:,1),conf);
    case 'audio'
        % % % % % % % % % % % % %
        % Begin
        % Audio Transmission    

        % Reset device list and auto-select speaker + PC built-in microphone
        audiodevreset;
        info     = audiodevinfo;
        outNames = {info.output.Name};
        inNames  = {info.input.Name};

        if use_usb_speaker
            outIdx = find(contains(outNames, 'USB', 'IgnoreCase', true), 1);
        else
            outIdx = find(contains(outNames, 'Realtek', 'IgnoreCase', true), 1);
        end

        inIdx = find(contains(inNames, 'Mikrofon Dizisi', 'IgnoreCase', true) | ...
                     contains(inNames, 'Intel', 'IgnoreCase', true), 1);

        if isempty(outIdx)
            error('Selected speaker not found. Check connection or toggle use_usb_speaker.');
        end
        if isempty(inIdx)
            error('PC built-in microphone (Mikrofon Dizisi / Intel) not found.');
        end

        out_id = info.output(outIdx).ID;
        in_id  = info.input(inIdx).ID;

        % Normalize to prevent WAV/DAC clipping
        peakval = max(abs(rawtxsignal(:,1)));
        if peakval > 0
            rawtxsignal(:,1) = 0.9 * rawtxsignal(:,1) / peakval;
        end

        txdur = length(rawtxsignal)/conf.f_s; % calculate length of transmitted signal
        audiowrite('out.wav',rawtxsignal,conf.f_s);
        fprintf('MATLAB generic (%.1f s)\n', txdur);
        fprintf('  Output (ID %d): %s\n', out_id, info.output(outIdx).Name);
        fprintf('  Input  (ID %d): %s\n', in_id,  info.input(inIdx).Name);

        playobj = audioplayer(rawtxsignal,conf.f_s,conf.bitsps,out_id);
        recobj  = audiorecorder(conf.f_s,conf.bitsps,1,in_id);
        record(recobj);
        pause(2);
        disp('Recording...');
        playblocking(playobj);
        pause(2);
        stop(recobj);
        disp('Recording ended');

        rawrxsignal = getaudiodata(recobj,'int16');
        rawrxsignal = double(rawrxsignal(1:end))/double(intmax('int16'));
        rxsignal    = rawrxsignal; 

        fprintf('Max recorded |rx| = %.3f (target 0.10 to 0.85)\n', max(abs(rxsignal)));
        save(fullfile(root, 'output', 'task5_pc_mic_capture.mat'), 'rxsignal', 'txbits', 'conf');

        %
        % End
        % Audio Transmission   
        % % % % % % % % % % % %
end
     
% Receive Function (evaluate without and with phase tracking on the same capture)
conf.enable_phase_tracking = false;
[rxbits_no_pt, ~] = rxofdm(rxsignal,conf);
ber_no_pt = sum(rxbits_no_pt ~= txbits)/length(rxbits_no_pt);

conf.enable_phase_tracking = true;
[rxbits, conf] = rxofdm(rxsignal,conf);

res.biterrors = sum(rxbits ~= txbits);
ber = res.biterrors/length(rxbits);

fprintf('BER (no PT): %.10f | BER (with PT): %.10f\n', ber_no_pt, ber);