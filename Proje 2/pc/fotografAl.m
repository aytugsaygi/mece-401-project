function img = fotografAl(kamNo, baslik)
%FOTOGRAFAL  Kameradan (Python + OpenCV) ya da dosyadan bir fotoğraf alır.
    secim = questdlg(baslik, 'Fotoğraf', 'Kamera', 'Dosyadan seç', 'İptal', 'Kamera');
    switch secim
        case 'Kamera'
            dosya = [tempname '.png'];
            temizle = onCleanup(@() silVarsa(dosya));
            py = ['import cv2,sys; c=cv2.VideoCapture(int(sys.argv[1])); ' ...
                'assert c.isOpened(), ''kamera acilamadi''; [c.read() for _ in range(15)]; ' ...
                'ok,f=c.read(); c.release(); assert ok, ''goruntu alinamadi''; ' ...
                'cv2.imencode(''.png'',f)[1].tofile(sys.argv[2])'];
            [kod, mesaj] = system(sprintf('python -c "%s" %d "%s"', py, kamNo, dosya));
            if kod ~= 0 || ~isfile(dosya)
                error('Kamera çalışmadı. "Dosyadan seç" kullanın. Ayrıntı: %s', strtrim(mesaj));
            end
            img = imread(dosya);
        case 'Dosyadan seç'
            [f, d] = uigetfile({'*.png;*.jpg;*.jpeg;*.bmp', 'Resimler'}, baslik);
            if isequal(f, 0), error('Fotoğraf seçilmedi.'); end
            img = imread(fullfile(d, f));
        otherwise
            error('İptal edildi.');
    end
    if size(img, 3) == 1, img = repmat(img, 1, 1, 3); end
end

function silVarsa(d)
    if isfile(d), delete(d); end
end
