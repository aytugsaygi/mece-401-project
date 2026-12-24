function result = runSimulation(cfg)
%RUNSIMULATION  Penceresiz koşu: sahneyi kurar ve programı bitene dek yürütür.
    stopFlag('clear');
    randomInt('seed', cfg.seed);
    world = createWorld(cfg);
    result = runProgram(cfg, world, inverseKin(cfg, cfg.homeXYZ), []);
end
