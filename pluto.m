
clc;
clear;
close all;

% 1. Define parameters
Fs = 5e6;          % Sampling frequency
Fc = 2.4e9;        % RF carrier frequency
N = 10000;         % Number of samples

f1 = 10e3;         % 10 kHz
f2 = 1e6;          % 1 MHz

% 2. Generate time vector
t = (0:N-1)/Fs;

% 3. Generate complex sinusoidal signals
x1 = exp(1j*2*pi*f1*t);
x2 = exp(1j*2*pi*f2*t);

% 4. Combine both signals
txSignal = 0.25*(x1+x2);

% 5. Plot transmitted signal
figure;
plot(t(1:500)*1e6,real(txSignal(1:500)));
xlabel('Time (microseconds)');
ylabel('Amplitude');
title('Transmitted Signal');
grid on;

% 6. Configure Pluto transmitter
tx = sdrtx('Pluto');
tx.CenterFrequency = Fc;
tx.BasebandSampleRate = Fs;
tx.Gain = -30;

% 7. Transmit signal
transmitRepeat(tx,txSignal.');

disp('Transmission started');

% 8. Configure Pluto receiver
rx = sdrrx('Pluto');
rx.CenterFrequency = Fc;
rx.BasebandSampleRate = Fs;
rx.SamplesPerFrame = N;
rx.OutputDataType = 'double';

% 9. Receive signal
pause(1);
rxSignal = rx();

disp('Reception completed');

% 10. Plot received signal
figure;
plot(real(rxSignal(1:500)));
xlabel('Sample Number');
ylabel('Amplitude');
title('Received Signal');
grid on;

% 11. Stop transmission and release hardware
release(tx);
release(rx);

disp('Project completed');
