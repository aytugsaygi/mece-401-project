function test_pc()
%TEST_PC  Kamera okumasını simülasyonun sanal görüntüleriyle dener (robot gerekmez).
    kok = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(kok, 'simulasyon'), fullfile(kok, 'simulasyon', 'src'));
    cfg = config();
    cek = @(A, B) cameraCapture(cfg, sceneParts(cfg, A, B), []);
    bos = cek(false(1,8), [0 0]);
    k.paletRef = bos.top;  k.kuleRef = bos.side;
    zTepe = cfg.plateZ + cfg.partHeight;
    ids = [1 4 5 8];
    for i = 1:4
        [u, v] = projectTop(cfg, [cfg.slotXY(ids(i),:) zTepe]);
        k.paletPts(i,:) = [u v] + [2 -2];                       % insan tıklaması kusursuz değildir
    end
    for t = 1:2
        x = cfg.towerXY(t,1) + cfg.partRadius;
        [u1, v1] = projectSide(cfg, [x cfg.towerXY(t,2) cfg.plateZ]);
        [~, v3]  = projectSide(cfg, [x cfg.towerXY(t,2) cfg.plateZ + 3*cfg.partHeight]);
        k.kuleTaban(t,:) = [u1 v1] + [-2 2];
        k.kuleAdim(t,:)  = ([u1 v3] - [u1 v1]) / 3;
    end
    for kod = 0:255
        A = bitand(floor(kod ./ 2.^(0:7)), 1);
        B = [mod(kod, 6), mod(floor(kod/6), 6)];
        im = cek(A == 1, B);
        isik = 0.75 + 0.5*mod(kod, 7)/6;                        % ışık %75 - %125 arası değişsin
        [a, b] = durumBul(k, uint8(double(im.top)*isik), uint8(double(im.side)*isik), 25);
        assert(isequal(a, A) && isequal(b, B), 'kod %d yanlış okundu', kod);
    end
    % eğik kamera: bilinen bir perspektifte 8 merkez
    H = [90 20 60; 8 75 40; 0.06 0.03 1];
    q = [0 0; 1 0; 2 0; 3 0; 3 1; 2 1; 1 1; 0 1];
    z = (H * [q ones(8,1)]')';  z = z(:,1:2) ./ z(:,3);
    assert(max(max(abs(yuvaMerkezleri(z([1 4 5 8],:)) - z))) < 1e-6);
    disp('ok  PC: 256 palet, 36 kule durumu, farklı ışık ve eğik kamera');
end
