function c = yuvaMerkezleri(p)
%YUVAMERKEZLERI  Tıklanan 1, 4, 5, 8 merkezlerinden 8 yuvanın pikselini bulur.
%   Perspektif (homografi) hesaba katılır: kamera eğik bakabilir.
%       8 7 6 5
%       1 2 3 4
    dunya = [0 0; 3 0; 3 1; 0 1];
    M = zeros(8);  b = zeros(8, 1);
    for i = 1:4
        X = dunya(i,1);  Y = dunya(i,2);  u = p(i,1);  v = p(i,2);
        M(2*i-1, :) = [X Y 1 0 0 0 -u*X -u*Y];  b(2*i-1) = u;
        M(2*i,   :) = [0 0 0 X Y 1 -v*X -v*Y];  b(2*i)   = v;
    end
    h = M \ b;
    H = [h(1:3)'; h(4:6)'; h(7:8)' 1];
    q = [0 0; 1 0; 2 0; 3 0; 3 1; 2 1; 1 1; 0 1];
    z = (H * [q ones(8,1)]')';
    c = z(:, 1:2) ./ z(:, 3);
end
