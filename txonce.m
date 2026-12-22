clc;
clear;
close all;

% 1. PARAMETERS
SPS = 8;
Fs = 1e6;
numBits = 100;

% 2. PILOT AND INFORMATION
pilot = [1 1 1 1 1 -1 -1 1 1 -1 1 -1 1];
bits = randi([0 1], 1, numBits);
data = 2*bits - 1;                          % BPSK modulation
frame = [pilot data];                       % pilot followed by information

txSignal = repelem(frame, SPS);             % upsampling
txSignal = 0.8 * txSignal / max(abs(txSignal));
x = [zeros(1,1000) txSignal zeros(1,1000)]; % guard zeros
x = complex(x.');

% 3. PLUTO TRANSMITTER
tx = sdrtx('Pluto');
tx.RadioID = 'usb:0';
tx.CenterFrequency = 2.4e9;
tx.BasebandSampleRate = Fs;
tx.Gain = -20;

% 4. PLUTO RECEIVER
rx = sdrrx('Pluto');
rx.RadioID = 'usb:0';
rx.CenterFrequency = 2.4e9;
rx.BasebandSampleRate = Fs;
rx.SamplesPerFrame = 10000;
rx.GainSource = 'Manual';
rx.Gain = 30;
rx.OutputDataType = 'double';

% 5. TRANSMIT ONCE AND CAPTURE
tx(complex(zeros(size(x))));                % warm up TX (zeros only)
for k = 1:10, rx(); end                     % start RX, flush old data

tx(x);                                      % frame is sent only once

received = [];
for k = 1:20
    received = [received; rx()];
end

release(tx);
release(rx);

received = received.' - mean(received);     % row vector, DC removed

% 6. MATCHED FILTER AND FRAME SYNCHRONIZATION
y = filter(ones(1,SPS)/SPS, 1, received);

pilot_up = repelem(pilot, SPS);
correlation = abs(filter(fliplr(pilot_up), 1, received));
[~, endIndex] = max(correlation);           % last sample of pilot

Lp = length(pilot);
idx = endIndex + SPS*(-(Lp-1):numBits);     % pilot + data instants
if idx(1) < 1 || idx(end) > length(y)
    error('Frame not captured. Run again.');
end
s = y(idx);

% 7. PHASE CORRECTION
s = s * exp(-1j*angle(sum(s(1:Lp).*pilot)));

receivedSymbols = s(Lp+1:end);
BER = mean((real(receivedSymbols) > 0) ~= bits);

% 8. CONSTELLATION BEFORE SYNCHRONIZATION
beforeSync = y(SPS*(Lp + (1:numBits)));     % assumes frame starts at sample 1

figure;
subplot(1,2,1);
plot(real(beforeSync), imag(beforeSync), 'bo');
grid on; axis equal;
xlabel('In-phase'); ylabel('Quadrature');
title('Before Frame Synchronization');

% 9. CONSTELLATION AFTER SYNCHRONIZATION
normSymbols = receivedSymbols / mean(abs(receivedSymbols));   % scale to unit amplitude

subplot(1,2,2);
plot(real(normSymbols), imag(normSymbols), 'ro');
grid on; axis square;
xlim([-1.5 1.5]); ylim([-1.5 1.5]);
xlabel('In-phase'); ylabel('Quadrature');
title('After Frame Synchronization');