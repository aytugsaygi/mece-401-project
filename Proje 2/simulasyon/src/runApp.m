function fig = runApp(cfg)
%RUNAPP  Pencereli uygulama: START / STOP / NEW SCENE ve hız kaydırıcısı.
%   Durumlar: ready -> running -> (stopping) -> stopped | finished
%   STOP ve tuş geri çağrıları, START'ın yürüttüğü program çizim yaparken
%   araya girer ve yalnızca stopFlag'i kaldırır (VAL3'teki paralel görev).

    stopFlag('clear');
    randomInt('seed', cfg.seed);

    view = viewCreate(cfg);
    fig = view.fig;
    app.cfg = cfg;
    app.view = view;
    app.state = 'ready';
    setappdata(fig, 'app', app);
    setappdata(fig, 'speed', view.speed.Value);

    view.start.ButtonPushedFcn   = @(~, ~) onStart(fig);
    view.stop.ButtonPushedFcn    = @(~, ~) onStop(fig);
    view.new.ButtonPushedFcn     = @(~, ~) onNew(fig);
    view.speed.ValueChangingFcn  = @(~, e) onSpeed(fig, e.Value);
    view.speed.ValueChangedFcn   = @(~, e) onSpeed(fig, e.Value);
    fig.WindowKeyPressFcn        = @(~, e) onKey(fig, e);

    onSpeed(fig, view.speed.Value);
    loadScene(fig);
end

function loadScene(fig)
    app = getappdata(fig, 'app');
    app.world = createWorld(app.cfg);
    app.q = inverseKin(app.cfg, app.cfg.homeXYZ);
    setappdata(fig, 'app', app);

    viewLog(app.view, '');
    viewDraw(app.cfg, app.view, app.world, app.q, app.cfg.gripOpen);
    det = viewCameras(app.cfg, app.view, app.world, []);
    viewCounts(app.cfg, app.view, det.A, det.B, struct('process', {}));
    viewStatus(app.view, 'Press START to run the program');
    setState(fig, 'ready');
end

function onStart(fig)
    app = getappdata(fig, 'app');
    if ~any(strcmp(app.state, {'ready', 'stopped'}))
        return
    end
    stopFlag('clear');
    setState(fig, 'running');
    try
        r = runProgram(app.cfg, app.world, app.q, app.view);
    catch err
        if ishghandle(fig)
            viewLog(app.view, ['ERROR: ' err.message]);
            viewStatus(app.view, ['ERROR: ' err.message]);
            setState(fig, 'finished');
        end
        rethrow(err);
    end
    if ~ishghandle(fig)
        return
    end
    app = getappdata(fig, 'app');
    app.world = r.world;
    app.q = r.q;
    app.result = r;
    setappdata(fig, 'app', app);
    viewStatus(app.view, ['Finished: ' r.reason]);
    if strcmp(r.end, 'stop')
        setState(fig, 'stopped');           % START kaldığı sahneden devam eder
    else
        setState(fig, 'finished');          % yeni koşu için NEW SCENE
    end
end

function onStop(fig)
    app = getappdata(fig, 'app');
    if strcmp(app.state, 'running')
        stopFlag('set');
        setState(fig, 'stopping');
    end
end

function onNew(fig)
    app = getappdata(fig, 'app');
    if ~any(strcmp(app.state, {'running', 'stopping'}))
        loadScene(fig);
    end
end

function onKey(fig, e)
    if any(strcmp(e.Key, {'s', 'escape'}))
        onStop(fig);
    end
end

function onSpeed(fig, v)
    app = getappdata(fig, 'app');
    setappdata(fig, 'speed', v);
    app.view.speedText.Text = sprintf('%.2fx', v);
end

function setState(fig, state)
    app = getappdata(fig, 'app');
    app.state = state;
    setappdata(fig, 'app', app);
    viewState(app.view, state);
end
