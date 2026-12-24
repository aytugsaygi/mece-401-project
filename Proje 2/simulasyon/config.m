function cfg = config()
%CONFIG  Simülasyonun tüm ayarları (uzunluklar mm, açılar radyan).

    % --- Rastgelelik ve başlangıç durumu -------------------------------
    cfg.seed     = [];          % [] : saatten üret,  sayı : tekrarlanabilir
    cfg.initialA = [];          % [] : rastgele,  örn. [1 0 1 0 1 1 0 0]
    cfg.initialB = [];          % [] : rastgele,  örn. [2 1]

    % --- Bitiş koşulları (proje metninden) -----------------------------
    cfg.maxTotalB = 7;          % Sektör B toplamı
    cfg.maxTower  = 5;          % tek bir kulenin yüksekliği
    cfg.maxA      = 6;          % Sektör A'daki parça sayısı

    % --- Silindirik parçalar -------------------------------------------
    cfg.partRadius = 15;
    cfg.partHeight = 30;

    % --- Sektör A: 2 x 4 = 8 yuvalı palet ------------------------------
    %   Numaralar yılan şeklinde ilerler (üst kameradan görünüş):
    %       8 7 6 5     uzak sıra
    %       1 2 3 4     robota yakın sıra
    ys = [250; 190; 130; 70];
    cfg.slotXY = [310*ones(4,1), ys; 370*ones(4,1), flipud(ys)];
    cfg.slotSpacing = 60;

    % --- Sektör B: iki kule --------------------------------------------
    cfg.towerXY = [340 -110; 340 -210];

    cfg.plateZ = 10;            % palet ve kule tabanının üst yüzeyi

    % --- Robot: Stäubli TX60 boyutları ---------------------------------
    cfg.robot.d1   = 375;       % taban - omuz yüksekliği
    cfg.robot.a2   = 290;       % üst kol
    cfg.robot.d3   = 20;        % omuz - dirsek yanal kaçıklığı
    cfg.robot.d4   = 310;       % ön kol
    cfg.robot.d6   = 70;        % bilek - flanş
    cfg.robot.tool = 120;       % flanş - tutucu ucu (TCP)
    cfg.robot.qMin = [-180 -127.5 -142.5 -270 -122.5 -270] * pi/180;
    cfg.robot.qMax = [ 180  127.5  142.5  270  133.5  270] * pi/180;

    % --- Hareket -------------------------------------------------------
    cfg.homeXYZ    = [300 0 330];
    cfg.safeZ      = 260;       % taşıma yüksekliği (TCP)
    cfg.graspUp    = 5;         % tutma noktası, parça merkezinin üstünde
    cfg.jointSpeed = 120*pi/180;% rad/s
    cfg.lineSpeed  = 300;       % mm/s
    cfg.gripTime   = 0.3;       % s
    cfg.gripOpen   = 22;        % parmak açıklığı (yarım)
    cfg.gripClosed = 15;
    cfg.dt         = 1/25;      % çizim adımı, s

    % --- Kameralar (iğne deliği modeli) --------------------------------
    % Üst kamera: palete yukarıdan bakar (konum ve sayı)
    cfg.camTop.pos  = [340 160 700];
    cfg.camTop.f    = 825;      % odak uzaklığı, piksel
    cfg.camTop.size = [220 340];% satır, sütun
    % Yan kamera: kulelere karşıdan bakar (kule yüksekliği)
    cfg.camSide.pos  = [1040 -160 85];
    cfg.camSide.f    = 770;
    cfg.camSide.size = [240 320];
    cfg.camNoise     = 6;       % sensör gürültüsü (0-255 ölçeğinde std)

    % --- Görselleştirme ------------------------------------------------
    cfg.simSpeed = 1;           % açılıştaki hız (pencereden 0.25x - 5x değişir)
    cfg.camEvery = 3;           % kamera görüntüsü kaç çizimde bir yenilensin
    cfg.realtime = true;        % false : beklemeden oynat (test için)
    cfg.onFrame  = [];          % test için: her adımda çağrılan fonksiyon
end
