clc;
clear;
close all;

% 1. PARAMETERS
SPS = 8;
Fs = 1e6;
fc = 2.4e9;
numBits = 100;

% 2. PILOT (BARKER-13) AND INFORMATION
pilot = [1 1 1 1 1 -1 -1 1 1 -1 1 -1 1];
Lp = length(pilot);
bits = randi([0 1], 1, numBits);
frame = [pilot, 2*bits-1];

txSignal = 0.8 * repelem(frame, SPS);
x = complex([zeros(1,1000) txSignal zeros(1,1000)].');

% 3. TWO PLUTOS (check IDs with: findPlutoRadio)
tx = sdrtx('Pluto', 'RadioID', 'usb:0', 'CenterFrequency', fc, ...
           'BasebandSampleRate', Fs, 'Gain', -10);
rx = sdrrx('Pluto', 'RadioID', 'usb:1', 'CenterFrequency', fc, ...
           'BasebandSampleRate', Fs, 'SamplesPerFrame', 10000, ...
           'GainSource', 'Manual', 'Gain', 30, 'OutputDataType', 'double');

% 4. TRANSMIT ONCE AND CAPTURE
tx(complex(zeros(size(x))));                % warm up TX (zeros only)
for k = 1:10, rx(); end                     % start RX, flush old data

tx(x);                                      % frame is sent only once

received = [];
for k = 1:20
    received = [received; rx()];
end
release(tx);
release(rx);
received = received.' - mean(received);     % row vector, DC removed

% 5. LOCATE THE BURST (energy detection)
L = length(txSignal);
p = filter(ones(1,L)/L, 1, abs(received).^2);
[~, e] = max(p);

% 6. SYNC, CFO CORRECTION, CHANNEL ESTIMATION AND EQUALIZATION
% Pass only the part around the burst, so the search runs quickly
segment = received(max(1,e-L-1000) : min(length(received),e+1000));

[synced, corrected, equalized, estimated_CFO] = ...
        FS_CFO_CE(segment, pilot, SPS, Fs, L);

% 7. SYMBOL RECOVERY
symbols = mean(reshape(equalized(1:L), SPS, []), 1);   % average each symbol
receivedSymbols = symbols(Lp+1:end);

estimated_CFO
BER = mean((real(receivedSymbols) > 0) ~= bits)

% 8. CONSTELLATIONS AT EACH STAGE
toSymbols = @(sig) mean(reshape(sig(1:L), SPS, []), 1);
dataOnly  = @(sym) sym(Lp+1:end);

stage = { received(SPS*(Lp + (1:numBits))), ...    % before frame sync
    dataOnly(toSymbols(synced)), ...         % after frame sync
    dataOnly(toSymbols(corrected)), ...      % after CFO removal
    dataOnly(toSymbols(equalized)) };        % after equalization

names = {'Before Frame Sync', 'After Frame Sync', ...
    'After CFO Removal', 'After Equalization'};

figure;
for k = 1:4
    subplot(2,2,k);
    plot(real(stage{k}), imag(stage{k}), 'o');
    lim = 1.3*max(abs(stage{k}));
    xlim([-lim lim]); ylim([-lim lim]);
    axis square; grid on;
    xlabel('In-phase'); ylabel('Quadrature');
    title(names{k});
end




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