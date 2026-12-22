
clc;
clear;
close all;

% =========================================
% PARAMETERS
% =========================================

SPS = 8;                  % Samples per symbol
numBits = 10000;          % Number of bits per iteration
iterations = 100;         % Number of iterations

SNR_dB = 0:2:10;          % SNR values in dB
SNR_linear = 10.^(SNR_dB/10);

% =========================================
% PULSE SHAPING FILTERS
% =========================================

% Rectangular pulse
h_rect = ones(1,SPS)/sqrt(SPS);

% Root Raised Cosine pulse
rolloff = 0.35;
span = 10;

h_rrc = rcosdesign(rolloff,span,SPS,'sqrt');

% Normalize RRC filter energy
h_rrc = h_rrc/sqrt(sum(h_rrc.^2));

% Matched filters
matched_rect = fliplr(h_rect);
matched_rrc = fliplr(h_rrc);

% =========================================
% BER INITIALIZATION
% =========================================

BER_rect = zeros(1,length(SNR_dB));
BER_rrc = zeros(1,length(SNR_dB));

% =========================================
% SIMULATION
% =========================================

for s = 1:length(SNR_dB)

    errors_rect = 0;
    errors_rrc = 0;

    for iter = 1:iterations

        % Generate random information bits
        bits = randi([0 1],1,numBits);

        % BPSK modulation
        symbols = 2*bits - 1;

        % =====================================
        % UPSAMPLING
        % =====================================

        upsampled = zeros(1,numBits*SPS);
        upsampled(1:SPS:end) = symbols;

        % =====================================
        % RECTANGULAR PULSE SHAPING
        % =====================================

        tx_rect = conv(upsampled,h_rect);

        % =====================================
        % RRC PULSE SHAPING
        % =====================================

        tx_rrc = conv(upsampled,h_rrc);

        % =====================================
        % ADD AWGN
        % =====================================

        N0 = 1/SNR_linear(s);

        noise_rect = sqrt(N0/2)*randn(size(tx_rect));
        noise_rrc = sqrt(N0/2)*randn(size(tx_rrc));

        rx_rect = tx_rect + noise_rect;
        rx_rrc = tx_rrc + noise_rrc;

        % =====================================
        % MATCHED FILTERING
        % =====================================

        filtered_rect = conv(rx_rect,matched_rect);
        filtered_rrc = conv(rx_rrc,matched_rrc);

        % =====================================
        % SAMPLING
        % =====================================

        sample_rect = filtered_rect(length(h_rect):SPS:...
                       length(h_rect)+(numBits-1)*SPS);

        sample_rrc = filtered_rrc(length(h_rrc):SPS:...
                      length(h_rrc)+(numBits-1)*SPS);

        % =====================================
        % BIT DETECTION
        % =====================================

        detected_rect = sample_rect >= 0;
        detected_rrc = sample_rrc >= 0;

        % =====================================
        % ERROR COUNTING
        % =====================================

        errors_rect = errors_rect + sum(detected_rect ~= bits);
        errors_rrc = errors_rrc + sum(detected_rrc ~= bits);

    end

    % =====================================
    % BER CALCULATION
    % =====================================

    BER_rect(s) = errors_rect/(numBits*iterations);
    BER_rrc(s) = errors_rrc/(numBits*iterations);

end

% =========================================
% DISPLAY BER VALUES
% =========================================

disp('SNR (dB):');
disp(SNR_dB);

disp('BER for Rectangular Pulse:');
disp(BER_rect);

disp('BER for RRC Pulse:');
disp(BER_rrc);

% =========================================
% COMBINED BER PLOT
% =========================================

% Small plotting floor for zero-error points
plot_floor = 0.5/(numBits*iterations);

figure;

semilogy(SNR_dB,max(BER_rect,plot_floor),'ro-', ...
    'LineWidth',1.8,'MarkerSize',7);

hold on;

semilogy(SNR_dB,max(BER_rrc,plot_floor),'bs-', ...
    'LineWidth',1.8,'MarkerSize',7);

grid on;

xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');

title('BER Comparison: Rectangular vs RRC Pulse Shaping');

legend('Rectangular Pulse','RRC Pulse','Location','southwest');

hold off;

