function received = robotaHarf(ip, port, letter)
%ROBOTAHARF  Harfi robota yollar: harf + CR. Robot aynısını geri yollarsa tamamdır.
%   Kamerasız deneme:  robotaHarf(ayarlar().robotIP, 5000, 'A')
    if ~any(strcmp(letter, {'A', 'B'})), error('Harf A veya B olmalı.'); end
    tx = uint8([letter 13]);
    try
        c = tcpclient(ip, port, "Timeout", 10, "ConnectTimeout", 10);
    catch
        error('Robota bağlanılamadı (%s:%d). Kumandada F1 ile "harf bekleniyor" ekranını açın.', ip, port);
    end
    write(c, tx);
    rx = read(c, 2, "uint8");
    if ~isequal(uint8(rx(:)'), tx), error('Robot harfi kabul etmedi.'); end
    received = char(rx(1));
end
