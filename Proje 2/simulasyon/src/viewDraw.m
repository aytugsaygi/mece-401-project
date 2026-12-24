function viewDraw(cfg, view, world, q, grip)
%VIEWDRAW  Robotu, tutucuyu ve parçaları güncel konumlarına çizer.
    [~, T] = forwardKin(cfg, q);
    for i = 1:6
        set(view.T(i), 'Matrix', T{i});
    end
    side = [1 -1];
    for i = 1:2
        F = eye(4);
        F(2,4) = side(i) * grip;
        set(view.finger(i), 'Matrix', T{6} * F);
    end
    n = size(world.pos, 1);
    for i = 1:n
        M = eye(4);
        M(1:3, 4) = world.pos(i, :)';
        set(view.part(i), 'Matrix', M, 'Visible', 'on');
    end
    set(view.part(n+1:end), 'Visible', 'off');
end
