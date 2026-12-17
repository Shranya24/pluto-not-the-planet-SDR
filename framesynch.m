clc;
clear;
close all;

% Parameters
SPS = 8;
Fs = 1e6;

% Barker sequence
pilot = [1 1 1 1 1 -1 -1 1 1 -1 1 -1 1];

% Information bits
bits = [1 0 1 1 0 0 1 0 1 1];

% BPSK modulation
data = 2*bits - 1;

% Combine pilot and information
frame = [pilot data];

% Generate transmitted signal
txSignal = zeros(1,length(frame)*SPS);

for i = 1:length(frame)
    txSignal((i-1)*SPS+1:i*SPS) = frame(i);
end

% Introduce unknown shift (as given in question)
frame_size = length(txSignal);

random_index = randi([1, frame_size]);

received_data = [];

received_data = [received_data txSignal(random_index:frame_size) ...
                 txSignal(1:random_index-1)];


% Call synchronization function
[synced_frame, start_index] = FS_BPSK(received_data, SPS, Fs, pilot);

% Extract information symbols only (remove Barker pilot)

pilot_length = length(pilot)*SPS;

info_indices = pilot_length + SPS/2 : SPS : ...
    pilot_length + (length(bits)-1)*SPS + SPS/2;

symbols_no_noise = synced_frame(info_indices);

% Constellation Diagram Without AWGN

figure;

scatter(real(symbols_no_noise), imag(symbols_no_noise), ...
    80, 'b', 'filled');

title('BPSK Constellation Without AWGN');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');

axis([-2 2 -2 2]);
axis square;
grid on;


% Display all three signals in one figure

figure;

% 1. Transmitted Signal
subplot(3,1,1);
plot(txSignal, 'b');
title('Original Transmitted BPSK Signal');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

% 2. Received Signal
subplot(3,1,2);
plot(received_data, 'r');
title('Received BPSK Signal with AWGN');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

% 3. Synchronized Received Signal
subplot(3,1,3);
plot(synced_frame, 'g');
title('Synchronized Received BPSK Signal');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

% =====================================
% LOCAL FUNCTION
% =====================================

function [synced_frame, start_index] = FS_BPSK(rx, SPS, Fs, pilot)

    rx = rx(:).';
    pilot = pilot(:).';

    N = length(rx);
    pilot_length = length(pilot);

    % Generate pilot waveform
    pilot_samples = zeros(1,pilot_length*SPS);

    for i = 1:pilot_length
        pilot_samples((i-1)*SPS+1:i*SPS) = pilot(i);
    end

    L = length(pilot_samples);

    % Extend received signal
    rx_extended = [rx rx(1:L-1)];

    % Calculate correlation
    correlation = zeros(1,N);

    for i = 1:N
        received_part = rx_extended(i:i+L-1);
        correlation(i) = sum(received_part .* pilot_samples);
    end

    % Find correlation peak
    [peak, start_index] = max(abs(correlation));

    % Synchronize frame
    synced_frame = [rx(start_index:end) rx(1:start_index-1)];

    % Calculate delay
    delay = (start_index-1)/Fs;

    fprintf('Start index = %d\n',start_index);
    fprintf('Time delay = %f seconds\n',delay);

    % Plot correlation
    figure;
    stem(correlation);
    title('Pilot Correlation');
    xlabel('Sample Index');
    ylabel('Correlation');

end