function blobs = connectedBlobs(mask)
%CONNECTEDBLOBS  4-komşuluk ile bağlı bileşenler (bwlabel'in yalın karşılığı).
%   blobs{i} : i. bileşenin doğrusal piksel indisleri

    [nr, nc] = size(mask);
    P = false(nr + 2, nc + 2);              % kenar kontrolü için çerçeve
    P(2:end-1, 2:end-1) = mask;
    step = [1, -1, nr + 2, -(nr + 2)];
    blobs = {};
    todo = reshape(find(P), 1, []);
    queue = zeros(1, numel(todo));
    for s = todo
        if ~P(s)
            continue                        % daha önce bir bileşene girdi
        end
        P(s) = false;
        queue(1) = s;  head = 1;  tail = 1;
        while head <= tail
            for d = step
                q = queue(head) + d;
                if P(q)
                    P(q) = false;
                    tail = tail + 1;
                    queue(tail) = q;
                end
            end
            head = head + 1;
        end
        [row, col] = ind2sub([nr + 2, nc + 2], queue(1:tail));
        blobs{end+1} = sub2ind([nr nc], row - 1, col - 1); %#ok<AGROW>
    end
end
