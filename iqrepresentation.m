
clc;
clear;
close all;

% 1. Configure Pluto receiver
rx = sdrrx('Pluto');
rx.RadioID = 'usb:0';
rx.CenterFrequency = 2.4e9;
rx.BasebandSampleRate = 5e6;
rx.SamplesPerFrame = 10000;
rx.OutputDataType = 'double';

% 2. Receive signal
rxSignal = rx();

% 3. Separate I and Q components
I = real(rxSignal);
Q = imag(rxSignal);

% 4. Check whether signal is real or complex
if max(abs(Q)) > 0
    disp('Complex-valued I/Q signal processing');
else
    disp('Real-valued signal processing');
end

% 5. Plot I component
figure;
plot(I(1:500));
xlabel('Sample Number');
ylabel('Amplitude');
title('In-phase (I) Component');
grid on;

% 6. Plot Q component
figure;
plot(Q(1:500));
xlabel('Sample Number');
ylabel('Amplitude');
title('Quadrature (Q) Component');
grid on;

% 7. Display I and Q together
figure;
plot(I(1:500));
hold on;
plot(Q(1:500));
xlabel('Sample Number');
ylabel('Amplitude');
title('I/Q Components');
legend('I Component','Q Component');
grid on;

% 8. Release receiver
release(rx);
