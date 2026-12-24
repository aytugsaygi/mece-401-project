function [A, B] = applyMove(A, B, move)
%APPLYMOVE  Tamamlanan işlemi programın durum bilgisine işler.
    if move.process == 1
        A(move.slot)  = false;
        B(move.tower) = B(move.tower) + 1;
    else
        B(move.tower) = B(move.tower) - 1;
        A(move.slot)  = true;
    end
end
