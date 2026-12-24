
clc;
clear;
close all;

%% 1. PARAMETERS

modType = 'PSK';      % 'PSK' or 'QAM'
M = 4;
SPS = 8;
Fs = 1e6;
SNR = 30;
numSym = 200;

k = log2(M);
phi = (M == 4)*pi/4;

%% 2. PILOT AND INFORMATION

pilot = [1 1 1 1 1 -1 -1 1 1 -1 1 -1 1];

bits = randi([0 1], 1, numSym*k);
dataSym = bit2int(reshape(bits,k,[]),k);

% Modulation
if strcmp(modType,'PSK')
    data = pskmod(dataSym,M,phi,'gray');
    ideal = pskmod(0:M-1,M,phi,'gray');
else
    data = qammod(dataSym,M,'UnitAveragePower',true);
    ideal = qammod(0:M-1,M,'UnitAveragePower',true);
end

%% 3. CREATE TRANSMITTED FRAME

frame = [pilot data];

txSignal = repelem(frame,SPS);

N = length(txSignal);

%% 4. CHANNEL EFFECTS

% Random channel attenuation and phase
h = rand + 1i*rand;

received = h*txSignal;

% Random circular shift
random_index = randi(N);
received = circshift(received,1-random_index);

% Add AWGN
received = awgn(received,SNR,'measured');

%% 5. FRAME SYNCHRONIZATION

pilot_up = repelem(pilot,SPS);
L = length(pilot_up);

% Circular extension
rx_extended = [received received(1:L-1)];

% Correlation
corr = zeros(1,N);

for i = 1:N
    part = rx_extended(i:i+L-1);

    corr(i) = abs(sum(part.*pilot_up)) / ...
              sqrt(L*sum(abs(part).^2));
end

% Find pilot position
[~,start_index] = max(corr);

% Synchronize frame
synced = circshift(received,1-start_index);

fprintf('Random index = %d\n',random_index);
fprintf('Detected index = %d\n',start_index);

figure;
plot(corr);
grid on;
title('Pilot Correlation');
xlabel('Sample Index');
ylabel('Correlation');

%% 6. CHANNEL ESTIMATION AND EQUALIZATION

% Estimate channel using pilot
estimated_h = sum(synced(1:L).*pilot_up)/L;

% Equalization
equalized = synced/estimated_h;

disp('Actual channel:');
disp(h);

disp('Estimated channel:');
disp(estimated_h);

%% 7. EXTRACT INFORMATION SYMBOLS

indices = L + SPS/2 : SPS : N;

symbols_sync = synced(indices);
symbols_equalized = equalized(indices);

%% 8. DEMODULATION

if strcmp(modType,'PSK')
    rxSym = pskdemod(symbols_equalized,M,phi,'gray');
else
    rxSym = qamdemod(symbols_equalized,M,'UnitAveragePower',true);
end

detected_bits = reshape(int2bit(rxSym,k),1,[]);

% Error rates
SER = mean(rxSym ~= dataSym);
BER = mean(detected_bits ~= bits);

fprintf('SER = %f\n',SER);
fprintf('BER = %f\n',BER);

%% 9. SIGNAL PLOTS

figure;

subplot(3,1,1);
plot(real(txSignal),'b');
grid on;
title('Original Transmitted Signal');
xlabel('Samples');
ylabel('Amplitude');

subplot(3,1,2);
plot(real(received),'r');
grid on;
title('Received Signal After Channel and Noise');
xlabel('Samples');
ylabel('Amplitude');

subplot(3,1,3);
plot(real(equalized),'g');
grid on;
title('Equalized Signal');
xlabel('Samples');
ylabel('Amplitude');

%% 10. CONSTELLATION DIAGRAMS

figure;

subplot(1,2,1);
scatter(real(symbols_sync),imag(symbols_sync),30,'r','filled');
grid on;
axis equal;
title('After Frame Synchronization');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');

subplot(1,2,2);
scatter(real(symbols_equalized),imag(symbols_equalized),30,'b','filled');
hold on;

plot(real(ideal),imag(ideal),'k+','MarkerSize',10,'LineWidth',1.5);

grid on;
axis square;
axis([-1.8 1.8 -1.8 1.8]);

title('After Channel Estimation and Equalization');
xlabel('In-phase (I)');
ylabel('Quadrature (Q)');

sgtitle(sprintf('%d-%s',M,modType));
