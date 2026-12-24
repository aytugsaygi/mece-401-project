function p = towerCenter(cfg, tower, level)
%TOWERCENTER  Kuledeki level. parçanın (1 = en alt) merkezi [x y z].
    p = [cfg.towerXY(tower, :), cfg.plateZ + (level - 0.5) * cfg.partHeight];
end
