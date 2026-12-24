function [u, v] = projectTop(cfg, p)
%PROJECTTOP  Dünya noktası -> üst kamera pikseli (u sütun, v satır).
%   Görüntüde yukarı = +X, sol = +Y.
    c = cfg.camTop;
    k = c.f / (c.pos(3) - p(3));
    u = (c.size(2) + 1)/2 - k * (p(2) - c.pos(2));
    v = (c.size(1) + 1)/2 - k * (p(1) - c.pos(1));
end
