function a = ayarlar()
%AYARLAR  Laboratuvarda değiştirilecek tek dosya.
    a.robotIP = "192.168.0.254";    % kumanda: Control panel > Controller > IP
    a.port    = 5000;               % robottaki MECE401 soketiyle aynı olmalı
    a.kamera  = 0;                  % 0 = dizüstünün kamerası, 1 = USB kamera
end
