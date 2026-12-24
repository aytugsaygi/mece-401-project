function [A, B] = initialScene(cfg)
%INITIALSCENE  Masadaki GERÇEK başlangıç durumunu kurar.
%   Robot programı bunu bilmez; yalnızca kameradan öğrenir.
%   A : 1x8 mantıksal (yuva dolu mu),  B : 1x2 (kule yükseklikleri)

    fixedA = ~isempty(cfg.initialA);
    fixedB = ~isempty(cfg.initialB);
    if fixedA && (numel(cfg.initialA) ~= 8 || any(cfg.initialA ~= 0 & cfg.initialA ~= 1))
        error('initialA must be a 1x8 vector of 0/1.');
    end
    if fixedB && (numel(cfg.initialB) ~= 2 || any(cfg.initialB < 0) ...
            || any(cfg.initialB > cfg.maxTower) ...
            || any(cfg.initialB ~= round(cfg.initialB)))
        error('initialB must be two integers between 0 and %d.', cfg.maxTower);
    end

    for attempt = 1:1000
        if fixedA
            A = logical(cfg.initialA(:)');
        else
            A = false(1, 8);
            for i = 1:(1 + randomInt(3))         % 2-4 parça
                empty = find(~A);
                A(empty(randomInt(numel(empty)))) = true;
            end
        end
        if fixedB
            B = cfg.initialB(:)';
        else
            B = [randomInt(4) randomInt(4)] - 1; % her kulede 0-3 parça
        end
        if fixedA && fixedB
            return
        end
        % Tamamen rastgele kurulumda: toplam 7-9 parça ve her bitiş koşuluna
        % en az 2 adım uzakta (yoksa program çoğu kez tek hamlede biter)
        N = sum(A) + sum(B);
        if ~checkTermination(cfg, A, B) && (fixedA || fixedB || ...
                (N >= 7 && N <= 9 && sum(B) <= cfg.maxTotalB - 2))
            return
        end
    end
    error('No valid random start exists for the fixed part of the scene.');
end
