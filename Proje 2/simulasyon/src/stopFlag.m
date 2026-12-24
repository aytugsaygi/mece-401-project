function v = stopFlag(action)
%STOPFLAG  Durdurma isteğini tutan ortak bayrak.
%   'set' istek yapar, 'clear' sıfırlar, 'get' okur.
%   VAL3'teki paralel tuş dinleyici görevinin karşılığıdır: buton/tuş
%   geri çağrıları (callback) bayrağı kaldırır, ana döngü işlem sonunda okur.

    persistent flag
    if isempty(flag)
        flag = false;
    end
    switch action
        case 'set'
            flag = true;
        case 'clear'
            flag = false;
    end
    v = flag;
end
