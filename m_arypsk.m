
clc;
clear;
close all;

% 1. PARAMETERS

modType = 'QAM';       % 'PSK' or 'QAM'
M = 16;                % Modulation order

SPS = 8;
Fs = 1e6;
numSym = 500;

% 2. PILOT AND DATA

pilot = [1 1 1 1 1 -1 -1 1 1 -1 1 -1 1];
Lp = length(pilot);

dataSym = randi([0 M-1], 1, numSym);

% Modulation
if strcmp(modType, 'PSK')
    phi = (M == 4)*pi/4;
    data = pskmod(dataSym, M, phi, 'gray');
    ideal = pskmod(0:M-1, M, phi, 'gray');
else
    data = qammod(dataSym, M, 'UnitAveragePower', true);
    ideal = qammod(0:M-1, M, 'UnitAveragePower', true);
end

% Complete frame
frame = [pilot data];

% Upsampling
txSignal = repelem(frame, SPS);

% Normalize
txSignal = 0.8 * txSignal / max(abs(txSignal));

% Add guard zeros
x = complex([zeros(1,1000) txSignal zeros(1,1000)].');

% 3. PLUTO TRANSMITTER AND RECEIVER

tx = sdrtx('Pluto');
tx.RadioID = 'usb:0';
tx.CenterFrequency = 2.4e9;
tx.BasebandSampleRate = Fs;
tx.Gain = -10;

rx = sdrrx('Pluto');
rx.RadioID = 'usb:0';
rx.CenterFrequency = 2.4e9;
rx.BasebandSampleRate = Fs;
rx.SamplesPerFrame = 10000;
rx.GainSource = 'Manual';
rx.Gain = 30;
rx.OutputDataType = 'double';

% 4. TRANSMISSION AND RECEPTION

tx(complex(zeros(size(x))));

for k = 1:10
    rx();
end

% Transmit frame only once
tx(x);

% Capture received signal
received = [];

for k = 1:20
    received = [received; rx()];
end

release(tx);
release(rx);

received = received.' - mean(received);

% 5. FRAME SYNCHRONIZATION

% Matched filter
y = filter(ones(1,SPS)/SPS, 1, received);

% Correlate with known pilot
pilot_up = repelem(pilot, SPS);

correlation = abs(filter(fliplr(pilot_up), 1, received));

% Find pilot position
[~, endIndex] = max(correlation);

% Extract pilot and information symbols
idx = endIndex + SPS*(-(Lp-1):numSym);

if idx(1) < 1 || idx(end) > length(y)
    error('Frame not captured. Run again.');
end

s = y(idx);

% 6. CHANNEL ESTIMATION AND EQUALIZATION

% Estimate channel using pilot
h = sum(s(1:Lp).*pilot)/Lp;

% Correct received signal
eq = s/h;

% Three stages
beforeSync = y(SPS*(Lp+(1:numSym)));
afterSync = s(Lp+1:end);
equalized = eq(Lp+1:end);

% 7. DEMODULATION

if strcmp(modType, 'PSK')
    rxSym = pskdemod(equalized, M, phi, 'gray');
else
    rxSym = qamdemod(equalized, M, 'UnitAveragePower', true);
end

% Bit error rate
[~, BER] = biterr(dataSym, rxSym, log2(M));

fprintf('SER = %f\n', SER);
fprintf('BER = %f\n', BER);

% 8. CONSTELLATION DIAGRAMS

figure;

% Before synchronization
subplot(1,3,1);
plot(real(beforeSync), imag(beforeSync), 'bo');
grid on;
axis square;
xlabel('In-phase');
ylabel('Quadrature');
title('Before Frame Sync');

% After synchronization
subplot(1,3,2);
plot(real(afterSync), imag(afterSync), 'bo');
grid on;
axis square;
xlabel('In-phase');
ylabel('Quadrature');
title('After Frame Sync');

% After equalization
subplot(1,3,3);
plot(real(equalized), imag(equalized), 'bo');
hold on;

plot(real(ideal), imag(ideal), 'r+', ...
    'MarkerSize', 10, 'LineWidth', 1.5);

grid on;
axis square;
xlabel('In-phase');
ylabel('Quadrature');
title('After Equalization');

sgtitle(sprintf('%d-%s', M, modType));
