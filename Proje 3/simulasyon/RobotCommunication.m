function received = RobotCommunication(controllerIP,letter)
% MECE401 | Communication-only test with the dedicated MECE401_RX app.
% Do NOT use against a different or motion-enabled robot application.
% Example (replace IP with the teacher-approved controller address):
%   RobotCommunication("CONTROLLER_IP","A")
    arguments
        controllerIP (1,1) string
        letter (1,1) string
    end
    if ~any(letter == ["A","B"])
        error('Letter must be A or B.');
    end
    if strlength(strtrim(controllerIP)) == 0
        error('An approved controller address is required.');
    end
    tx = uint8([double(char(letter)),13]);
    client = tcpclient(controllerIP,5000,"Timeout",5);
    write(client,tx);
    rx = read(client,2,"uint8");
    if ~isequal(rx(:).',tx)
        error('The robot communication echo did not match.');
    end
    received = char(rx(1));
    fprintf('TCP PASS | Sent: %s | Received: %s (no motion)\n',char(letter),received);
end
