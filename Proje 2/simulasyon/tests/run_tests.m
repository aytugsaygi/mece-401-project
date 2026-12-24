function run_tests()
%RUN_TESTS  Penceresiz otomatik testler.

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(root, fullfile(root, 'src'));
    cfg = config();
    randomInt('seed', 12345);

    testRandom();
    testCamera(cfg);
    testSeams(cfg);
    testKinematics(cfg);
    testTermination(cfg);
    testLogic(cfg);
    testFullRuns(cfg);
    testLiveCamera(cfg);
    testStop(cfg);
    testEdgeCases(cfg);
    disp('ALL TESTS PASSED');
end

function testRandom()
    % Aralık, düzgün dağılım (ki-kare, p = 0.001) ve tekrarlanabilirlik
    crit = [0 10.83 13.82 16.27 18.47 20.52 22.46 24.32];   % serbestlik n-1
    for n = 1:8
        c = zeros(1, n);
        for i = 1:20000
            k = randomInt(n);
            c(k) = c(k) + 1;
        end
        chi = sum((c - 20000/n).^2) / (20000/n);
        assert(numel(c) == n && chi <= crit(n), 'randomInt(%d): chi2 = %.1f', n, chi);
    end
    randomInt('seed', 7);  a = arrayfun(@(i) randomInt(8), 1:50);
    randomInt('seed', 7);  b = arrayfun(@(i) randomInt(8), 1:50);
    assert(isequal(a, b));
    disp('ok  random integers');
end

function testCamera(cfg)
    % Palet: 256 durumun tamamı.  Kuleler: 36 yükseklik çiftinin tamamı.
    % Kamera biraz kaydırılır: yoksa yuva merkezleri tam piksel ortasına denk
    % gelir ve ölçüm hatası gerçek dışı biçimde sıfır çıkar.
    cfg.camTop.pos = cfg.camTop.pos + [1.3 -0.9 0];
    worst = 0;
    for code = 0:255
        A = bitand(floor(code ./ 2.^(0:7)), 1) == 1;
        B = [mod(code, 6), mod(floor(code/6), 6)];
        det = cameraDetect(cfg, cameraCapture(cfg, sceneParts(cfg, A, B), []));
        assert(isequal(det.A, A), 'palette %d misread', code);
        assert(isequal(det.B, B), 'towers [%d %d] misread', B(1), B(2));
        if any(A)
            e = det.posA - cfg.slotXY(det.slotA, :);
            worst = max(worst, max(sqrt(sum(e.^2, 2))));
        end
    end
    assert(worst < 1.5);
    assert(isequal(cfg.slotXY(4,2), cfg.slotXY(5,2)) && cfg.slotXY(5,1) > cfg.slotXY(4,1));  % 4'ün üstü 5
    fprintf('ok  camera: 256 palettes, 36 tower pairs, worst error %.2f mm\n', worst);
end

function testSeams(cfg)
    % Yan görüntüde her parçanın üst çizgisi aynı kalınlıkta görünmeli
    cfg.camNoise = 0;
    for n = 1:5
        img = cameraCapture(cfg, sceneParts(cfg, false(1, 8), [n n]), []);
        for t = 1:2
            [u, ~] = projectSide(cfg, [cfg.towerXY(t,1) + cfg.partRadius, cfg.towerXY(t,2), 0]);
            col = double(img.side(:, round(u), :));
            dark = (col(:,:,1) < 150) & (col(:,:,1) - col(:,:,3) > 50);
            d = diff([0; dark; 0]);
            len = find(d == -1) - find(d == 1);
            assert(numel(len) == n && all(len == 3), 'tower %d of %d: seam missing', t, n);
        end
    end
    disp('ok  seams: every particle boundary visible, 1-5 particles');
end

