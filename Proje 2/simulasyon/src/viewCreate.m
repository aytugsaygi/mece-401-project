function view = viewCreate(cfg)
%VIEWCREATE  Pencereyi, 3B sahneyi, kamera panellerini ve kontrolleri kurar.
%   Yalnızca görünüm; butonların işlevi runApp.m içinde bağlanır.

    c = viewTheme();
    scr = get(0, 'ScreenSize');
    w = min(1400, 0.94*scr(3));  h = min(820, 0.84*scr(4));
    fig = uifigure('Name', 'MECE 401 - Project 2: Random Pick and Place', 'Color', c.bg, ...
        'Position', [(scr(3) - w)/2, (scr(4) - h)/2, w, h], 'AutoResizeChildren', 'off');
    view.fig = fig;

    root = grid(fig, {54, '1x'}, {'1x', 470}, c.bg);
    root.Padding = [16 14 16 10];
    root.RowSpacing = 10;  root.ColumnSpacing = 14;

    % ---------- başlık ----------
    head = grid(root, {'1x'}, {'1x', 22, 130}, c.bg);
    place(head, 1, [1 2]);
    tg = grid(head, {'1x', 20}, {'1x'}, c.bg);
    tg.RowSpacing = 0;
    label(tg, 'Random Pick and Place Cell', 20, c.text, 'bold');
    label(tg, 'MECE 401  -  Laboratory Project 2', 12, c.muted, 'normal');
    view.lamp = uilamp(head);
    view.state = label(head, '', 14, c.text, 'bold');

    % ---------- sol: 3B sahne ----------
    left = card(root, {'1x', 34}, {'1x'}, c);
    place(left.Parent, 2, 1);
    view.ax = scene3d(left, cfg, c);
    view.status = label(left, '', 14, c.text, 'normal');
    view = robotAndParts(view, cfg);

    % ---------- sağ sütun ----------
    right = grid(root, {'1.8x', 128, '1x', 150}, {'1x'}, c.bg);
    place(right, 2, 2);
    right.RowSpacing = 12;

    % kameralar
    cams = card(right, {18, 16, '1x'}, {'1x', '1x'}, c);
    cams.RowSpacing = 2;
    place(label(cams, 'SECTOR A', 13, c.teal, 'bold'), 1, 1);
    place(label(cams, 'SECTOR B', 13, c.orange, 'bold'), 1, 2);
    place(label(cams, 'Top camera, live', 11, c.muted, 'normal'), 2, 1);
    place(label(cams, 'Side camera, live', 11, c.muted, 'normal'), 2, 2);
    [a1, view.imgTop]  = cameraAxes(cams, cfg.camTop.size, c);
    [a2, view.imgSide] = cameraAxes(cams, cfg.camSide.size, c);
    place(a1.Parent, 3, 1);
    place(a2.Parent, 3, 2);
    for i = 1:8
        view.mark(i) = plot(a1, NaN, NaN, 'k+', 'MarkerSize', 8, 'LineWidth', 1.5);
        view.markText(i) = text(a1, 0, 0, sprintf('%d', i), 'Color', [1 1 1], 'FontSize', 11, ...
            'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Visible', 'off');
    end
    for t = 1:2
        view.towerText(t) = text(a2, 0, 0, '', 'Color', [1 1 1], 'FontSize', 11, ...
            'FontWeight', 'bold', 'HorizontalAlignment', 'center');
    end

    % bitiş koşulları
    cond = card(right, {18, '1x', 18}, {'1x'}, c);
    cond.RowSpacing = 4;
    label(cond, 'End conditions', 13, c.text, 'bold');
    view = meters(view, cond, cfg, c);
    view.counts = label(cond, '', 12, c.muted, 'normal');

    % günlük
    lg = card(right, {18, '1x'}, {'1x'}, c);
    lg.RowSpacing = 4;
    label(lg, 'Process log (newest first)', 13, c.text, 'bold');
    view.log = uitextarea(lg, 'Editable', 'off', 'BackgroundColor', c.card, ...
        'FontColor', c.text, 'FontSize', 13, 'Value', {''});

    % kontroller
    ctl = card(right, {22, 42, '1x'}, {'1x', '1x', '1x'}, c);
    ctl.RowSpacing = 8;
    sp = grid(ctl, {'1x'}, {'1x', 70}, c.card);
    place(sp, 1, [1 3]);
    label(sp, 'Machine speed', 13, c.text, 'bold');
    view.speedText = label(sp, '', 15, c.amber, 'bold');
    view.speedText.HorizontalAlignment = 'right';
    lim = [0.25 5];
    view.speed = uislider(ctl, 'Limits', lim, 'Value', min(lim(2), max(lim(1), cfg.simSpeed)), ...
        'MajorTicks', [0.25 1 2 3 4 5], 'MajorTickLabels', {'0.25x','1x','2x','3x','4x','5x'}, ...
        'MinorTicks', [], 'FontColor', c.muted);
    place(view.speed, 2, [1 3]);
    view.start = button(ctl, 'START', c.green);
    view.stop  = button(ctl, 'STOP', c.red);
    view.new   = button(ctl, 'NEW SCENE', c.line);
    place(view.start, 3, 1);
    place(view.stop, 3, 2);
    place(view.new, 3, 3);
    view.stop.Tooltip = 'Key: S or Esc. Stops after the current process.';
