function kalibrasyon()
%KALIBRASYON  Kamera yerine sabitlendikten sonra BİR KEZ çalıştırılır.
%   1. fotoğraf: palet ve kuleler BOŞ.
%   2. fotoğraf: her kulede 3 parça (ayarlar.m > kalibParca).
%   Sonuç kalibrasyon.mat dosyasına yazılır. Kamera oynarsa yeniden yapılır.
    a = ayarlar();
    tek = a.paletKam == a.kuleKam;
    k.paletRef = fotografAl(a.paletKam, '1) Palet ve kuleler BOŞ olsun. Palet fotoğrafı:');
    k.paletPts = tikla(k.paletRef, {'YUVA 1 merkezi', 'YUVA 4 merkezi', 'YUVA 5 merkezi', 'YUVA 8 merkezi'});
    if tek
        k.kuleRef = k.paletRef;
    else
        k.kuleRef = fotografAl(a.kuleKam, '1b) Kuleler BOŞ olsun. Kule fotoğrafı:');
    end
    dolu = fotografAl(a.kuleKam, sprintf('2) Her kuleye %d parça koyun. Kule fotoğrafı:', a.kalibParca));
    if ~isequal(size(dolu), size(k.kuleRef))
        error('Boş ve dolu kule fotoğraflarının boyutu farklı: aynı kamerayla çekin.');
    end
    p = tikla(dolu, {'KULE 1: en alttaki parçanın ALT ortası', 'KULE 1: en üstteki parçanın ÜST ortası', ...
                     'KULE 2: en alttaki parçanın ALT ortası', 'KULE 2: en üstteki parçanın ÜST ortası'});
    k.kuleTaban = p([1 3], :);
    k.kuleAdim  = (p([2 4], :) - p([1 3], :)) / a.kalibParca;   % bir parçanın pikselde boyu
    [~, B] = durumBul(k, k.paletRef, dolu, a.esik);
    save(fullfile(fileparts(mfilename('fullpath')), 'kalibrasyon.mat'), '-struct', 'k');
    if isequal(B, a.kalibParca * [1 1])
        disp('Kalibrasyon tamam, kuleler doğru okundu.');
    else
        warning('Kalibrasyon kaydedildi ama kuleler [%d %d] okundu. Tıklamaları veya ışığı kontrol edin.', B);
    end
end

function p = tikla(img, adlar)
    f = figure('Name', 'Kalibrasyon', 'NumberTitle', 'off');
    image(img); axis image off; hold on;
    p = zeros(numel(adlar), 2);
    for i = 1:numel(adlar)
        title(['Tıkla: ' adlar{i}], 'FontSize', 14);
        [x, y] = ginput(1);
        if isempty(x), error('Kalibrasyon iptal edildi.'); end
        p(i, :) = [x y];
        plot(x, y, 'g+', 'MarkerSize', 16, 'LineWidth', 2);
    end
    close(f);
end
