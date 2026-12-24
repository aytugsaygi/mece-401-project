function a = ayarlar()
%AYARLAR  Laboratuvarda değiştirilecek tek dosya.
    a.robotIP   = "192.168.0.254";  % kumanda: Control panel > Controller > IP
    a.port      = 5000;             % robottaki MECE401 soketiyle aynı olmalı
    a.paletKam  = 0;                % palete bakan kameranın numarası
    a.kuleKam   = 0;                % kulelere bakan kamera (aynıysa aynı numara)
    a.kalibParca = 3;               % kalibrasyonda her kuleye konan parça sayısı
    a.esik      = 25;               % renk farkı eşiği (0-255)
end