end

% ======================= yerleşim yardımcıları =========================
function g = grid(parent, rows, cols, color)
    g = uigridlayout(parent, [numel(rows) numel(cols)], 'RowHeight', rows, ...
        'ColumnWidth', cols, 'Padding', [0 0 0 0], 'BackgroundColor', color);
end

function g = card(parent, rows, cols, c)
    p = uipanel(parent, 'BackgroundColor', c.card, 'BorderColor', c.line);
    g = grid(p, rows, cols, c.card);
    g.Padding = [14 10 14 10];
end

function place(h, row, col)
    h.Layout.Row = row;
    h.Layout.Column = col;
end

function h = label(parent, str, sz, color, weight)
    h = uilabel(parent, 'Text', str, 'FontSize', sz, 'FontColor', color, 'FontWeight', weight);
end

function h = button(parent, str, color)
    h = uibutton(parent, 'Text', str, 'FontSize', 16, 'FontWeight', 'bold', ...
        'BackgroundColor', color, 'FontColor', [1 1 1]);
end

function [ax, im] = cameraAxes(parent, sz, c)
    ax = plainAxes(parent, c);
    im = image(ax, 'CData', zeros([sz 3], 'uint8'));
    set(ax, 'XLim', [0.5 sz(2) + 0.5], 'YLim', [0.5 sz(1) + 0.5], 'YDir', 'reverse', ...
        'DataAspectRatio', [1 1 1]);
end

function ax = plainAxes(parent, c)
    % Panel içinde [0 0 1 1]: eksen, ayrılan alanın tamamını kullanır
    p = uipanel(parent, 'BorderType', 'none', 'BackgroundColor', c.card, 'AutoResizeChildren', 'off');
    ax = axes('Parent', p, 'Units', 'normalized', 'Position', [0 0 1 1], ...
        'Color', c.card, 'Visible', 'off');
    ax.Toolbar.Visible = 'off';
    disableDefaultInteractivity(ax);
    hold(ax, 'on');
end

function view = meters(view, parent, cfg, c)
    % Her koşul için hücreli gösterge: dolan hücre = mevcut sayı
    ax = plainAxes(parent, c);
    set(ax, 'XLim', [0 10], 'YLim', [0 3]);
    names = {'Sector A total', 'Sector B total', 'Tallest tower'};
    limits = [cfg.maxA, cfg.maxTotalB, cfg.maxTower];
    for i = 1:3
        y = 3 - i;
        text(ax, 0, y + 0.5, names{i}, 'Color', c.text, 'FontSize', 12);
        n = limits(i);
        wCell = 5.9 / n;
        for k = 1:n
            x = 3 + (k - 1)*wCell;
            view.cell{i}(k) = patch(ax, x + [0 1 1 0]*(wCell - 0.1), y + [0.25 0.25 0.75 0.75], ...
                c.off, 'EdgeColor', 'none');
        end
        view.cellText(i) = text(ax, 10, y + 0.5, '', 'Color', c.text, 'FontSize', 13, ...
            'FontWeight', 'bold', 'HorizontalAlignment', 'right');
    end
end

