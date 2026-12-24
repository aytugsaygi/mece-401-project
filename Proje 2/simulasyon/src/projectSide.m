function [u, v] = projectSide(cfg, p)
%PROJECTSIDE  Dünya noktası -> yan kamera pikseli (u sütun, v satır).
%   Kamera robota doğru (-X yönünde) bakar: sağ = +Y, yukarı = +Z.
    c = cfg.camSide;
    k = c.f / (c.pos(1) - p(1));
    u = (c.size(2) + 1)/2 + k * (p(2) - c.pos(2));
    v = (c.size(1) + 1)/2 - k * (p(3) - c.pos(3));
end
