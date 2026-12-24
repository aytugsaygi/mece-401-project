function move = selectMove(A, B)
%SELECTMOVE  Bir sonraki işlemi ve alt seçimlerini rastgele belirler.
%   move.process : 1 (A -> B) veya 2 (B -> A)
%   move.slot    : paletteki yuva (1-8)
%   move.tower   : kule (1-2)

    move = struct('process', 0, 'slot', 0, 'tower', 0);

    possible = [];
    if any(A)
        possible(end+1) = 1;    % palette alınacak parça var
    end
    if any(B > 0) && any(~A)
        possible(end+1) = 2;    % kulede parça ve palette boş yuva var
    end
    if isempty(possible)
        error('No process is possible: there are no particles.');
    end
    move.process = possible(randomInt(numel(possible)));

    if move.process == 1
        full = find(A);
        move.slot  = full(randomInt(numel(full)));
        move.tower = randomInt(2);
    else
        towers = find(B > 0);
        move.tower = towers(randomInt(numel(towers)));
        empty = find(~A);
        move.slot = empty(randomInt(numel(empty)));
    end
end
