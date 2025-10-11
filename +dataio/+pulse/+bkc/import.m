


function [l, errorMsg] = import(filepath)

arguments (Input)
    filepath char {mustBeFile}
end

arguments (Output)
    l        struct
    errorMsg char
end


try
    [success, S] = dataio.pulse.bkc.read(filepath);
catch err
    if ~isdeployed()
        assignin('base', 'err1515', err)
    end
    l = struct();
    errorMsg = err.message;
    return
end

if ~success
    l = struct();
    errorMsg = ['Failed to import "', filepath, '"'];
    return
end

Info = struct( ...
    'chNames',             [], ...
    'chUnits',             [], ...
    'chSensitivityString', [], ...
    'duration',            size(S.TimeSignal, 1)/S.SampleFrequency, ...
    'fs',                  S.SampleFrequency, ...
    'internal',            struct('pulse', struct('bkc', [])), ...
    'numberOfChannels',    S.NoChannels, ...
    'samples',             size(S.TimeSignal, 1), ...
    'timeFormat',          'yyyy-mm-dd - HH:MM:SS');

Info.time = datestr(datevec([S.Date, S.Time], [S.DateFormat, S.TimeFormat]), Info.timeFormat); %#ok<DATST>

Info.chNames = {S.ChannelInfo.Name};
% TODO: add DOF to chNames
Info.chUnits = {S.ChannelInfo.Unit};
Info.chSensitivityString = repmat({char.empty()}, 1, S.NoChannels);

Info.internal.pulse.bkc = struct( ...
    'ApplicationName', S.ApplicationName, ...
    'SetupName', S.SetupName, ...
    'TestName', S.TestName, ...
    'XML', S.XML);

for count = 1:S.NoChannels
    unitstr = char(S.ChannelInfo(count).Calibration.Unit);
    val = S.ChannelInfo(count).Calibration.Sensitivity;
    if ~isempty(val)
        if strcmpi(unitstr, 'V/pa')
            Info.chSensitivityString{count} = sprintf('%.8g mV/pa', val * 1e3);
        else
            Info.chSensitivityString{count} = strtrim(sprintf(['%.8g ', unitstr], val));
        end
    end
end
if all(cellfun(@isempty, Info.chSensitivityString, UniformOutput =  true))
    Info = rmfield(Info, 'chSensitivityString');
end

l = struct( ...
    'Info', Info, ...
    'timeSignal', S.TimeSignal);

errorMsg = char.empty();

end


