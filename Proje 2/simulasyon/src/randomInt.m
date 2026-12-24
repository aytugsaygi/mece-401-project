function k = randomInt(n, seed)
%RANDOMINT  1, 2, ..., n arasında rastgele bir tam sayı üretir.
%
%   k = randomInt(n)           sayı üretir
%   randomInt('seed', s)       üreteci s tohumu ile başlatır ([] : saat)
%
%   Hazır randi yerine kendi üretecimiz: Park-Miller doğrusal eşlenik üreteç
%       s(i+1) = 16807 * s(i)  mod  (2^31 - 1)
%   Çarpım 2^53'ten küçük olduğu için double ile hatasız hesaplanır.

    persistent s
    M = 2147483647;             % 2^31 - 1 (asal)

    if ischar(n)                % başlatma
        if isempty(seed)
            seed = floor(now() * 86400 * 1000); %#ok<TNOW1>  milisaniye
        end
        s = mod(floor(abs(seed)), M - 1) + 1;   % 1 .. M-1
        for i = 1:20            % yakın tohumların benzer başlamasını önler
            s = mod(16807 * s, M);
        end
        k = s;
        return
    end

    if isempty(s)
        error('Initialise the generator first: randomInt(''seed'', value)');
    end
    s = mod(16807 * s, M);
    k = 1 + floor(n * (s / M)); % s/M < 1 olduğundan k <= n
end
