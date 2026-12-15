clc;
clear;
close all;
%% STEP 1: Define parameters
N = 1000;           % Number of bits
M = 2;              % BPSK modulation order
fc = 2.4e9;         % Carrier frequency = 2.4 GHz
fs = 1e6;           % Sampling frequency = 1 MHz
sps = 8;            % Samples per symbol
SNR = 4;           % Signal-to-noise ratio in dB
%% STEP 2: Generate 1000 random bits
txBits = randi([0 1], N, 1);
%% STEP 3: BPSK modulation
txSymbols = pskmod(txBits, M, 0, 'bin');
%% STEP 4: Upsample the modulated signal
txSignal = repelem(txSymbols, sps);
%% STEP 5: Simulate AWGN channel
rxSignal = awgn(txSignal, SNR);
%% STEP 6: Downsample the received signal
rxDownsampled = downsample(rxSignal, sps);
%% STEP 7: BPSK demodulation
rxBits = pskdemod(rxDownsampled, M, 0, 'bin');
%% STEP 8: Calculate Bit Error Rate (BER)
[numberOfErrors, BER] = biterr(txBits, rxBits);
fprintf('Number of bit errors = %d\n', numberOfErrors);
fprintf('Bit Error Rate (BER) = %f\n', BER);
%% STEP 9: Time domain visualization
% Display first 10 bits (10 x 8 = 80 samples)
numSamples = 10 * sps;
txFirst10 = txSignal(1:numSamples);
rxFirst10 = rxSignal(1:numSamples);
% Time scope: Tx (top) and Rx (bottom) in ONE window
timeScope = timescope( ...
    'NumInputPorts', 2, ...
    'LayoutDimensions', [2 1], ...
    'SampleRate', fs, ...
    'TimeSpan', numSamples/fs, ...
    'ShowLegend', true, ...
    'ShowGrid', true, ...
    'ChannelNames', {'Tx','Rx'});
timeScope.ActiveDisplay = 1;
timeScope.Title = 'Transmitted BPSK Signal - First 10 Bits';
timeScope.YLimits = [-2 2];
timeScope.ActiveDisplay = 2;
timeScope.Title = 'Received BPSK Signal - First 10 Bits';
timeScope.YLimits = [-2 2];
timeScope(txFirst10, rxFirst10);
%% STEP 10: Scatterplot of downsampled received signal
scatterplot(rxDownsampled);
title('Scatterplot of Downsampled Received BPSK Signal');
grid on;
%% STEP 11: Frequency domain analysis
% Spectrum: Tx and Rx overlaid in ONE window
spectrum = spectrumAnalyzer( ...
    'NumInputPorts', 2, ...
    'SampleRate', fs, ...
    'Title', 'Transmitted vs Received BPSK Signal Spectrum', ...
    'ShowLegend', true, ...
    'ChannelNames', {'Transmitted','Received'}, ...
    'ShowGrid', true);
spectrum(txSignal, rxSignal);
%% STEP 12: Display final results
disp('BPSK AWGN Simulation Completed');
disp(['Total transmitted bits: ', num2str(N)]);
disp(['Total received bits: ', num2str(length(rxBits))]);
disp(['SNR: ', num2str(SNR), ' dB']);
disp(['BER: ', num2str(BER)]);