function plan = planTransfer(cfg, q0, pick, place)
%PLANTRANSFER  Bir al-yerleştir işleminin hareket planı.
%   q0 : başlangıç eklem açıları;  pick, place : parça merkezleri [x y z]
%   plan(i): .q (adımlar x 6), .grip (parmak açıklığı), .event, .label
%   VAL3 karşılığı: movej(appro) - movel - close - movel - movej - movel - open - movel

    up = [0 0 cfg.graspUp];
    pickT  = pick + up;
    placeT = place + up;
    pickA  = [pick(1:2)  cfg.safeZ];        % yaklaşma noktaları
    placeA = [place(1:2) cfg.safeZ];
    o = cfg.gripOpen;  c = cfg.gripClosed;

    qPickA  = inverseKin(cfg, pickA);
    qPick   = inverseKin(cfg, pickT);
    qPlaceA = inverseKin(cfg, placeA);
    qPlace  = inverseKin(cfg, placeT);

    plan = struct('q', {}, 'grip', {}, 'event', {}, 'label', {});
    plan = add(plan, moveJ(cfg, q0, qPickA),      [o o], '',       'Moving above pick point');
    plan = add(plan, moveL(cfg, pickA, pickT),    [o o], '',       'Descending to particle');
    plan = add(plan, dwell(cfg, qPick),           [o c], 'attach', 'Closing gripper');
    plan = add(plan, moveL(cfg, pickT, pickA),    [c c], '',       'Lifting particle');
    plan = add(plan, moveJ(cfg, qPickA, qPlaceA), [c c], '',       'Carrying particle');
    plan = add(plan, moveL(cfg, placeA, placeT),  [c c], '',       'Lowering particle');
    plan = add(plan, dwell(cfg, qPlace),          [c o], 'detach', 'Opening gripper');
    plan = add(plan, moveL(cfg, placeT, placeA),  [o o], '',       'Retracting');
end

function plan = add(plan, q, grip, event, label)
    plan(end+1) = struct('q', q, 'grip', linspace(grip(1), grip(2), size(q,1))', ...
                         'event', event, 'label', label);
end

function Q = dwell(cfg, q)
    Q = repmat(q, max(2, ceil(cfg.gripTime / cfg.dt)), 1);
end

function Q = moveL(cfg, p0, p1)             % kartezyen doğrusal hareket
    s = quinticSteps(cfg, norm(p1 - p0) / cfg.lineSpeed);
    Q = zeros(numel(s), 6);
    for i = 1:numel(s)
        Q(i,:) = inverseKin(cfg, p0 + s(i)*(p1 - p0));
    end
end
