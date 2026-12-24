function viewState(view, state)
%VIEWSTATE  Durum lambası ve butonların açık/kapalı hali.
    if ~ishghandle(view.fig)
        return
    end
    c = viewTheme();
    switch state
        case 'ready',    lamp = c.blue;   txt = 'READY';     on = [1 0 1];
        case 'running',  lamp = [0.25 0.85 0.45];  txt = 'RUNNING';   on = [0 1 0];
        case 'stopping', lamp = c.amber;  txt = 'STOPPING';  on = [0 0 0];
        case 'stopped',  lamp = c.red;    txt = 'STOPPED';   on = [1 0 1];
        case 'finished', lamp = c.muted;  txt = 'FINISHED';  on = [0 0 1];
    end
    view.lamp.Color = lamp;
    view.state.Text = txt;
    b = [view.start view.stop view.new];
    colors = [c.green; c.red; 0.28 0.34 0.43];
    for i = 1:3
        if on(i)
            set(b(i), 'Enable', 'on', 'BackgroundColor', colors(i,:), 'FontColor', [1 1 1]);
        else
            set(b(i), 'Enable', 'off', 'BackgroundColor', c.off, 'FontColor', c.muted);
        end
    end
end
