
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

% Frame size
frame_size = length(txSignal);

% Introduce unknown shift
random_index = randi([1, frame_size]);

received_data = [txSignal(random_index:frame_size) ...
                 txSignal(1:random_index-1)];

% PART 1: Extract information symbols without AWGN
pilot_length = length(pilot)*SPS;

info_indices = pilot_length + SPS/2 : SPS : ...
               pilot_length + (length(bits)-1)*SPS + SPS/2;

% Synchronize without AWGN (no correlation plot)
[synced_frame, start_index] = FS_BPSK(received_data, SPS, Fs, pilot, 0);

symbols_no_noise = synced_frame(info_indices);

% PART 2: Add AWGN
SNR = 10;
received_noisy = awgn(received_data, SNR);

% Synchronize with AWGN (one correlation plot)
[synced_noisy, start_noise] = FS_BPSK(received_noisy, SPS, Fs, pilot, 1);

% Extract information symbols with AWGN
symbols_with_noise = synced_noisy(info_indices);

% Display results
disp(['Random index = ', num2str(random_index)]);
disp(['Detected start index without AWGN = ', num2str(start_index)]);
disp(['Detected start index with AWGN = ', num2str(start_noise)]);

% PART 3: Plot waveforms
figure;

subplot(3,1,1);
plot(txSignal, 'b');
title('Original Transmitted BPSK Signal');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

subplot(3,1,2);
plot(received_noisy, 'r');
title('Received BPSK Signal with AWGN');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

subplot(3,1,3);
plot(synced_noisy, 'g');
title('Synchronized Received BPSK Signal with AWGN');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

% PART 4: Constellation without AWGN
figure;

subplot(1,2,1);
scatter(real(symbols_no_noise), imag(symbols_no_noise), 80, 'b', 'filled');
title('BPSK Constellation Without AWGN');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');
axis([-2 2 -2 2]);
axis square;
grid on;

% PART 5: Constellation with AWGN
subplot(1,2,2);
scatter(real(symbols_with_noise), imag(symbols_with_noise), 80, 'r', 'filled');
title('BPSK Constellation With AWGN');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');
axis([-2 2 -2 2]);
axis square;
grid on;


% =====================================
% LOCAL FUNCTION
% =====================================

function [synced_frame, start_index] = FS_BPSK(rx, SPS, Fs, pilot, show_plot)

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

    % Plot correlation only when requested
    if show_plot == 1
        figure;
        stem(correlation);
        title('Pilot Correlation with AWGN');
        xlabel('Sample Index');
        ylabel('Correlation');
        grid on;
    end

end
