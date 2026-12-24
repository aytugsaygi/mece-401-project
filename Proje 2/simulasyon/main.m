function main(seed)
%MAIN  MECE 401 - Laboratuvar Projesi 2: rastgele al-yerleştir simülasyonu.
%
%   main          pencereyi rastgele bir başlangıç durumu ile açar
%   main(6)       aynı tohum (seed) ile aynı simülasyonu tekrar üretir
%
%   START      programı başlatır
%   STOP       (veya S / ESC tuşu) o anki işlemi bitirip programı durdurur
%   NEW SCENE  yeni rastgele başlangıç durumu kurar
%   Hız kaydırıcısı robot hareket ederken de değiştirilebilir.

    here = fileparts(mfilename('fullpath'));
    addpath(here, fullfile(here, 'src'));

    cfg = config();
    if nargin >= 1
        cfg.seed = seed;
    end
    runApp(cfg);
end
