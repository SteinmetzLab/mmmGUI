

function vidObj = openVideoObject(videoID)


[~, rigName] = system('hostname');
rigName = rigName(1:end-1); % removing the Line Feed character

if strcmp(videoID, 'listAll')
    switch lower(rigName)
        case 'zugly'
            vidObj = {'eye', 'whisk'};
            return;
        case 'zbad'
            vidObj =  {'face'};
            return
        case 'zcamp3'
            vidObj =  {'body'};
            return
        case 'dragontail'
            vidObj = {'eye', 'face', 'optoPickoff'};
            return
        otherwise
            vidObj =  {'none'};
            return
    end
end
            

switch lower([rigName '_' videoID])
    case 'zugly_eye'
        try
            vidObj = videoinput('tisimaq_r2013', 1, 'Y800 (640x480)');
        catch
            vidObj = videoinput('tisimaq_r2013_64', 1, 'Y800 (640x480)');
        end
        src = getselectedsource(vidObj);
        src.Strobe = 'Enable';
        delete(vidObj); clear vidObj src
        
        vidObj = videoinput('winvideo', 1, 'Y800_640x480');
        src = getselectedsource(vidObj);
        src.ExposureMode = 'manual';
        src.GainMode = 'manual';
        src.Gain = 600;
        src.Exposure = -7;
        src.FrameRate = '100.0000';
        
        vidObj.FramesPerTrigger = Inf;
        vidObj.LoggingMode = 'disk';
        
        
    case 'zugly_whisk'
        vidObj = videoinput('ni', 1, 'img0');
        %src = getselectedsource(vidObj);
        vidObj.LoggingMode = 'memory';
        vidObj.FramesPerTrigger = Inf;
        
    case 'zbad_face'
        try
            vidObj = videoinput('tisimaq_r2013', 1, 'Y800 (640x480)');
        catch
            vidObj = videoinput('tisimaq_r2013_64', 1, 'Y800 (640x480)');
        end
        src = getselectedsource(vidObj);
        src.Strobe = 'Enable';
        delete(vidObj); clear vidObj src
        
        vidObj = videoinput('winvideo', 1, 'Y800_640x480');
        src = getselectedsource(vidObj);
        src.ExposureMode = 'manual';
        src.GainMode = 'manual';
        src.Gain = 6;
        src.Exposure = -7;
%         src.Exposure = -8;
        src.FrameRate = '40.0000';
        
        vidObj.FramesPerTrigger = Inf;
        vidObj.LoggingMode = 'disk';
    case 'zcamp3_body'
        vidObj = videoinput('winvideo', 1, 'Y800_640x480');
        src = getselectedsource(vidObj);
        src.ExposureMode = 'manual';
        src.GainMode     = 'manual';
        
        src.Gain         = 1023;
        src.Exposure     = -5;
        src.FrameRate    = '30.0000';
        
        vidObj.FramesPerTrigger = Inf;
        vidObj.LoggingMode = 'disk&memory';
        
        eyeLog = [];
        myUD.eyeLog = eyeLog;
        set(vidObj, 'UserData', myUD);
        
        vidObj.FramesAcquiredFcn = @(src, evt)mmm.grabFrames(src, evt, clock);
        vidObj.FramesAcquiredFcnCount = 100;
        vidObj.StopFcn = @(src, evt)mmm.saveEyeLog(src,evt);

    % dragontail: three FLIR Chameleon3 CM3-U3-13Y3M on the pointgrey
    % adaptor (FlyCapture2), one frame per CameraTrigger1 pulse from
    % Timeline. Rebuilt 2026-12-07 from pyRigbox configs/dragontail.toml,
    % which recorded the settings of the earlier, uncommitted dragontail
    % edits: serials, shutter, gain, 70 Hz, video formats and ROIs.
    case 'dragontail_eye'
        vidObj = openDragontailCamera('19140299', 'F7_Mono8_1280x1024_Mode0', 8);
        vidObj.ROIPosition = [632 80 576 736];
    case 'dragontail_face'
        vidObj = openDragontailCamera('20426638', 'F7_Mono8_1280x1024_Mode0', 4);
        vidObj.ROIPosition = [384 494 432 480];
    case 'dragontail_optopickoff'
        vidObj = openDragontailCamera('20426640', 'F7_Mono8_640x512_Mode1', 4.27);
    otherwise
        
        vidObj = videoinput('winvideo', 1, 'Y800_640x480');
        src = getselectedsource(vidObj);
        src.ExposureMode = 'auto';
        src.GainMode = 'auto';
        src.FrameRate = '30.0000';
        
        vidObj.FramesPerTrigger = Inf;
        vidObj.LoggingMode = 'disk';

end


function vidObj = openDragontailCamera(serial, format, shutterMs)
% Opens the pointgrey camera with this serial number. MATLAB's device
% numbers follow the order the cameras were plugged in, so the camera is
% found by serial number instead.
info = imaqhwinfo('pointgrey');
vidObj = [];
for id = cell2mat(info.DeviceIDs)
    % A camera open in another mmmGUI can refuse a second videoinput; skip it.
    try
        v = videoinput('pointgrey', id, format);
    catch
        continue
    end
    try
        sn = get(getselectedsource(v), 'SerialNumber');
    catch
        delete(v);
        continue
    end
    if isnumeric(sn)
        sn = num2str(sn);
    end
    if strcmp(strtrim(sn), serial)
        vidObj = v;
        break
    end
    delete(v);
end
if isempty(vidObj)
    error('openVideoObject:cameraNotFound', ...
        'No pointgrey camera with serial number %s. Check its USB cable, then open the camera again.', serial);
end

src = getselectedsource(vidObj);
src.ShutterMode = 'Manual';
src.Shutter = shutterMs;
src.GainMode = 'Manual';
src.Gain = 12;
src.FrameRateMode = 'Manual';
src.FrameRate = 70;

% One frame per rising edge of CameraTrigger1 on the camera's Line0, as
% pyRigbox and spatialCalibGUI set it.
triggerconfig(vidObj, 'hardware', 'risingEdge', 'externalTriggerMode14-Source0');
vidObj.FramesPerTrigger = 1;
vidObj.TriggerRepeat = Inf;
vidObj.LoggingMode = 'disk';

