function viewLog(view, msg)
%VIEWLOG  İşlem günlüğüne satır ekler (en yeni en üstte). Boş metin temizler.
    if isempty(view) || ~ishghandle(view.fig)
        return
    end
    if isempty(msg)
        view.log.Value = {''};
        return
    end
    s = view.log.Value;
    s = s(~cellfun('isempty', s));
    view.log.Value = [{msg}; s(:)];
end
