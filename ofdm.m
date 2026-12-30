% Baseband OFDM, QPSK and 16-QAM, BER vs SNR over AWGN (no toolboxes needed)
clear; close all; clc; rng(1);

Nfft = 64;                      % FFT size
Ncp  = 16;                      % cyclic prefix length
used = [-26:-1 1:26];           % 52 subcarriers, DC and band edges left empty
pil  = [-21 -7 7 21];           % pilot subcarriers
dat  = setdiff(used, pil);      % 48 data subcarriers
pidx = mod(pil, Nfft) + 1;
idx  = mod(dat, Nfft) + 1;
Nsc  = numel(dat);
Nsym = 5000;                    % OFDM symbols per SNR point
SNRdB = 0:25;                   % SNR per used subcarrier (Es/N0)

Mlist = [4 16];
ber = zeros(numel(Mlist), numel(SNRdB));
th  = zeros(size(ber));

for m = 1:numel(Mlist)
    M = Mlist(m);  k = log2(M);
    for s = 1:numel(SNRdB)
        % Transmitter
        bits = randi([0 1], k, Nsc*Nsym);       % each column = one symbol (S/P)
        X = reshape(qam_mod(bits), Nsc, Nsym);
        txgrid = zeros(Nfft, Nsym);
        txgrid(idx,:) = X;                        % subcarrier mapping
        txgrid(pidx,:) = 1;                       % known pilots
        x  = ifft(txgrid);                        % (1/N)*sum, as in the theory
        tx = [x(end-Ncp+1:end,:); x];           % CP insertion
        tx = tx(:);

        % AWGN channel. Es = 1 and fft() has gain Nfft in noise power
        N0 = 10^(-SNRdB(s)/10) / Nfft;
        r  = tx + sqrt(N0/2)*(randn(size(tx)) + 1j*randn(size(tx)));

        % Receiver (symbol timing is known exactly in this simulation)
        r = reshape(r, Nfft+Ncp, Nsym);
        r = r(Ncp+1:end,:);                     % CP removal
        Y = fft(r);
        Y = Y(idx,:);                           % subcarrier demapping
        bhat = qam_demod(Y(:).', M);

        ber(m,s) = mean(bhat(:) ~= bits(:));

        % Theory for Gray-coded square QAM (exact for QPSK, approx. for 16-QAM)
        snr = 10^(SNRdB(s)/10);
        th(m,s) = (2/k)*(1 - 1/sqrt(M)) * erfc(sqrt(3*snr/(2*(M-1))));
    end
end

fprintf('FFT %d | data %d | pilots %d | unused %d | CP %d | samples/OFDM symbol %d\n', ...
    Nfft, Nsc, numel(pil), Nfft-numel(used), Ncp, Nfft+Ncp);
fprintf('OFDM symbols per point %d | bits per point: QPSK %d, 16-QAM %d | SNR %d to %d dB\n', ...
    Nsym, 2*Nsc*Nsym, 4*Nsc*Nsym, SNRdB(1), SNRdB(end));
fprintf('\nSNR (dB)   BER QPSK     BER 16-QAM   (0 means no errors observed)\n');
for s = find(mod(SNRdB,5) == 0)
    fprintf('%5d      %.3e    %.3e\n', SNRdB(s), ber(1,s), ber(2,s));
end

pl = ber;  pl(pl == 0) = NaN;     % zero cannot be drawn on a log axis
figure;
semilogy(SNRdB, th(1,:), 'b-', SNRdB, pl(1,:), 'bo', ...
    SNRdB, th(2,:), 'r-', SNRdB, pl(2,:), 'rs');
grid on; ylim([1e-6 1]);
xlabel('SNR per subcarrier, E_s/N_0 (dB)'); ylabel('Bit error rate');
title('OFDM over AWGN');
legend('QPSK theory', 'QPSK simulated', '16-QAM theory', '16-QAM simulated', ...
    'Location', 'southwest');

% Constellations at 20 dB
figure;
for m = 1:2
    k = log2(Mlist(m));
    X = qam_mod(randi([0 1], k, 2000));
    Y = X + sqrt(10^(-2)/2)*(randn(size(X)) + 1j*randn(size(X)));
    subplot(1,2,m); plot(real(Y), imag(Y), '.'); axis equal; grid on;
    title(sprintf('%d-QAM at 20 dB', Mlist(m)));
end

% Local functions
function s = qam_mod(b)
% Gray mapping, unit average energy. b is k-by-N, k = 2 or 4
if size(b,1) == 2
    s = ((1-2*b(1,:)) + 1j*(1-2*b(2,:))) / sqrt(2);
else
    I = (1-2*b(1,:)) .* (3-2*b(2,:));
    Q = (1-2*b(3,:)) .* (3-2*b(4,:));
    s = (I + 1j*Q) / sqrt(10);
end
end

function b = qam_demod(y, M)
if M == 4
    b = [real(y) < 0; imag(y) < 0];
else
    y = y*sqrt(10);
    b = [real(y) < 0; abs(real(y)) < 2; imag(y) < 0; abs(imag(y)) < 2];
end
end