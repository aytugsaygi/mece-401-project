function LetterRecognition
% MECE 401 - Laboratory Project 3
% Cankaya University | A/B recognition using image processing
% Requires Image Processing Toolbox and Python with OpenCV for capture.
% Local TCP loopback test only; this version does not move a physical robot.

    bg = [0.07 0.11 0.17];
    panel = [0.12 0.18 0.25];
    fg = [0.94 0.97 1];
    accent = [0.20 0.76 0.91];
    good = [0.33 0.87 0.62];
    warning = [1.0 0.69 0.28];

    % Normalized camera ROI: [left top width height].
    roiFraction = [0.12 0.08 0.76 0.84];

    f = figure('Name','MECE 401 | Laboratory Project 3', ...
        'NumberTitle','off','MenuBar','none','ToolBar','none', ...
        'Color',bg,'Units','normalized','Position',[.12 .14 .76 .74]);

    label([.035 .92 .93 .055],'MECE 401  /  LETTER RECOGNITION',24,fg,bg);
    label([.035 .877 .93 .035], ...
        'CANKAYA UNIVERSITY  |  LABORATORY PROJECT 3  |  MATLAB VISION',11,accent,bg);

    ax1 = makeAxes([.035 .30 .295 .50]);
    ax2 = makeAxes([.3525 .30 .295 .50]);
    ax3 = makeAxes([.67 .30 .295 .50]);
    showEmpty(ax1,'01  |  Camera image');
    showEmpty(ax2,'02  |  Processed letter');
    showEmpty(ax3,'03  |  Enclosed regions');

    lastLetter = '';
    btn = uicontrol(f,'Style','pushbutton','Units','normalized', ...
        'Position',[.035 .145 .225 .085],'String','CAPTURE & RECOGNIZE', ...
        'FontSize',13,'FontWeight','bold','BackgroundColor',accent, ...
        'ForegroundColor',bg,'Callback',@captureLetter);
    sendBtn = uicontrol(f,'Style','pushbutton','Units','normalized', ...
        'Position',[.268 .145 .225 .085],'String','SEND / SIMULATE', ...
        'FontSize',12,'FontWeight','bold','BackgroundColor',accent, ...
        'ForegroundColor',bg,'Enable','off','Callback',@sendLetter);
    result = label([.501 .145 .225 .085],'LETTER: --',22,fg,panel);
    count = label([.735 .145 .230 .085],'REGIONS: --',17,fg,panel);
    status = label([.035 .045 .93 .065], ...
        'Hold one upright letter on white paper centered in the camera. Leave a clear margin.',11,fg,bg);

    function captureLetter(~,~)
        set(btn,'Enable','off');
        set(sendBtn,'Enable','off');
        lastLetter = '';
        resetButton = onCleanup(@() enableButton(btn)); %#ok<NASGU>
        set(result,'String','LETTER: --','ForegroundColor',fg);
        set(count,'String','REGIONS: --');
        showEmpty(ax1,'01  |  Camera image');
        showEmpty(ax2,'02  |  Processed letter');
        showEmpty(ax3,'03  |  Enclosed regions');
        set(status,'String','Hold the paper steady. Capturing in 3 seconds...', ...
            'ForegroundColor',accent);
        drawnow;
        pause(3);
        try
            img = getCameraImage();
            [h,w,~] = size(img);
            x1 = max(1,round(roiFraction(1)*w)+1);
            y1 = max(1,round(roiFraction(2)*h)+1);
            x2 = min(w,round((roiFraction(1)+roiFraction(3))*w));
            y2 = min(h,round((roiFraction(2)+roiFraction(4))*h));
            roi = img(y1:y2,x1:x2,:);

            imshow(img,'Parent',ax1);
            hold(ax1,'on');
            rectangle(ax1,'Position',[x1 y1 x2-x1 y2-y1], ...
                'EdgeColor',accent,'LineWidth',2,'LineStyle','--');
            hold(ax1,'off');
            title(ax1,'01  |  Camera image','Color',fg);

            [letter,mask,holes,n] = recognizeLetter(roi);
            imshow(mask,'Parent',ax2);
            title(ax2,'02  |  Processed letter','Color',fg);
            imshow(holes,'Parent',ax3);
            title(ax3,'03  |  Enclosed regions','Color',fg);
            set(count,'String',sprintf('REGIONS: %d',n));
            if strcmp(letter,'Unknown')
                set(result,'String','LETTER: ?','ForegroundColor',warning);
                set(status,'String','Not recognized. Center the letter, close all loops and try again.', ...
                    'ForegroundColor',warning);
            else
                set(result,'String',['LETTER: ' letter],'ForegroundColor',good);
                lastLetter = letter;
                set(sendBtn,'Enable','on');
                set(status,'String','Recognition completed. Press SEND to test TCP and preview the drawing.', ...
                    'ForegroundColor',good);
            end
            fprintf('Detected Letter: %s | Enclosed regions: %d\n',letter,n);
        catch ME
            if isgraphics(f)
                lastLetter = '';
                set(sendBtn,'Enable','off');
                set(result,'String','ERROR','ForegroundColor',warning);
                set(status,'String',ME.message,'ForegroundColor',warning);
                fprintf(2,'%s\n',ME.message);
            end
        end
    end

    function sendLetter(~,~)
        if ~any(strcmp(lastLetter,{'A','B'}))
            return;
        end
        set(btn,'Enable','off');
        set(sendBtn,'Enable','off');
        restoreCapture = onCleanup(@() enableButton(btn)); %#ok<NASGU>
        restoreSend = onCleanup(@() enableButton(sendBtn)); %#ok<NASGU>
        set(status,'String','Sending to LOCAL TCP receiver (127.0.0.1:5000)...', ...
            'ForegroundColor',accent);
        drawnow;
        try
            received = localTCPTest(lastLetter);
            set(status,'String',sprintf('LOCAL TCP PASS | Sent: %s | Received: %s | No robot connected.', ...
                lastLetter,received),'ForegroundColor',good);
            fprintf('LOCAL TCP PASS | Sent: %s | Received: %s\n',lastLetter,received);
        catch ME
            if isgraphics(f)
                set(status,'String',['TCP test failed: ' ME.message],'ForegroundColor',warning);
                fprintf(2,'TCP test failed: %s\n',ME.message);
            end
            return;
        end
        try
            previewDrawing(received);
        catch ME
            if isgraphics(f)
                set(status,'String',['TCP PASS | Preview error: ' ME.message], ...
                    'ForegroundColor',warning);
            end
        end
    end

    function ax = makeAxes(pos)
        ax = axes('Parent',f,'Units','normalized','Position',pos, ...
            'Color',panel,'XColor',fg,'YColor',fg);
        axis(ax,'off');
    end

    function hText = label(pos,str,fs,color,background)
        hText = uicontrol(f,'Style','text','Units','normalized', ...
            'Position',pos,'String',str,'FontSize',fs, ...
            'FontWeight','bold','ForegroundColor',color, ...
            'BackgroundColor',background);
    end

    function showEmpty(ax,str)
        cla(ax,'reset');
        set(ax,'Color',panel);
        axis(ax,'off');
        title(ax,str,'Color',fg);
        text(ax,.5,.5,'Waiting for capture','Units','normalized', ...
            'HorizontalAlignment','center','Color',fg,'FontSize',11);
    end
