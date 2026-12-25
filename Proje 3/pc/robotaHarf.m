function received = robotaHarf(ip, port, letter)
%ROBOTAHARF  Harfi robota yollar: harf + CR. Robot aynısını geri yollarsa tamamdır.
%   ip, port : robotun adresi ve MECE401 soketinin portu
%   letter   : 'A' ya da 'B'
%   Kamerasız deneme:  robotaHarf(ayarlar().robotIP, 5000, 'A')

    % A ya da B değilse hiç yollama
    if ~any(strcmp(letter, {'A', 'B'})), error('Harf A veya B olmalı.'); end

    % Yollanacak 2 bayt: harfin ASCII kodu (A = 65, B = 66) ve 13 (CR, mesaj bitti)
    tx = uint8([letter 13]);

    % Robota bağlan. Robot sunucu (server), bilgisayar istemcidir (client)
    try
        c = tcpclient(ip, port, "Timeout", 10, "ConnectTimeout", 10);
    catch
        error('Robota bağlanılamadı (%s:%d). Kumandada F1 ile "harf bekleniyor" ekranını açın.', ip, port);
    end

    % Yolla. Robotta bu baytları readLetter programındaki sioGet okur
    write(c, tx);

    % Robotun yanıtını oku (robotta sioSet yollar): kabul ettiyse aynı 2 bayt gelir
    rx = read(c, 2, "uint8");
    if ~isequal(uint8(rx(:)'), tx), error('Robot harfi kabul etmedi.'); end

    % Robotun kabul ettiği harf
    received = char(rx(1));
end
