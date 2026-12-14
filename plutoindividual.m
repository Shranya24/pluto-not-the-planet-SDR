
clc;
clear;
close all;

% 1. Define parameters
Fs = 5e6;
Fc = 2.4e9;
N = 10000;

t = (0:N-1)/Fs;

% 2. Configure Pluto transmitter
tx = sdrtx('Pluto');
tx.RadioID = 'usb:0';
tx.CenterFrequency = Fc;
tx.BasebandSampleRate = Fs;
tx.Gain = -30;

% 3. Configure Pluto receiver
rx = sdrrx('Pluto');
rx.RadioID = 'usb:0';
rx.CenterFrequency = Fc;
rx.BasebandSampleRate = Fs;
rx.SamplesPerFrame = N;
rx.OutputDataType = 'double';

%% FIRST TRANSMISSION: 10 kHz

x1 = 0.25*exp(1j*2*pi*10e3*t);

% Plot transmitted signal
figure;
plot(t(1:500)*1e6,real(x1(1:500)));
xlabel('Time (microseconds)');
ylabel('Amplitude');
title('Transmitted 10 kHz Signal');
grid on;

% Transmit
transmitRepeat(tx,x1.');

pause(1);

% Receive
rxSignal1 = rx();

% Plot received signal
figure;
plot(t(1:500)*1e6,real(rxSignal1(1:500)));
xlabel('Time (microseconds)');
ylabel('Amplitude');
title('Received 10 kHz Signal');
grid on;

%% SECOND TRANSMISSION: 1 MHz

x2 = 0.25*exp(1j*2*pi*1e6*t);

% Plot transmitted signal
figure;
plot(t(1:500)*1e6,real(x2(1:500)));
xlabel('Time (microseconds)');
ylabel('Amplitude');
title('Transmitted 1 MHz Signal');
grid on;

% Transmit
transmitRepeat(tx,x2.');

pause(1);

% Receive
rxSignal2 = rx();

% Plot received signal
figure;
plot(t(1:500)*1e6,real(rxSignal2(1:500)));
xlabel('Time (microseconds)');
ylabel('Amplitude');
title('Received 1 MHz Signal');
grid on;

% Stop transmission
release(tx);
release(rx);

disp('Both transmissions completed');
