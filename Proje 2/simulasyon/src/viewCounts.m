function viewCounts(cfg, view, A, B, moves)
%VIEWCOUNTS  Bitiş koşulu göstergeleri ve işlem sayaçları.
    if isempty(view) || ~ishghandle(view.fig)
        return
    end
    c = viewTheme();
    value  = [sum(A), sum(B), max(B)];
    limits = [cfg.maxA, cfg.maxTotalB, cfg.maxTower];
    color  = [c.teal; c.blue; c.orange];
    for i = 1:3
        col = color(i, :);
        if value(i) >= limits(i)
            col = c.red;                    % koşul sağlandı
        end
        for k = 1:limits(i)
            if k <= value(i)
                set(view.cell{i}(k), 'FaceColor', col);
            else
                set(view.cell{i}(k), 'FaceColor', c.off);
            end
        end
        set(view.cellText(i), 'String', sprintf('%d / %d', value(i), limits(i)));
    end
    p = [moves.process];
    view.counts.Text = sprintf('Completed: %d     Process 1 (A to B): %d     Process 2 (B to A): %d', ...
        numel(p), sum(p == 1), sum(p == 2));
end
