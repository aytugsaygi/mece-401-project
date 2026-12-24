function viewStatus(view, msg)
%VIEWSTATUS  Sahnenin altındaki durum satırı.
    if ~isempty(view) && ishghandle(view.fig)
        view.status.Text = msg;
    end
end
