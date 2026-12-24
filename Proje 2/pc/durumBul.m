function [A, B, bilgi] = durumBul(k, paletImg, kuleImg, esik)
%DURUMBUL  Boş referans fotoğrafla karşılaştırıp dolu yerleri bulur.
%   A : 1x8 (0/1) yuvalar,  B : 1x2 kule yükseklikleri
%   Parçanın rengi önemli değildir; boş zeminden farklı olması yeter.
    c = yuvaMerkezleri(k.paletPts);
    d = min([norm(c(2,:)-c(1,:)), norm(c(8,:)-c(1,:)), norm(c(4,:)-c(3,:)), norm(c(5,:)-c(4,:))]);
    F = fark(k.paletRef, paletImg);
    puanA = zeros(1, 8);
    for i = 1:8
        puanA(i) = ortalama(F, c(i,:), 0.2*d);
    end
    A = double(puanA > esik);

    F = fark(k.kuleRef, kuleImg);
    puanB = zeros(2, 5);  B = [0 0];
    for t = 1:2
        for n = 1:5
            puanB(t,n) = ortalama(F, k.kuleTaban(t,:) + (n-0.5)*k.kuleAdim(t,:), 0.25*norm(k.kuleAdim(t,:)));
        end
        bos = find(puanB(t,:) <= esik, 1);          % alttan yukarı ilk boş kat
        if isempty(bos), B(t) = 5; else, B(t) = bos - 1; end
    end
    bilgi = struct('merkez', c, 'yaricap', 0.2*d, 'puanA', puanA, 'puanB', puanB);
end

function F = fark(ref, img)
    if ~isequal(size(ref), size(img))
        error('Fotoğraf boyutu kalibrasyondakinden farklı: aynı kamerayı kullanın.');
    end
    ref = double(ref);  img = double(img);
    for r = 1:3                                     % ortam ışığı değişimini dengele
        oran = (img(:,:,r) + 10) ./ (ref(:,:,r) + 10);
        img(:,:,r) = img(:,:,r) / median(oran(:));
    end
    F = max(abs(img - ref), [], 3);
end

function m = ortalama(F, p, r)
    [h, w] = size(F);
    [x, y] = meshgrid(max(1,floor(p(1)-r)):min(w,ceil(p(1)+r)), max(1,floor(p(2)-r)):min(h,ceil(p(2)+r)));
    ic = (x-p(1)).^2 + (y-p(2)).^2 <= r^2;
    if ~any(ic(:)), m = 0; return, end              % görüntünün dışında
    m = median(F(sub2ind([h w], y(ic), x(ic))));
end
