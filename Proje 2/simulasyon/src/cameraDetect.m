function det = cameraDetect(cfg, img)
%CAMERADETECT  Görüntülerden Sektör A ve B'nin durumunu çıkarır.
%   det.A      : 1x8, dolu yuvalar
%   det.B      : 1x2, kule yükseklikleri (parça sayısı)
%   det.posA   : bulunan parçaların ölçülen [x y] konumları (mm)
%   det.slotA  : posA satırlarının ait olduğu yuvalar
%   det.pixA   : görüntüdeki merkezler [u v]
%   Yalnızca piksellere bakar; gerçek durumu bilmez. Toolbox gerektirmez.

    r = cfg.partRadius;  h = cfg.partHeight;

    % ----- Sektör A: renk eşiği -> bağlı bileşen -> merkez -> yuva -----
    I = double(img.top);
    mask = I(:,:,1) > 175 & (I(:,:,1) - I(:,:,3)) > 90;
    c = cfg.camTop;
    zTop = cfg.plateZ + h;
    k = c.f / (c.pos(3) - zTop);            % parça üst yüzünde piksel/mm
    areaRef = pi * (r*k)^2;

    det.A = false(1, 8);
    det.posA = zeros(0, 2);  det.slotA = zeros(0, 1);  det.pixA = zeros(0, 2);
    blobs = connectedBlobs(mask);
    for i = 1:numel(blobs)
        [v, u] = ind2sub(size(mask), blobs{i});
        if numel(v) < 0.6*areaRef || numel(v) > 1.4*areaRef
            continue                        % gürültü / yabancı cisim
        end
        um = mean(u);  vm = mean(v);
        y = c.pos(2) - (um - (c.size(2)+1)/2) / k;   % pikselden mm'ye
        x = c.pos(1) - (vm - (c.size(1)+1)/2) / k;
        d = sqrt((cfg.slotXY(:,1) - x).^2 + (cfg.slotXY(:,2) - y).^2);
        [dmin, slot] = min(d);
        if dmin < cfg.slotSpacing/2
            det.A(slot) = true;
            det.posA(end+1, :)  = [x y];
            det.slotA(end+1, 1) = slot;
            det.pixA(end+1, :)  = [um vm];
        end
    end

    % ----- Sektör B: kule sütununda kesintisiz parça yüksekliği -----
    I = double(img.side);
    mask = (I(:,:,1) - I(:,:,3)) > 50;
    c = cfg.camSide;
    det.B = [0 0];
    for t = 1:2
        x = cfg.towerXY(t,1) + r;
        k = c.f / (c.pos(1) - x);
        [u, vBase] = projectSide(cfg, [x, cfg.towerXY(t,2), cfg.plateZ]);
        half = round(r*k/2);
        band = mask(:, round(u)-half : round(u)+half);
        filled = mean(double(band), 2) > 0.5;
        % Tabandan yukarı, boşluk görülene dek çıkılır. Böylece kulenin
        % üstünde havada taşınan parça kuleden sayılmaz.
        topRow = NaN;  miss = 0;
        for row = floor(vBase):-1:1
            if filled(row)
                topRow = row;  miss = 0;
            else
                miss = miss + 1;
                if miss > 2
                    break
                end
            end
        end
        if ~isnan(topRow)
            det.B(t) = round((vBase - topRow) / k / h);
        end
    end
end
