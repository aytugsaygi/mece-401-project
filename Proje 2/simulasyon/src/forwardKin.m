function [Ttcp, T] = forwardKin(cfg, q)
%FORWARDKIN  İleri kinematik. q = [q1..q6] rad, q = 0 : kol dik yukarı.
%   Ttcp : tutucu ucunun 4x4 dönüşümü,  T{i} : i. eklemden sonraki çerçeve
    g = cfg.robot;
    T = cell(1, 6);
    T{1} = trans(0, 0, g.d1) * rotZ(q(1));
    T{2} = T{1} * rotY(q(2));
    T{3} = T{2} * trans(0, g.d3, g.a2) * rotY(q(3));
    T{4} = T{3} * rotZ(q(4));
    T{5} = T{4} * trans(0, 0, g.d4) * rotY(q(5));
    T{6} = T{5} * rotZ(q(6));
    Ttcp = T{6} * trans(0, 0, g.d6 + g.tool);
end

function T = trans(x, y, z)
    T = [1 0 0 x; 0 1 0 y; 0 0 1 z; 0 0 0 1];
end

function T = rotY(a)
    T = [cos(a) 0 sin(a) 0; 0 1 0 0; -sin(a) 0 cos(a) 0; 0 0 0 1];
end

function T = rotZ(a)
    T = [cos(a) -sin(a) 0 0; sin(a) cos(a) 0 0; 0 0 1 0; 0 0 0 1];
end
