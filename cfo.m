
clc;
clear;
close all;

% =====================================
% PARAMETERS
% =====================================

Fs = 1e6;
SNR = 30;
CFO_Hz = 500;

SPS = 8;

x = 0.5;
y = 0.5;

% Information bits
bits = [1 0 1 1 0 0 1 0 1 1];

% BPSK modulation
txSymbols = 2*bits - 1;

% Generate transmitted signal
txSignal = zeros(1,length(txSymbols)*SPS);

for i = 1:length(txSymbols)
    txSignal((i-1)*SPS+1:i*SPS) = txSymbols(i);
end

% =====================================
% PART 1: CHANNEL EFFECTS
% =====================================

% Random circular shift
frame_size = length(txSignal);

random_index = randi([1, frame_size]);

received_waveform = [txSignal(random_index:end) ...
                     txSignal(1:random_index-1)];

% Add AWGN
received_waveform = awgn(received_waveform, SNR, 'measured');

% Random channel gain (amplitude + phase)
amplitude = x + y*rand();

phase = 2*pi*rand();

h = amplitude * exp(1j*phase);

received_waveform = h * received_waveform;

% =====================================
% PART 2: APPLY ARTIFICIAL CFO
% =====================================

N = length(received_waveform);

t = (0:N-1)/Fs;

const_phase = rand();

received_waveform = received_waveform .* ...
    exp(1j*(2*pi*CFO_Hz*t + const_phase));

% =====================================
% PART 3: CFO ESTIMATION
% =====================================

% Square the received signal
squared_signal = received_waveform.^2;

% Extract and unwrap phase
received_phase = unwrap(angle(squared_signal));

% Estimate phase slope
p = polyfit(t, received_phase, 1);

% Calculate CFO
estimated_CFO = p(1)/(4*pi);

% Display results
disp('Actual CFO:');
disp(CFO_Hz);

disp('Estimated CFO:');
disp(estimated_CFO);

disp('CFO estimation error:');
disp(abs(CFO_Hz-estimated_CFO));

% =====================================
% PART 4: CFO COMPENSATION
% =====================================

corrected_signal = received_waveform .* ...
    exp(-1j*2*pi*estimated_CFO*t);
channel_corrected_signal = corrected_signal / h;

% =====================================
% PART 5: PLOT SIGNALS
% =====================================

figure;

subplot(3,1,1);
plot(txSignal, 'b');
title('Original Transmitted BPSK Signal');
xlabel('Samples');
ylabel('Amplitude');
grid on;

subplot(3,1,2);
plot(real(received_waveform), 'r');
title('Received Signal with Channel Effects, AWGN and CFO');
xlabel('Samples');
ylabel('Real Amplitude');
grid on;

subplot(3,1,3);
plot(real(channel_corrected_signal), 'g');
title('Received Signal After CFO Compensation');
xlabel('Samples');
ylabel('Real Amplitude');
grid on;

% =====================================
% PART 6: CFO PHASE ESTIMATION GRAPH
% =====================================

figure;

plot(t, received_phase, 'b.');
hold on;

plot(t, polyval(p,t), 'r', 'LineWidth', 1.5);

title('CFO Estimation Using Squared Signal');
xlabel('Time (seconds)');
ylabel('Unwrapped Phase (radians)');
legend('Measured Phase','Estimated Phase');
grid on;

% =====================================
% PART 7: CONSTELLATION DIAGRAMS
% =====================================

figure;

subplot(1,2,1);

scatter(real(received_waveform), ...
        imag(received_waveform), 50, 'r', 'filled');

title('Before CFO Compensation');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');
grid on;
axis square;

subplot(1,2,2);

scatter(real(channel_corrected_signal), ...
        imag(channel_corrected_signal), 50, 'b', 'filled');

title('After CFO Compensation');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');
grid on;
axis square;
