function [world, q, ok] = playPlan(cfg, plan, world, view)
%PLAYPLAN  Planı adım adım yürütür; parçaları fiziksel olarak taşır ve çizer.
%   Hız kaydırıcısı her adımda okunur. Bilgisayar yetişemezse hareket
%   yavaşlamaz, yalnızca bazı ara kareler çizilmez (hesap hep yapılır).
%   ok = false : pencere kapatıldı, yürütme yarıda kaldı.

    ok = true;
    q = plan(1).q(1, :);
    clk = tic;
    due = 0;                                % sıradaki adımın olması gereken an
    drawn = 0;
    for i = 1:numel(plan)
        seg = plan(i);
        viewStatus(view, seg.label);
        n = size(seg.q, 1);
        for k = 1:n
            q = seg.q(k, :);
            T = forwardKin(cfg, q);
            if world.held > 0               % tutulan parça TCP ile gider
                world.pos(world.held, :) = T(1:3,4)' - [0 0 cfg.graspUp];
            end
            if ~isempty(cfg.onFrame)
                cfg.onFrame(world, q, view);
            end
            if isempty(view)
                continue
            end

            if ~ishghandle(view.fig)
                ok = false;
                return
            end
            due = due + cfg.dt / getappdata(view.fig, 'speed');
            if cfg.realtime && toc(clk) - due > cfg.dt && k < n
                continue                    % geride kalındı: bu kareyi çizme
            end
            viewDraw(cfg, view, world, q, seg.grip(k));
            drawn = drawn + 1;
            if mod(drawn, cfg.camEvery) == 1 || k == n
                viewCameras(cfg, view, world, [T(1:3,4)' seg.grip(k)]);
            end
            drawnow;                        % buton/tuş olayları burada işlenir
            if cfg.realtime
                rest = due - toc(clk);
                if rest > 0
                    pause(rest);
                elseif rest < -0.25
                    due = toc(clk);         % uzun takılmadan sonra hızlanıp yetişme
                end
            end
        end

        switch seg.event
            case 'attach'                   % TCP'deki parçayı gerçekten bul
                c = T(1:3,4)' - [0 0 cfg.graspUp];
                d = sqrt(sum((world.pos - repmat(c, size(world.pos,1), 1)).^2, 2));
                [dmin, id] = min(d);
                if isempty(dmin) || dmin > 2
                    error('Gripper closed on nothing: camera and scene disagree.');
                end
                world.held = id;
            case 'detach'
                world.held = 0;
        end
    end
end
