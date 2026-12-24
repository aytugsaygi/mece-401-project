function s = quinticSteps(cfg, t)
%QUINTICSTEPS  0'dan 1'e 5. derece profil: uçlarda hız ve ivme sıfır.
%   t : sabit hızla sürecek süre. Profilin tepe hızı ortalamanın 1.875 katı
%   olduğundan hız sınırı aşılmasın diye süre bu oranda uzatılır.
    n = max(2, ceil(1.875 * t / cfg.dt) + 1);
    x = linspace(0, 1, n)';
    s = 10*x.^3 - 15*x.^4 + 6*x.^5;
end
