function det = viewCameras(cfg, view, world, tool)
%VIEWCAMERAS  Canlı kamera panelleri: yeni görüntü al, algıla, etiketleri yenile.
%   Etiketler programın hafızasından değil, o anki görüntüden gelir.
    img = cameraCapture(cfg, world.pos, tool);
    det = cameraDetect(cfg, img);
    set(view.imgTop,  'CData', img.top);
    set(view.imgSide, 'CData', img.side);

    for s = 1:8
        i = find(det.slotA == s, 1);
        if isempty(i)
            set(view.mark(s), 'XData', NaN, 'YData', NaN);
            set(view.markText(s), 'Visible', 'off');
        else
            set(view.mark(s), 'XData', det.pixA(i,1), 'YData', det.pixA(i,2));
            set(view.markText(s), 'Position', [det.pixA(i,1), det.pixA(i,2) - 28, 0], 'Visible', 'on');
        end
    end
    for t = 1:2
        [u, v] = projectSide(cfg, [cfg.towerXY(t,1) + cfg.partRadius, cfg.towerXY(t,2), 0]);
        set(view.towerText(t), 'Position', [u, v + 13, 0], ...
            'String', sprintf('T%d: %d', t, det.B(t)));
    end
end
