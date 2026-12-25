function [letter,mask,holes,n] = recognizeLetter(roi)
%RECOGNIZELETTER  Fotoğraftaki harfin A mı B mi olduğunu bulur.
%   Fikir: A harfinde 1, B harfinde 2 kapalı boşluk vardır. Boşlukları say.
%   Girdi : roi    = fotoğrafın kesikli çerçeve içindeki kısmı
%   Çıktı : letter = 'A', 'B' ya da 'Unknown' (tanınmadı)
%           mask   = siyah beyaz harf,  holes = kapalı boşluklar,  n = boşluk sayısı

    % 1) Renkli görüntüyü griye çevir
    gray = im2gray(roi);
    % 2) Siyah beyaz yap: koyu yerler (kalem) 1, açık yerler (kağıt) 0 olur.
    %    'adaptive' = eşik her bölgede ayrı hesaplanır, gölge olsa da çalışır
    mask = ~imbinarize(gray,'adaptive', ...
        'ForegroundPolarity','dark','Sensitivity',0.55);

    % 3) Temizlik
    mask = imclearborder(mask);             % kenara değen şekilleri sil (parmak, arka plan)
    mask = imclose(mask,strel('disk',2));   % çizgideki küçük kopuklukları kapat
    mask = bwareaopen(mask,30);             % 30 pikselden küçük lekeleri sil
    mask = bwareafilt(mask,1);              % yalnızca en büyük şekli bırak: harf

    % 4) Kapalı boşlukları bul: içi doldurulmuş harf eksi harfin kendisi
    holes = imfill(mask,'holes') & ~mask;
    holes = bwareaopen(holes,50);           % 50 pikselden küçük boşlukları sayma
    cc = bwconncomp(holes);                 % ayrı duran boşlukları bul
    n = cc.NumObjects;                      % boşluk sayısı
    letter = 'Unknown';

    % Hiç şekil kalmadıysa çık
    if ~any(mask(:))
        return;
    end

    % 5) Şekil çok küçükse harf sayma (en az %25 yükseklik, %12 genişlik)
    s = regionprops(mask,'BoundingBox');    % harfi çevreleyen kutu [x y genişlik yükseklik]
    box = s(1).BoundingBox;
    if box(4) < 0.25*size(mask,1) || box(3) < 0.12*size(mask,2)
        return;
    end

    % 6) Karar: boşluk sayısı ve boşluğun yeri (0 = harfin tepesi, 1 = altı)
    p = regionprops(cc,'Centroid');         % boşlukların merkezi
    if n == 1
        y = (p(1).Centroid(2)-box(2))/box(4);
        if y < 0.60                         % A'nın üçgeni üst taraftadır
            letter = 'A';
        end
    elseif n == 2
        y = sort(arrayfun(@(q) (q.Centroid(2)-box(2))/box(4),p));
        % B: biri üstte biri altta ve aralarında yeterli mesafe var
        if y(1) < 0.55 && y(2) > 0.45 && diff(y) > 0.18
            letter = 'B';
        end
    end
end
