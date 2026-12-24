clc; clear; close all;

% ============ SETTINGS ============
modType = 'QAM';     % 'PSK' or 'QAM'
M       = 4;         % start with 4, then 16, 64
Nsym    = 400;       % data symbols per frame
SPS     = 8;
Fs      = 1e6;       % 125 kBd
fc      = 900e6;     % must lie inside the bandwidth of BOTH RoF blocks
txGain  = -30;       % dB, start LOW
rxGain  = 10;        % dB, start LOW
txID    = 'usb:0';
rxID    = 'usb:1';

% ============ BUILD THE FRAME ============
k = log2(M);
rng(1);
pilot = 2*randi([0 1], 1, 127) - 1;      % BPSK pilot
bits  = randi([0 1], Nsym*k, 1);
data  = modulate_bits(bits, modType, M).';

frame = [pilot data pilot];              % pilot at both ends
Nf = length(frame);
Np = length(pilot);

h = rcosdesign(0.35, 8, SPS, 'sqrt');
txWave = [upfirdn(frame, h, SPS) zeros(1, 100*SPS)].';
txWave = 0.8 * txWave / max(abs(txWave));

% ============ TRANSMIT AND RECEIVE ============
tx = sdrtx('Pluto', 'RadioID', txID, 'CenterFrequency', fc, ...
           'BasebandSampleRate', Fs, 'Gain', txGain);
rx = sdrrx('Pluto', 'RadioID', rxID, 'CenterFrequency', fc, ...
           'BasebandSampleRate', Fs, 'GainSource', 'Manual', ...
           'Gain', rxGain, 'OutputDataType', 'double', ...
           'SamplesPerFrame', 4*length(txWave));

transmitRepeat(tx, txWave);
pause(1);
for n = 1:5, r = rx(); end               % discard start-up buffers
release(rx);
release(tx);                             % stops the transmitter

fprintf('Peak received level = %.2f (keep below about 0.8)\n', ...
        max(abs([real(r); imag(r)])));

% ============ SYNCHRONIZATION ============
r = r.' - mean(r);
y = conv(r, h, 'same');                  % matched filter
N = length(y);
t = (0:N-1)/Fs;

ref = zeros(1, (Np-1)*SPS + 1);
ref(1:SPS:end) = pilot;
REF = conj(fft(ref, N));
maxStart = N - (Nf-1)*SPS;

% Joint search over frame start and frequency offset
best = 0;
for df = -60e3:400:60e3
    c = ifft(fft(y .* exp(-1j*2*pi*df*t)) .* REF);
    [pk, idx] = max(abs(c(1:maxStart)));
    if pk > best
        best = pk; start = idx; cfo = df;
    end
end

sel = start + (0:Nf-1)*SPS;
s = y(sel) .* exp(-1j*2*pi*cfo*t(sel));
n = 0:Nf-1;

% Fine frequency: phase slope across the first pilot
p = polyfit(0:Np-1, unwrap(angle(s(1:Np).*pilot)), 1);
s = s .* exp(-1j*p(1)*n);

% Finer still: phase change between the two pilots
h1 = mean(s(1:Np).*pilot);
h2 = mean(s(end-Np+1:end).*pilot);
dw = angle(h2*conj(h1)) / (Nf-Np);
s = s .* exp(-1j*dw*n);

cfo = cfo + (p(1) + dw) * (Fs/SPS) / (2*pi);

% ============ CHANNEL ESTIMATION AND EQUALIZATION ============
chan = mean([s(1:Np).*pilot, s(end-Np+1:end).*pilot]);
eqSym = s / chan;
rxData = eqSym(Np+1 : Np+Nsym);

% ============ RESULTS ============
rxBits = demodulate_symbols(rxData.', modType, M);
ber = mean(bits ~= rxBits);
evm = 100 * sqrt(mean(abs(rxData-data).^2) / mean(abs(data).^2));

fprintf('Frequency offset = %.1f Hz\n', cfo);
fprintf('BER = %g\nEVM = %.2f %%\n', ber, evm);

figure;
subplot(2,2,1); plot(real(r)); title('Received I'); grid on;
subplot(2,2,2); plot((-N/2:N/2-1)*Fs/N/1e3, ...
                     20*log10(abs(fftshift(fft(r)))/N + eps));
title('Received Spectrum'); xlabel('kHz'); grid on;
d = s(Np+1 : Np+Nsym);      % data symbols only
subplot(2,2,3); plot(real(d), imag(d), '.'); axis equal; grid on;
title('Before Equalization');
subplot(2,2,4); plot(real(rxData), imag(rxData), '.'); hold on;
plot(real(data), imag(data), 'kx'); axis equal; grid on;
title(sprintf('After Equalization (%d-%s)', M, modType));

% ============ LOCAL FUNCTIONS ============
function symbols = modulate_bits(bits, modType, M)
    if strcmpi(modType, 'PSK')
        symbols = pskmod(bits, M, (M>2)*pi/M, 'gray', 'InputType', 'bit');
    else
        symbols = qammod(bits, M, 'gray', 'InputType', 'bit', ...
                         'UnitAveragePower', true);
    end
end

function bits = demodulate_symbols(symbols, modType, M)
    if strcmpi(modType, 'PSK')
        bits = pskdemod(symbols, M, (M>2)*pi/M, 'gray', 'OutputType', 'bit');
    else
        bits = qamdemod(symbols, M, 'gray', 'OutputType', 'bit', ...
                        'UnitAveragePower', true);
    end
    bits = double(bits);
end