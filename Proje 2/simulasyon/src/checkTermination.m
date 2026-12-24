function [done, reason] = checkTermination(cfg, A, B)
%CHECKTERMINATION  Üç bitiş koşulundan biri sağlandı mı?
    done = true;
    if sum(B) >= cfg.maxTotalB
        reason = sprintf('Sector B contains %d particles', sum(B));
    elseif max(B) >= cfg.maxTower
        [h, t] = max(B);
        reason = sprintf('Tower %d is made up of %d particles', t, h);
    elseif sum(A) >= cfg.maxA
        reason = sprintf('Sector A contains %d particles', sum(A));
    else
        done = false;
        reason = '';
    end
end
