function robotaGonder(ip, port, A, B)
%ROBOTAGONDER  Başlangıç durumunu robota yollar: 'P' + 8 yuva + 2 kule + CR
%   Robot aynı 12 baytı geri yollarsa kabul edilmiştir.
    if numel(A) ~= 8 || any(A ~= 0 & A ~= 1) || numel(B) ~= 2 || any(B < 0 | B > 5 | B ~= round(B))
        error('Durum geçersiz: A sekiz tane 0/1, B iki tane 0-5 olmalı.');
    end
    mesaj = uint8(['P' char('0' + [A(:)' B(:)']) 13]);
    try
        c = tcpclient(ip, port, "Timeout", 10, "ConnectTimeout", 10);
    catch
        error(['Robota bağlanılamadı (%s:%d). Robotta program "Bilgisayar bekleniyor" yazmalı, ' ...
               'kablo takılı ve IP doğru olmalı.'], ip, port);
    end
    write(c, mesaj);
    yanit = read(c, 12, "uint8");
    if ~isequal(uint8(yanit(:)'), mesaj)
        error('Robot mesajı kabul etmedi. Yeniden deneyin.');
    end
end
