function q = inverseKin(cfg, p)
%INVERSEKIN  Analitik ters kinematik: TCP p = [x y z], tutucu dik aşağı.
%   Dirsek yukarı çözümü. Ulaşılamayan hedefte hata verir.

    g = cfg.robot;
    z = p(3) + g.tool + g.d6 - g.d1;        % bilek merkezi, omza göre
    r2 = p(1)^2 + p(2)^2 - g.d3^2;
    if r2 <= 0
        error('Target is too close to the robot axis.');
    end
    r = sqrt(r2);

    c3 = (r^2 + z^2 - g.a2^2 - g.d4^2) / (2*g.a2*g.d4);
    if abs(c3) > 1
        error('Target [%.0f %.0f %.0f] is out of reach.', p(1), p(2), p(3));
    end
    q3 = acos(c3);
    q1 = atan2(p(2), p(1)) - atan2(g.d3, r);
    q2 = atan2(r, z) - atan2(g.d4*sin(q3), g.a2 + g.d4*cos(q3));
    % Tutucunun dik aşağı bakması için q2 + q3 + q5 = 180 derece,
    % parmakların hep aynı yöne bakması için q6 = q1.
    q = [q1, q2, q3, 0, pi - (q2 + q3), q1];

    if any(q < g.qMin) || any(q > g.qMax)
        error('Joint limit violated at [%.0f %.0f %.0f].', p(1), p(2), p(3));
    end
end
