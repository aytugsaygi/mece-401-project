function pos = sceneParts(cfg, A, B)
%SCENEPARTS  Verilen A/B durumundaki parçaların merkez konumları (n x 3).
    pos = zeros(0, 3);
    for s = find(A)
        pos(end+1, :) = slotCenter(cfg, s); %#ok<AGROW>
    end
    for t = 1:2
        for k = 1:B(t)
            pos(end+1, :) = towerCenter(cfg, t, k); %#ok<AGROW>
        end
    end
end
