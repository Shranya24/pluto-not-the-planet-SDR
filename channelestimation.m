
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

% =====================================
% PART 1: CHANNEL EFFECT
% =====================================

% Generate complex channel attenuation
attenuation = rand + 1i*rand;

% Apply channel effect
attenuated_txSignal = attenuation * txSignal;

% Introduce unknown shift
random_index = randi([1, frame_size]);

received_data = [attenuated_txSignal(random_index:frame_size) ...
                 attenuated_txSignal(1:random_index-1)];

% =====================================
% PART 2: FRAME SYNCHRONIZATION
% =====================================

[synced_frame, estimated_channel, equalized_frame, start_index] = ...
    FS_CE_BPSK(received_data, SPS, Fs, pilot);

% Display results
disp(['Random index = ', num2str(random_index)]);
disp(['Detected start index = ', num2str(start_index)]);

disp('Actual channel coefficient:');
disp(attenuation);

disp('Estimated channel coefficient:');
disp(estimated_channel);

% =====================================
% PART 3: EXTRACT INFORMATION SYMBOLS
% =====================================

pilot_length = length(pilot)*SPS;

info_indices = pilot_length + SPS/2 : SPS : ...
               pilot_length + (length(bits)-1)*SPS + SPS/2;

% Information after frame synchronization
symbols_sync = synced_frame(info_indices);

% Information after channel equalization
symbols_equalized = equalized_frame(info_indices);

% Detect original bits
detected_bits = real(symbols_equalized) > 0;

disp('Original bits:');
disp(bits);

disp('Detected bits after equalization:');
disp(detected_bits);

% =====================================
% PART 4: PLOT SIGNALS
% =====================================

figure;

subplot(3,1,1);
plot(txSignal, 'b');
title('Original Transmitted BPSK Signal');
xlabel('Samples');
ylabel('Amplitude');
ylim([-2 2]);
grid on;

subplot(3,1,2);
plot(real(received_data), 'r');
title('Received Signal After Channel and Unknown Shift');
xlabel('Samples');
ylabel('Real Amplitude');
ylim([-1 1]);
grid on;

subplot(3,1,3);
plot(real(equalized_frame), 'g');
title('Equalized Received Signal');
xlabel('Samples');
ylabel('Real Amplitude');
ylim([-2 2]);
grid on;

% =====================================
% PART 5: ONLY TWO CONSTELLATION DIAGRAMS
% =====================================

figure;

% (i) After Frame Synchronization
subplot(1,2,1);

scatter(real(symbols_sync), imag(symbols_sync), ...
        80, 'r', 'filled');

title('After Frame Synchronization');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');
grid on;
axis square;

% (ii) After Frame Synchronization + Channel Estimation + Equalization
subplot(1,2,2);

scatter(real(symbols_equalized), imag(symbols_equalized), ...
        80, 'b', 'filled');

title('After Channel Estimation and Equalization');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');
axis([-1.5 1.5 -1.5 1.5]);
axis square;
grid on;


% =====================================
% LOCAL FUNCTION: FS_CE_BPSK
% =====================================

function [synced_frame, estimated_channel, equalized_frame, start_index] = ...
         FS_CE_BPSK(rx, SPS, Fs, pilot)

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

    % Frame synchronization
    synced_frame = [rx(start_index:end) rx(1:start_index-1)];

    % Calculate delay
    delay = (start_index-1)/Fs;

    fprintf('Start index = %d\n',start_index);
    fprintf('Time delay = %f seconds\n',delay);

    % =================================
    % CHANNEL ESTIMATION
    % =================================

    % Extract received pilot
    received_pilot = synced_frame(1:L);

    % Estimate channel coefficient
    estimated_channel = sum(received_pilot .* conj(pilot_samples)) ...
                        / sum(abs(pilot_samples).^2);

    % =================================
    % CHANNEL EQUALIZATION
    % =================================

    equalized_frame = synced_frame / estimated_channel;

    % Plot correlation
    figure;
    stem(abs(correlation));
    title('Pilot Correlation');
    xlabel('Sample Index');
    ylabel('Correlation Magnitude');
    grid on;

end
