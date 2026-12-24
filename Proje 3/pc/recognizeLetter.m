function [letter,mask,holes,n] = recognizeLetter(roi)
    gray = im2gray(roi);
    mask = ~imbinarize(gray,'adaptive', ...
        'ForegroundPolarity','dark','Sensitivity',0.55);
    mask = imclearborder(mask);
    mask = imclose(mask,strel('disk',2));
    mask = bwareaopen(mask,30);
    mask = bwareafilt(mask,1);

    % Enclosed background regions are shape features.
    holes = imfill(mask,'holes') & ~mask;
    holes = bwareaopen(holes,50);
    cc = bwconncomp(holes);
    n = cc.NumObjects;
    letter = 'Unknown';

    if ~any(mask(:))
        return;
    end

    % Reject very small candidates and inconsistent loop positions.
    s = regionprops(mask,'BoundingBox');
    box = s(1).BoundingBox;
    if box(4) < 0.25*size(mask,1) || box(3) < 0.12*size(mask,2)
        return;
    end
    p = regionprops(cc,'Centroid');
    if n == 1
        y = (p(1).Centroid(2)-box(2))/box(4);
        if y < 0.60
            letter = 'A';
        end
    elseif n == 2
        y = sort(arrayfun(@(q) (q.Centroid(2)-box(2))/box(4),p));
        if y(1) < 0.55 && y(2) > 0.45 && diff(y) > 0.18
            letter = 'B';
        end
    end
end
