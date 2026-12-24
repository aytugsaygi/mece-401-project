function world = createWorld(cfg)
%CREATEWORLD  Fiziksel sahne: parçaların gerçek konumları.
%   Robot programı bunu doğrudan görmez, durumu kameradan öğrenir.
    [A, B] = initialScene(cfg);
    world.pos  = sceneParts(cfg, A, B);
    world.held = 0;                         % tutucudaki parça (0 = boş)
end
