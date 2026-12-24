function p = slotCenter(cfg, slot)
%SLOTCENTER  Verilen yuvadaki parçanın merkezi [x y z].
    p = [cfg.slotXY(slot, :), cfg.plateZ + cfg.partHeight/2];
end
