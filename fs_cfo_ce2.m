clc; clear; close all;

% OBJECTIVE 5(b): IMPLEMENTATION USING TWO SDRs

% 1. Parameters
Fs  = 1e6;                  % Sampling frequency
SPS = 8;                    % Samples per symbol
fc  = 2.4e9;                % Carrier frequency

txRadioID = 'usb:0';        % Transmitter Pluto
rxRadioID = 'usb:1';        % Receiver Pluto

pilot = [1 1 1 1 1 -1 -1 1 1 -1 1 -1 1];    % Barker-13
bits  = randi([0 1],1,50);                 % Information bits
data  = 2*bits - 1;                         % BPSK
frame = [pilot data];

% 2. Transmit signal
txSignal = 0.7*repelem(frame,SPS);
txSignal = complex(txSignal(:), 0);
N = length(txSignal);

% 3. Configure the Plutos
txPluto = sdrtx('Pluto', ...
    'RadioID',txRadioID, ...
    'CenterFrequency',fc, ...
    'BasebandSampleRate',Fs, ...
    'Gain',-10);

rxPluto = sdrrx('Pluto', ...
    'RadioID',rxRadioID, ...
    'CenterFrequency',fc, ...
    'BasebandSampleRate',Fs, ...
    'SamplesPerFrame',10*N, ...
    'GainSource','Manual', ...
    'Gain',30, ...
    'OutputDataType','double');

% 4. Transmit and receive
disp('Starting transmission...');
transmitRepeat(txPluto,txSignal);
pause(2);

for i = 1:5
    rxPluto();              % discard old buffers
end
receivedWaveform = rxPluto();
disp('Signal received.');

% 5. Receiver processing
[synced, corrected, equalized, estimated_CFO] = ...
    FS_CFO_CE(receivedWaveform.',pilot,SPS,Fs,N);

fprintf('Estimated CFO: %.1f Hz\n', estimated_CFO);

% 6. BER
pilotLength = length(pilot)*SPS;
infoIndices = pilotLength + SPS/2 : SPS : ...
    pilotLength + (length(bits)-1)*SPS + SPS/2;

receivedSymbols = equalized(infoIndices);
detectedBits = real(receivedSymbols) >= 0;

errors = sum(bits ~= detectedBits);
BER = errors/length(bits);

fprintf('Bit errors: %d out of %d\n', errors, length(bits));
fprintf('BER: %.4f\n', BER);

% 7. Time domain plots (one frame)
figure;
subplot(4,1,1); plot(real(txSignal));
title('Transmitted BPSK Signal'); ylabel('Amplitude'); grid on;

subplot(4,1,2); plot(real(synced(1:N)));
title('After Frame Synchronization'); ylabel('Amplitude'); grid on;

subplot(4,1,3); plot(real(corrected(1:N)));
title('After CFO Correction'); ylabel('Amplitude'); grid on;

subplot(4,1,4); plot(real(equalized(1:N)));
title('After Channel Equalization'); xlabel('Samples'); ylabel('Amplitude'); grid on;

% 8. Constellations
figure;
subplot(1,2,1);
scatter(real(corrected(infoIndices)), imag(corrected(infoIndices)), 30,'r','filled');
title('Before Equalization'); xlabel('I'); ylabel('Q'); grid on; axis equal;

subplot(1,2,2);
scatter(real(receivedSymbols), imag(receivedSymbols), 30,'b','filled');
title('After Equalization'); xlabel('I'); ylabel('Q'); grid on; axis equal;

% 9. Release devices
release(txPluto);
release(rxPluto);
disp('Completed.');


% Function
function [synced, corrected, equalized, estimated_CFO] = ...
    FS_CFO_CE(rx,pilot,SPS,Fs,frameLen)

rx = rx(:).';
pilotSignal = repelem(pilot,SPS);
N = length(rx);
L = length(pilotSignal);

% Frame synchronization + coarse CFO search
fGrid = -120e3:1e3:120e3;
templates = exp(1j*2*pi*fGrid(:)*(0:L-1)/Fs) .* pilotSignal;

if N > frameLen
    kMax = N - frameLen + 1;    % complete frames only
else
    kMax = N;                   % single circular frame (5a)
end

best = 0;
for k = 1:kMax
    segment = rx(mod((k-1)+(0:L-1),N)+1);
    [m,i] = max(abs(conj(templates)*segment.'));
    if m > best
        best = m; startIndex = k; coarseCFO = fGrid(i);
    end
end
synced = circshift(rx,[0,-(startIndex-1)]);

% Fine CFO from pilot
t = (0:N-1)/Fs;
wiped = synced(1:L) .* exp(-1j*2*pi*coarseCFO*t(1:L)) .* pilotSignal;
p = polyfit(t(1:L), unwrap(angle(wiped)), 1);
estimated_CFO = coarseCFO + p(1)/(2*pi);

% Refinement over whole frame (squaring removes BPSK data)
idx = SPS/2 : SPS : frameLen;
s = synced(idx) .* exp(-1j*2*pi*estimated_CFO*t(idx));
q = polyfit(t(idx), unwrap(angle(s.^2))/2, 1);
estimated_CFO = estimated_CFO + q(1)/(2*pi);

% CFO correction
corrected = synced .* exp(-1j*2*pi*estimated_CFO*t);

% Channel estimation and equalization
h = sum(corrected(1:L).*pilotSignal) / sum(pilotSignal.^2);
equalized = corrected / h;
end