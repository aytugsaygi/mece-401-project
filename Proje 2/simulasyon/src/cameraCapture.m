function img = cameraCapture(cfg, pos, tool)
%CAMERACAPTURE  İki sanal kameranın O ANKİ (gürültülü) görüntülerini üretir.
%   pos  : parçaların gerçek merkez konumları (n x 3), taşınan parça dahil
%   tool : [x y z açıklık] tutucu ucu ve parmak açıklığı; [] ise çizilmez
%   img.top : palete üstten bakış,  img.side : kulelere yandan bakış
%   Gerçek sistemde bu fonksiyonun yerini kameradan alınan görüntü alır.
%   Robot gövdesi çizilmez, yalnızca tutucu görünür.

    r = cfg.partRadius;  h = cfg.partHeight;
    rgb = [235 125 40];  steel = [165 170 176];  dark = [60 64 70];
    [top, side] = background(cfg);

    % ----- Üst kamera: alttaki parçadan üsttekine doğru boyanır -----
    [~, order] = sort(pos(:, 3));
    for i = order'
        p = pos(i, :);
        for z = linspace(p(3) - h/2, p(3) + h/2, 10)            % yan yüzey
            top = disc(cfg, top, p(1:2), z, r, 0.55*rgb);
        end
        top = disc(cfg, top, p(1:2), p(3) + h/2, r, rgb);       % üst yüz
    end
    if ~isempty(tool)
        for s = [1 -1]                                          % parmak uçları
            y = tool(2) + s*(tool(4) + 3);
            [u1, v1] = projectTop(cfg, [tool(1) + 8, y + 3, tool(3) + 8]);
            [u2, v2] = projectTop(cfg, [tool(1) - 8, y - 3, tool(3) + 8]);
            top = block(top, u1, u2, v1, v2, steel);
        end
    end
    img.top = finish(cfg, top);

    % ----- Yan kamera: uzaktaki parçadan yakındakine doğru boyanır -----
    [~, order] = sort(pos(:, 1));
    for i = order'
        side = standing(cfg, side, pos(i, :), rgb);
    end
    if ~isempty(tool)
        x = tool(1) + 8;
        for s = [1 -1]                                          % parmaklar
            y = tool(2) + s*(tool(4) + 3);
            [u1, v1] = projectSide(cfg, [x, y - 3, tool(3) + 92]);
            [u2, v2] = projectSide(cfg, [x, y + 3, tool(3) - 8]);
            side = block(side, u1, u2, v1, v2, steel);
        end
        [u1, v1] = projectSide(cfg, [x, tool(2) - 36, tool(3) + 120]);
        [u2, v2] = projectSide(cfg, [x, tool(2) + 36, tool(3) + 92]);
        side = block(side, u1, u2, v1, v2, dark);
    end
    img.side = finish(cfg, side);
end

function [top, side] = background(cfg)
    % Hareket etmeyen zemin bir kez hesaplanır, sonra saklanır
    persistent key T S
    now_ = {cfg.camTop, cfg.camSide, cfg.slotXY, cfg.towerXY};
    if ~isequal(key, now_)
        key = now_;
        z0 = cfg.plateZ;
        T = fill3([cfg.camTop.size 3], [150 155 160]);
        lo = min(cfg.slotXY) - [44 32];  hi = max(cfg.slotXY) + [44 32];
        [u1, v1] = projectTop(cfg, [hi(1) hi(2) z0]);
        [u2, v2] = projectTop(cfg, [lo(1) lo(2) z0]);
        T = block(T, u1, u2, v1, v2, [90 98 108]);
        for i = 1:8
            T = disc(cfg, T, cfg.slotXY(i,:), z0, cfg.partRadius + 2, [45 50 56]);
        end

        S = fill3([cfg.camSide.size 3], [196 200 204]);
        x = cfg.towerXY(1,1) + cfg.partRadius;
        [~, v] = projectSide(cfg, [x 0 0]);
        S = block(S, 1, size(S, 2), v, size(S, 1), [120 124 130]);
        for t = 1:2
            y = cfg.towerXY(t, 2);
            [u1, v1] = projectSide(cfg, [x, y - 32, z0]);
            [u2, v2] = projectSide(cfg, [x, y + 32, 0]);
            S = block(S, u1, u2, v1, v2, [70 76 84]);
        end
    end
    top = T;  side = S;
end

function I = fill3(sz, rgb)
    I = repmat(reshape(single(rgb), 1, 1, 3), sz(1), sz(2));
end

function I = disc(cfg, I, xy, z, r, rgb)
    [u, v] = projectTop(cfg, [xy z]);
    rp = r * cfg.camTop.f / (cfg.camTop.pos(3) - z);
    rows = max(1, floor(v - rp)) : min(size(I,1), ceil(v + rp));
    cols = max(1, floor(u - rp)) : min(size(I,2), ceil(u + rp));
    if isempty(rows) || isempty(cols)
        return                              % görüş alanı dışında
    end
    m = (cols - u).^2 + (rows' - v).^2 <= rp^2;
    for k = 1:3
        P = I(rows, cols, k);
        P(m) = rgb(k);
        I(rows, cols, k) = P;
    end
end

function I = block(I, u1, u2, v1, v2, rgb)
    rows = max(1, ceil(v1)) : min(size(I,1), floor(v2));
    cols = max(1, ceil(u1)) : min(size(I,2), floor(u2));
    for k = 1:3
        I(rows, cols, k) = rgb(k);
    end
end

function I = standing(cfg, I, p, rgb)
    % Yandan görünen silindir: gölgeli dikdörtgen ve üstünde ek yeri çizgisi
    r = cfg.partRadius;  h = cfg.partHeight;
    [u1, v1] = projectSide(cfg, [p(1) + r, p(2) - r, p(3) + h/2]);
    [u2, v2] = projectSide(cfg, [p(1) + r, p(2) + r, p(3) - h/2]);
    rows = max(1, ceil(v1)) : min(size(I,1), ceil(v2) - 1);
    cols = max(1, ceil(u1)) : min(size(I,2), floor(u2));
    if isempty(rows) || isempty(cols)
        return
    end
    s = sqrt(max(0.15, 1 - ((cols - (u1+u2)/2) / ((u2-u1)/2)).^2));
    s = repmat(s, numel(rows), 1);
    % Çizgi hep 3 satır: daha incesi panel küçültülürken kaybolabiliyor
    seam = rows < ceil(v1) + 3;
    s(seam, :) = 0.45 * s(seam, :);
    for k = 1:3
        I(rows, cols, k) = rgb(k) * s;
    end
end

function out = finish(cfg, I)
    % düzensiz aydınlatma + sensör gürültüsü
    light = linspace(single(0.92), single(1.06), size(I, 2));
    out = uint8(I .* light + cfg.camNoise * randn(size(I), 'single'));
end
