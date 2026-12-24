function kameraGonder()
%KAMERAGONDER  Fotoğraf çek -> yuvaları ve kuleleri oku -> onayla -> robota yolla.
%   Önce bir kez kalibrasyon.m çalıştırılmış olmalı.
    a = ayarlar();
    dosya = fullfile(fileparts(mfilename('fullpath')), 'kalibrasyon.mat');
    if ~isfile(dosya), error('Önce "kalibrasyon" komutunu çalıştırın.'); end
    k = load(dosya);
    palet = fotografAl(a.paletKam, 'Başlangıç durumu: palet fotoğrafı');
    if a.paletKam == a.kuleKam
        kule = palet;
    else
        kule = fotografAl(a.kuleKam, 'Başlangıç durumu: kule fotoğrafı');
    end
    [A, B, s] = durumBul(k, palet, kule, a.esik);

    f = figure('Name', 'Algılanan durum', 'NumberTitle', 'off');
    image(palet); axis image off; hold on;
    t = linspace(0, 2*pi, 40);
    for i = 1:8
        renk = [1 0 0];  if A(i), renk = [0 1 0]; end
        plot(s.merkez(i,1) + 1.6*s.yaricap*cos(t), s.merkez(i,2) + 1.6*s.yaricap*sin(t), 'Color', renk, 'LineWidth', 2);
        text(s.merkez(i,1), s.merkez(i,2), num2str(i), 'Color', renk, 'FontWeight', 'bold', 'FontSize', 14, ...
            'HorizontalAlignment', 'center');
    end
    title(sprintf('Yeşil = dolu.   Kule 1 = %d,  Kule 2 = %d', B));

    % Robot yanlış bilgiyle çalışmasın: insan onayı ve düzeltme
    c = inputdlg({'Yuvalar 1-8 (1 = dolu, 0 = boş)', 'Kule 1 ve Kule 2'}, 'Doğru mu? Yanlışsa düzelt', ...
        [1 45], {sprintf('%d', A), sprintf('%d %d', B)});
    if isempty(c), disp('Gönderilmedi.'); return, end
    A = strtrim(c{1}) - '0';
    B = sscanf(c{2}, '%d')';
    robotaGonder(a.robotIP, a.port, A, B);
    fprintf('Robot kabul etti: yuvalar [%s], kuleler [%d %d]\n', sprintf('%d', A), B);
    if isgraphics(f), close(f); end
end
