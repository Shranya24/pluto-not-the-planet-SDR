clc;
clear;
close all;
% Define parameters
N = 1000;           % Number of bits
M = 2;              % BPSK modulation order
fc = 2.4e9;         % Carrier frequency = 2.4 GHz
fs = 1e6;           % Sampling frequency = 1 MHz
sps = 8;            % Samples per symbol
% Generate 1000 random bits
txBits = randi([0 1], N, 1);
% BPSK modulation
txSymbols = pskmod(txBits, M, 0, 'bin');
% Upsample the modulated signal
txSignal = repelem(txSymbols, sps);
% Configure ADALM-PLUTO transmitter
tx = sdrtx('Pluto', ...
    'CenterFrequency', fc, ...
    'BasebandSampleRate', fs, ...
    'Gain', -40);
% Configure ADALM-PLUTO receiver
rx = sdrrx('Pluto', ...
    'CenterFrequency', fc, ...
    'BasebandSampleRate', fs, ...
    'SamplesPerFrame', length(txSignal), ...
    'OutputDataType', 'double');
% Continuously transmit the generated waveform
transmitRepeat(tx, txSignal);
pause(0.1);
% Receive the transmitted signal
rxSignal = rx();
% Stop transmission and release hardware
release(tx);
release(rx);
%Visualize first 10 bits in time domain
numSamples = 10 * sps;
txFirst10 = txSignal(1:numSamples);
rxFirst10 = rxSignal(1:numSamples);
% Time axis
t = (0:numSamples-1)/fs;

% ---------- Time scope: Tx (top) and Rx (bottom) in ONE window ----------
timeScope = timescope( ...
    'NumInputPorts', 2, ...
    'LayoutDimensions', [2 1], ...
    'SampleRate', fs, ...
    'TimeSpan', numSamples/fs, ...
    'ShowLegend', true, ...
    'ShowGrid', true, ...
    'ChannelNames', {'Tx Real','Tx Imaginary','Rx Real','Rx Imaginary'});
timeScope.ActiveDisplay = 1;
timeScope.Title = 'Transmitted BPSK Signal - First 10 Bits';
timeScope.YLimits = [-1.5 1.5];
timeScope.ActiveDisplay = 2;
timeScope.Title = 'Received BPSK Signal - First 10 Bits';
timeScope.YLimits = [-1.5 1.5];
timeScope(txFirst10, rxFirst10);

% ---------- Spectrum: Tx and Rx overlaid in ONE window ----------
spectrum = spectrumAnalyzer( ...
    'NumInputPorts', 2, ...
    'SampleRate', fs, ...
    'Title', 'Transmitted vs Received BPSK Signal Spectrum', ...
    'ShowLegend', true, ...
    'ChannelNames', {'Transmitted','Received'}, ...
    'ShowGrid', true);
spectrum(txSignal, rxSignal);

% Display results
disp('BPSK modulation and transmission completed.');
disp('Number of transmitted bits:');
disp(N);
disp('Number of received samples:');
disp(length(rxSignal));