% ============================ 3B sahne =================================
function ax = scene3d(parent, cfg, c)
    ax = plainAxes(parent, c);
    set(ax, 'XLim', [-130 580], 'YLim', [-300 320], 'ZLim', [-12 720], ...
        'DataAspectRatio', [1 1 1], 'View', [116 30], 'Clipping', 'off');
    plate = [0.22 0.25 0.30];
    drawBox(ax, [-130 580], [-300 320], [-12 0], [0.66 0.69 0.73]);      % masa
    lo = min(cfg.slotXY) - [44 32];  hi = max(cfg.slotXY) + [44 32];
    drawBox(ax, [lo(1) hi(1)], [lo(2) hi(2)], [0 cfg.plateZ], plate);
    a = linspace(0, 2*pi, 33)';
    for i = 1:8
        p = cfg.slotXY(i,:);
        patch('Parent', ax, 'Faces', 1:33, 'FaceColor', [0.08 0.09 0.11], 'EdgeColor', 'none', ...
            'Vertices', [p(1) + 17*cos(a), p(2) + 17*sin(a), (cfg.plateZ + 0.6)*ones(33,1)]);
        text(ax, p(1) + 25*sign(p(1) - 340), p(2), cfg.plateZ + 9, sprintf('%d', i), ...
            'Color', [1 1 1], 'FontSize', 10, 'HorizontalAlignment', 'center');
    end
    for t = 1:2
        p = cfg.towerXY(t,:);
        drawBox(ax, p(1) + [-32 32], p(2) + [-32 32], [0 cfg.plateZ], plate);
        text(ax, p(1) + 102, p(2), 24, sprintf('T%d', t), 'Color', c.bg, ...
            'FontSize', 14, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
    end
    sectorName(ax, [540 mean([lo(2) hi(2)])], 'SECTOR A');
    sectorName(ax, [540 mean(cfg.towerXY(:,2))], 'SECTOR B');
    light('Parent', ax, 'Position', [600 -300 1200], 'Style', 'infinite');
    light('Parent', ax, 'Position', [300 900 500], 'Style', 'infinite', 'Color', [0.35 0.35 0.38]);
    set(ax, 'CameraTarget', [225 10 300], 'CameraViewAngle', 9.6);
end

function sectorName(ax, xy, str)
    text(ax, xy(1), xy(2), 26, str, 'Color', viewTheme().bg, 'FontSize', 17, ...
        'FontWeight', 'bold', 'HorizontalAlignment', 'center');
end

function view = robotAndParts(view, cfg)
    ax = view.ax;
    g = cfg.robot;
    body = [0.93 0.72 0.16];  dark = [0.27 0.29 0.32];  steel = [0.74 0.76 0.79];
    drawCyl(ax, 'z', 95, 95, 0, 30, [0 0], dark);
    drawCyl(ax, 'z', 82, 72, 30, g.d1 - 70, [0 0], body);
    for i = 1:6
        view.T(i) = hgtransform('Parent', ax);
    end
    drawCyl(view.T(1), 'z', 74, 74, -70, 0, [0 0], body);
    drawCyl(view.T(1), 'y', 70, 70, -75, 70, [0 0], body);
    drawCyl(view.T(2), 'y', 58, 58, 72, 140, [0 0], dark);
    drawBox(view.T(2), [-46 46], [78 136], [0 g.a2], body);
    drawCyl(view.T(2), 'y', 52, 52, 72, 140, [0 g.a2], dark);
    drawCyl(view.T(3), 'y', 50, 50, -58, 52, [0 0], body);
    drawCyl(view.T(4), 'z', 47, 36, 0, g.d4 - 25, [0 0], body);
    drawCyl(view.T(5), 'y', 34, 34, -40, 40, [0 0], dark);
    drawCyl(view.T(5), 'z', 27, 24, 0, g.d6 - 8, [0 0], body);
    drawCyl(view.T(6), 'z', 30, 30, g.d6 - 8, g.d6, [0 0], steel);
    drawBox(view.T(6), [-16 16], [-36 36], [g.d6 g.d6 + 28], dark);
    tip = g.d6 + g.tool + 8;
    view.finger(1) = hgtransform('Parent', ax);
    view.finger(2) = hgtransform('Parent', ax);
    drawBox(view.finger(1), [-8 8], [0 6],  [g.d6 + 28 tip], steel);
    drawBox(view.finger(2), [-8 8], [-6 0], [g.d6 + 28 tip], steel);

    for i = 1:(8 + 2*cfg.maxTower)          % en kalabalık sahneye yetecek parça
        view.part(i) = hgtransform('Parent', ax, 'Visible', 'off');
        drawCyl(view.part(i), 'z', cfg.partRadius, cfg.partRadius, ...
            -cfg.partHeight/2, cfg.partHeight/2, [0 0], [0.91 0.45 0.13]);
    end
end

function drawBox(parent, x, y, z, color)
    V = [x([1 2 2 1 1 2 2 1])', y([1 1 2 2 1 1 2 2])', z([1 1 1 1 2 2 2 2])'];
    F = [4 3 2 1; 5 6 7 8; 1 2 6 5; 2 3 7 6; 3 4 8 7; 4 1 5 8];
    patch('Parent', parent, 'Vertices', V, 'Faces', F, 'FaceColor', color, ...
        'EdgeColor', 'none', 'FaceLighting', 'flat', 'AmbientStrength', 0.5, ...
        'DiffuseStrength', 0.6, 'SpecularStrength', 0.1);
end

function drawCyl(parent, axisName, r0, r1, a, b, c, color)
    % axisName ekseni boyunca a..b arası silindir/koni; c diğer iki eksende merkez
    n = 28;
    t = 2*pi*(0:n-1)'/n;
    V = [c(1) + r0*cos(t), c(2) + r0*sin(t), a*ones(n,1); ...
         c(1) + r1*cos(t), c(2) + r1*sin(t), b*ones(n,1)];
    if strcmp(axisName, 'y')
        V = [V(:,1), V(:,3), V(:,2)];
    end
    i = (1:n)';  j = [2:n 1]';
    patch('Parent', parent, 'Vertices', V, 'Faces', [i j j+n i+n], 'FaceColor', color, ...
        'EdgeColor', 'none', 'FaceLighting', 'gouraud', 'AmbientStrength', 0.5, ...
        'DiffuseStrength', 0.6, 'SpecularStrength', 0.1);
    patch('Parent', parent, 'Vertices', V, 'Faces', [n:-1:1; n+1:2*n], 'FaceColor', color, ...
        'EdgeColor', [0.25 0.25 0.25], 'LineWidth', 0.5, 'FaceLighting', 'flat', ...
        'AmbientStrength', 0.6, 'DiffuseStrength', 0.5, 'SpecularStrength', 0.1);
end