function testKinematics(cfg)
    % Ters -> ileri kinematik, tüm yuva ve kule noktalarında
    P = zeros(0, 3);
    for s = 1:8
        P = [P; slotCenter(cfg, s); cfg.slotXY(s,:) cfg.safeZ];
    end
    for t = 1:2
        for k = 1:5
            P = [P; towerCenter(cfg, t, k)];
        end
        P = [P; cfg.towerXY(t,:) cfg.safeZ];
    end
    P = [P; cfg.homeXYZ];
    for i = 1:size(P, 1)
        T = forwardKin(cfg, inverseKin(cfg, P(i,:)));
        assert(norm(T(1:3,4)' - P(i,:)) < 1e-9);
        assert(norm(T(1:3,1:3) - diag([-1 1 -1])) < 1e-9);  % tutucu dik aşağı
    end
    assert(throws(@() inverseKin(cfg, [900 0 100])));
    fprintf('ok  kinematics: %d targets\n', size(P, 1));
end

function testTermination(cfg)
    A = @(n) [true(1, n) false(1, 8 - n)];
    t = @(n, B) checkTermination(cfg, A(n), B);
    assert(~t(5, [4 2]));   % hiçbir sınıra ulaşılmadı
    assert(t(3, [4 3]));    % B toplamı 7
    assert(t(2, [5 0]));    % kule 1 = 5
    assert(t(2, [0 5]));    % kule 2 = 5
    assert(t(6, [1 1]));    % A = 6
    disp('ok  end conditions');
end

function testLogic(cfg)
    % Çok sayıda rastgele koşu (yalnız mantık)
    count = [0 0];  ends = [0 0 0];  steps = 0;  nRun = 2000;
    for r = 1:nRun
        [A, B] = initialScene(cfg);
        N = sum(A) + sum(B);
        for k = 1:100000
            [done, why] = checkTermination(cfg, A, B);
            if done
                break
            end
            m = selectMove(A, B);
            if m.process == 1
                assert(A(m.slot));
            else
                assert(~A(m.slot) && B(m.tower) > 0);
            end
            count(m.process) = count(m.process) + 1;
            [A, B] = applyMove(A, B, m);
            steps = steps + 1;
            assert(sum(A) + sum(B) == N && all(B >= 0) && all(B <= 5));
        end
        assert(done);
        ends = ends + [~isempty(strfind(why, 'Sector B')), ...
                       ~isempty(strfind(why, 'Tower')), ~isempty(strfind(why, 'Sector A'))];
    end
    assert(sum(ends) == nRun && all(ends > 0));
    fprintf('ok  logic: %d runs, mean %.1f steps, P1/P2 = %d/%d, ends B/tower/A = %d/%d/%d\n', ...
        nRun, steps/nRun, count(1), count(2), ends(1), ends(2), ends(3));
end

function testFullRuns(cfg)
    % Kamera + kinematik + taşıma ile tam koşular; sonda parçaların fiziksel
    % konumu programın bildiği durumla aynı olmalı. Yol boyunca taşınan parça
    % hiçbir parçaya girmemeli.
    cfg.onFrame = @(world, q, view) noOverlap(cfg, world, q);
    n = 0;
    for seed = 1:15
        cfg.seed = seed;
        [txt, r] = evalc_run(cfg); %#ok<ASGLU>
        n = n + numel(r.moves);
        checkWorld(cfg, r);
        assert(checkTermination(cfg, r.A, r.B));
    end
    fprintf('ok  full runs: 15 simulations, %d transfers, no collision\n', n);
end

function testLiveCamera(cfg)
    % Canlı görüntü: koşu boyunca, tutucu görüntüdeyken, kameranın saydığı
    % kuleler yerdeki gerçek parçalarla aynı olmalı. Taşınan parça sayılmaz.
    % Parça taşınmıyorken palet de aynen okunmalı.
    liveCheck('reset');
    cfg.onFrame = @(world, q, view) liveCheck(cfg, world, q);
    for seed = 1:4
        cfg.seed = seed;
        evalc_run(cfg);
    end
    n = liveCheck('count');
    assert(n(1) > 100 && n(2) > 100);
    fprintf('ok  live camera: %d tower readings, %d palette readings\n', n(1), n(2));
end

function testStop(cfg)
    % Durdurma isteği işlem ortasında gelirse o işlem tamamlanmalı
    cfg.seed = 3;
    cfg.initialA = [1 1 0 0 0 0 0 0];       % N = 4: kendiliğinden bitemez
    cfg.initialB = [1 1];
    cfg.onFrame = @(world, q, view) stopAt(250);
    stopAt('reset');
    [txt, r] = evalc_run(cfg);
    assert(strcmp(r.reason, 'STOP requested by operator'));
    assert(~isempty(strfind(txt, 'Too few particles')));
    assert(r.world.held == 0 && ~isempty(r.moves));
    checkWorld(cfg, r);
    fprintf('ok  stop: finished after %d complete processes\n', numel(r.moves));
end

function testEdgeCases(cfg)
    cfg.seed = 1;
    cfg.initialA = ones(1, 8);  cfg.initialB = [0 0];
    [~, r] = evalc_run(cfg);
    assert(isempty(r.moves) && ~isempty(strfind(r.reason, 'Sector A')));

    cfg.initialA = zeros(1, 8);  cfg.initialB = [0 0];
    [~, r] = evalc_run(cfg);
    assert(strcmp(r.reason, 'No particles in the scene'));

    m = selectMove(false(1, 8), [2 3]);     % boş palet: yalnız işlem 2
    assert(m.process == 2);
    m = selectMove([true false(1, 7)], [0 0]);  % boş kuleler: yalnız işlem 1
    assert(m.process == 1);

    cfg.initialA = [1 2 3];
    assert(throws(@() initialScene(cfg)));
    disp('ok  edge cases');
end

% ------------------------------------------------------------------------
function [txt, r] = evalc_run(cfg)
    r = [];
    txt = evalc('r = runSimulation(cfg);');
end

function stopAt(n)
    persistent i
    if ischar(n)
        i = 0;
        return
    end
    i = i + 1;
    if i == n
        stopFlag('set');
    end
end

function n = liveCheck(cfg, world, q)
    persistent i c
    n = c;
    if ischar(cfg)
        if strcmp(cfg, 'reset')
            i = 0;  c = [0 0];
        end
        return
    end
    i = i + 1;
    if mod(i, 4) ~= 0
        return
    end
    T = forwardKin(cfg, q);
    det = cameraDetect(cfg, cameraCapture(cfg, world.pos, [T(1:3,4)' cfg.gripOpen]));
    rest = world.pos;
    if world.held > 0
        me = rest(world.held, :);
        rest(world.held, :) = [];
    end
    for t = 1:2
        want = sum(sqrt(sum((rest(:,1:2) - repmat(cfg.towerXY(t,:), size(rest,1), 1)).^2, 2)) < 1);
        % Taşınan parça kuleye 3 mm'den yakınsa değmiş sayılabilir
        ok = det.B(t) == want;
        if ~ok && world.held > 0 && norm(me(1:2) - cfg.towerXY(t,:)) < 1
            gap = me(3) - cfg.partHeight/2 - (cfg.plateZ + want*cfg.partHeight);
            ok = det.B(t) == want + 1 && gap < 3;
        end
        assert(ok, 'tower %d: camera %d, real %d', t, det.B(t), want);
        c(1) = c(1) + 1;
    end
    if world.held == 0
        for s = 1:8
            want = any(sqrt(sum((rest(:,1:2) - repmat(cfg.slotXY(s,:), size(rest,1), 1)).^2, 2)) < 1);
            assert(det.A(s) == want, 'slot %d: camera %d, real %d', s, det.A(s), want);
            c(2) = c(2) + 1;
        end
    end
end

function checkWorld(cfg, r)
    want = sceneParts(cfg, r.A, r.B);
    assert(size(want, 1) == size(r.world.pos, 1));
    for i = 1:size(want, 1)
        d = r.world.pos - repmat(want(i,:), size(want, 1), 1);
        assert(sum(sqrt(sum(d.^2, 2)) < 1e-6) == 1);
    end
end

function noOverlap(cfg, world, q)
    g = cfg.robot;
    assert(all(q >= g.qMin) && all(q <= g.qMax));
    T = forwardKin(cfg, q);
    if world.held > 0
        others = world.pos;
        me = others(world.held, :);
        others(world.held, :) = [];
        d = others - repmat(me, size(others, 1), 1);
        hit = sqrt(sum(d(:,1:2).^2, 2)) < 2*cfg.partRadius - 1e-6 & ...
              abs(d(:,3)) < cfg.partHeight - 1e-6;
        assert(~any(hit), 'carried particle collides');
        assert(me(3) - cfg.partHeight/2 > cfg.plateZ - 1e-6);
    end
    assert(T(3,4) > cfg.plateZ);
    % Tutucu gövdesinin altı (TCP + 92 mm), yakınındaki parçalardan yukarıda
    d = world.pos(:,1:2) - repmat(T(1:2,4)', size(world.pos, 1), 1);
    near = sqrt(sum(d.^2, 2)) < 75;
    if any(near)
        assert(T(3,4) + g.tool - 28 > max(world.pos(near,3)) + cfg.partHeight/2);
    end
end

function tf = throws(f)
    tf = false;
    try
        f();
    catch
        tf = true;
    end
end