end

function img = getCameraImage()
    file = [tempname '.png'];
    cleanup = onCleanup(@() deleteIfExists(file)); %#ok<NASGU>
    % Python is only a camera bridge; classification is performed in MATLAB.
    py = ['import cv2,sys; cam=cv2.VideoCapture(0); ' ...
        'assert cam.isOpened(), ''Camera unavailable''; ' ...
        '[cam.read() for _ in range(10)]; ' ...
        'ok,frame=cam.read(); cam.release(); ' ...
        'assert ok, ''Capture failed''; ' ...
        'ok,encoded=cv2.imencode(''.png'',frame); assert ok; ' ...
        'encoded.tofile(sys.argv[1])'];
    [code,msg] = system(sprintf('python -c "%s" "%s"',py,file));
    if code ~= 0 || ~isfile(file)
        error('Camera capture failed. Close other camera apps. %s',strtrim(msg));
    end
    img = imread(file);
end

function [letter,mask,holes,n] = recognizeLetter(roi)
    gray = im2gray(roi);
    mask = ~imbinarize(gray,'adaptive', ...
        'ForegroundPolarity','dark','Sensitivity',0.55);
    mask = imclearborder(mask);
    mask = imclose(mask,strel('disk',2));
    mask = bwareaopen(mask,30);
    mask = bwareafilt(mask,1);

    % Enclosed background regions are shape features.
    holes = imfill(mask,'holes') & ~mask;
    holes = bwareaopen(holes,50);
    cc = bwconncomp(holes);
    n = cc.NumObjects;
    letter = 'Unknown';

    if ~any(mask(:))
        return;
    end

    % Reject very small candidates and inconsistent loop positions.
    s = regionprops(mask,'BoundingBox');
    box = s(1).BoundingBox;
    if box(4) < 0.25*size(mask,1) || box(3) < 0.12*size(mask,2)
        return;
    end
    p = regionprops(cc,'Centroid');
    if n == 1
        y = (p(1).Centroid(2)-box(2))/box(4);
        if y < 0.60
            letter = 'A';
        end
    elseif n == 2
        y = sort(arrayfun(@(q) (q.Centroid(2)-box(2))/box(4),p));
        if y(1) < 0.55 && y(2) > 0.45 && diff(y) > 0.18
            letter = 'B';
        end
    end
