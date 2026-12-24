function Q = moveJ(cfg, q0, q1)
%MOVEJ  Eklem uzayında hareket (VAL3 movej karşılığı), adımlar x 6.
    s = quinticSteps(cfg, max(abs(q1 - q0)) / cfg.jointSpeed);
    Q = repmat(q0, numel(s), 1) + s * (q1 - q0);
end
