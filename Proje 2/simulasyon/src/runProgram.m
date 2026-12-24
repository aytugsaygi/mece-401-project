function result = runProgram(cfg, world, q, view)
%RUNPROGRAM  Robot programı: kamera -> rastgele işlem döngüsü -> bitiş.
%   world : fiziksel sahne,  q : eklem açıları,  view : pencere ([] : penceresiz)
%   result.end : 'condition', 'stop', 'empty' veya 'closed'

    % 1) Başlangıç durumu kamera ile algılanır
    det = cameraDetect(cfg, cameraCapture(cfg, world.pos, []));
    A = det.A;  B = det.B;
    result.initialA = A;
    result.initialB = B;
    say(view, sprintf('Camera: A slots = [%s], towers = [%d %d]', ...
        strtrim(sprintf('%d ', find(A))), B(1), B(2)));
    if sum(A) + sum(B) < min([cfg.maxTower, cfg.maxA, cfg.maxTotalB])
        say(view, 'Too few particles for any end condition: use STOP.');
    end

    % 2) Ana döngü
    moves = struct('process', {}, 'slot', {}, 'tower', {});
    while true
        viewCounts(cfg, view, A, B, moves);
        [done, reason] = checkTermination(cfg, A, B);
        if done
            result.end = 'condition';
            break
        end
        if stopFlag('get')
            result.end = 'stop';
            reason = 'STOP requested by operator';
            break
        end
        if sum(A) + sum(B) == 0
            result.end = 'empty';
            reason = 'No particles in the scene';
            break
        end

        move = selectMove(A, B);
        if move.process == 1
            pick  = slotCenter(cfg, move.slot);
            place = towerCenter(cfg, move.tower, B(move.tower) + 1);
            say(view, sprintf('%d) Process 1: slot %d -> tower %d', ...
                numel(moves) + 1, move.slot, move.tower));
        else
            pick  = towerCenter(cfg, move.tower, B(move.tower));
            place = slotCenter(cfg, move.slot);
            say(view, sprintf('%d) Process 2: tower %d -> slot %d', ...
                numel(moves) + 1, move.tower, move.slot));
        end

        plan = planTransfer(cfg, q, pick, place);
        [world, q, ok] = playPlan(cfg, plan, world, view);
        if ~ok
            result.end = 'closed';
            reason = 'Window closed';
            break
        end
        [A, B] = applyMove(A, B, move);
        moves(end+1) = move; %#ok<AGROW>
    end

    % 3) Bitiş: sonuç yazılır, robot başlangıç konumuna döner
    say(view, ['FINISHED: ' reason]);
    if ~isempty(view) && ishghandle(view.fig)
        Q = moveJ(cfg, q, inverseKin(cfg, cfg.homeXYZ));
        home = struct('q', Q, 'grip', cfg.gripOpen*ones(size(Q,1), 1), ...
                      'event', '', 'label', 'Returning home');
        [world, q] = playPlan(cfg, home, world, view);
    end

    result.moves  = moves;
    result.reason = reason;
    result.A = A;
    result.B = B;
    result.world = world;
    result.q = q;
end

function say(view, msg)
    fprintf('%s\n', msg);
    viewLog(view, msg);
end