end

function deleteIfExists(file)
    if isfile(file)
        delete(file);
    end
end

function enableButton(btn)
    if isgraphics(btn)
        set(btn,'Enable','on');
    end
end

function received = localTCPTest(letter)
    % The receiver is bound to loopback: no external robot can receive data.
    server = tcpserver("127.0.0.1",5000,"Timeout",5);
    client = tcpclient("127.0.0.1",5000,"Timeout",5);
    packet = uint8([double(letter),13]);
    write(client,packet);
    bytes = read(server,2,"uint8");
    assert(isequal(bytes(:).',packet),'The received packet did not match.');
    received = char(bytes(1));
    % Verify the round trip independently of any robot motion.
    write(server,bytes);
    ack = read(client,2,"uint8");
    assert(isequal(ack(:).',packet),'The echo acknowledgement did not match.');
end

function previewDrawing(letter)
    % Paper-relative geometric preview: NOT a robot kinematic simulation.
    % Illustrative 10 mm clearance, not a real robot setting.
    bg = [0.07 0.11 0.17];
    white = [0.94 0.97 1];
    ink = [0.10 0.20 0.32];
    penUp = [0.92 0.60 0.18];
    zup = 10;
    if letter == 'A'
        P = [0 0 zup; 0 0 0; 30 80 0; 60 0 0; 60 0 zup; ...
            15 40 zup; 15 40 0; 45 40 0; 45 40 zup];
    elseif letter == 'B'
        th = linspace(pi/2,-pi/2,25)';
        upper = [15+20*cos(th),60+20*sin(th),zeros(size(th))];
        lower = [15+20*cos(th),20+20*sin(th),zeros(size(th))];
        P = [0 0 zup; 0 0 0; 0 80 0; upper; 0 40 0; ...
            lower; 0 0 0; 0 0 zup];
    else
        return;
    end

    f = figure('Name','MECE 401 | Local Drawing Preview','NumberTitle','off', ...
        'Color',bg,'Units','normalized','Position',[.20 .22 .60 .60], ...
        'MenuBar','none','ToolBar','none');
    uicontrol(f,'Style','text','Units','normalized','Position',[.03 .91 .94 .065], ...
        'BackgroundColor',bg,'ForegroundColor',white,'FontSize',18, ...
        'FontWeight','bold','String',['LOCAL DRAWING SIMULATION  |  LETTER: ' letter]);
    uicontrol(f,'Style','text','Units','normalized','Position',[.03 .855 .94 .04], ...
        'BackgroundColor',bg,'ForegroundColor',[.20 .76 .91],'FontSize',11, ...
        'String','Paper-relative toolpath preview - no physical robot connection');
    a3 = axes('Parent',f,'Position',[.08 .19 .40 .61]);
    a2 = axes('Parent',f,'Position',[.57 .19 .36 .61]);
    for ax = [a3 a2]
        hold(ax,'on');
        grid(ax,'on');
        axis(ax,'equal');
        xlim(ax,[-12 72]); ylim(ax,[-12 92]);
        xlabel(ax,'X [mm]','Color',white); ylabel(ax,'Y [mm]','Color',white);
        set(ax,'Color',[.97 .98 .99],'XColor',white,'YColor',white, ...
            'GridAlpha',.18,'FontSize',10);
    end
    zlim(a3,[0 24]); zlabel(a3,'Z [mm]','Color',white);
    set(a3,'ZColor',white);
    view(a3,[-35 28]); view(a2,2);
    title(a3,'01 | Tool movement','Color',white);
    title(a2,'02 | Ink on paper','Color',white);
    patch(a3,[-10 70 70 -10],[-10 -10 90 90],[0 0 0 0], ...
        [.90 .93 .96],'FaceAlpha',.40,'EdgeColor',[.55 .65 .73]);
    tip = plot3(a3,P(1,1),P(1,2),P(1,3),'o','MarkerSize',9, ...
        'MarkerFaceColor',[.19 .75 .91],'MarkerEdgeColor',ink);
    pen = plot3(a3,[P(1,1) P(1,1)],[P(1,2) P(1,2)], ...
        [P(1,3) P(1,3)+9],'-','Color',[.19 .75 .91],'LineWidth',4);
    stat = uicontrol(f,'Style','text','Units','normalized','Position',[.03 .035 .94 .065], ...
        'BackgroundColor',bg,'ForegroundColor',white,'FontSize',12, ...
        'String','Simulated pen approaching paper...');
    for k=1:size(P,1)-1
        a=P(k,:); b=P(k+1,:);
        contact = a(3)==0 && b(3)==0;
        if contact
            color=ink; style='-';
            msg='PEN DOWN | Drawing';
        else
            color=penUp; style='--';
            msg='PEN UP | Non-drawing movement';
        end
        if ~isgraphics(f), return; end
        set(stat,'String',msg);
        steps=max(1,ceil(norm(b-a)/4));
        for j=1:steps
            if ~isgraphics(f), return; end
            v=a+(b-a)*(j-1)/steps;
            w=a+(b-a)*j/steps;
            plot3(a3,[v(1) w(1)],[v(2) w(2)],[v(3) w(3)],style, ...
                'Color',color,'LineWidth',2.2);
            if contact
                plot(a2,[v(1) w(1)],[v(2) w(2)],'-','Color',ink,'LineWidth',3);
            end
            set(tip,'XData',w(1),'YData',w(2),'ZData',w(3));
            set(pen,'XData',[w(1) w(1)],'YData',[w(2) w(2)],'ZData',[w(3) w(3)+9]);
            drawnow limitrate;
            pause(.025);
        end
    end
    if isgraphics(f)
        set(stat,'String',['SIMULATION COMPLETE | Letter ' letter ' drawn | No robot moved.'], ...
            'ForegroundColor',[.33 .87 .62]);
    end
end
