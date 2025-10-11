


function [success, y] = read(filepath)

arguments (Input)
    filepath char {mustBeFile}
end

arguments (Output)
    success logical
    y
end


success = false;

fid = fopen(filepath, 'r', 'l');
if fid < 0 % failed to open file
    y = 'Failed to open BKC file.';
    return
end

y = dataio.pulse.bkc.data(); % get empty data object

try
    is_done = false;


    str = fread(fid, [1, 5242880], 'uint8=>uint8'); % use first 5 MB
    idx_seek = strfind(str, uint8('</Storage>'));
    idx_init = strfind(str, uint8('<?xml'));
    if ~isempty(idx_seek) && ~isempty(idx_init)
        idx_seek = typecast(str(44+(1:4)), 'uint32');
        idx_init = idx_init(1);
        is_done = true;
    end


    if ~is_done
        y = 'Failed to parse XML part of BKC file.';
        fclose(fid);
        return
    end


    temp_filepath = [tempname, '.XML'];
    fid_xml = fopen(temp_filepath, 'W');
    if fid_xml < 0 % failed to open file
        y = 'Failed to open temporary XML file.';
        fclose(fid);
        return
    end


    fwrite(fid_xml, str(idx_init:idx_seek), 'uint8');
    fclose(fid_xml);


    y.XML = readstruct(temp_filepath);
    delete(temp_filepath)


    % date/time
    if ~isa(y.XML.ClockSource.Table(1).StartTime.DateTimeUtc, 'datetime') && ~contains(y.XML.ClockSource.Table(1).StartTime.DateTimeUtc, '.')
        dateformat = 'yyyy-MM-dd''T''HH:mm:ss''Z''';
    else
        dateformat = 'yyyy-MM-dd''T''HH:mm:ss.SSSSSSS''Z''';
    end
    try
        timezone = char(y.XML.ClockSource.Table(1).StartTime.TimeZone);
        if strcmpi(timezone, 'W. Europe Standard Time')
            timezone = 'Europe/Stockholm';
        end
        time_start = datetime(y.XML.ClockSource.Table(1).StartTime.DateTimeUtc, InputFormat = dateformat, TimeZone = timezone);
    catch
        time_start = datetime(y.XML.ClockSource.Table(1).StartTime.DateTimeUtc, InputFormat = dateformat, TimeZone = 'local');
    end
    y.Date = datestr(time_start, y.DateFormat);
    y.Time = datestr(time_start, y.TimeFormat);


    % version
    if isfield(y.XML, 'VersionAttribute') && isnumeric(y.XML.VersionAttribute)
        y.Version = y.XML.VersionAttribute;
    else
        y.Version = 0;
    end

    bool_sequence = false(1, numel(y.XML.ClockSource.Table(1).Sequence));
    for count = 1:numel(bool_sequence)
        if isfield(y.XML.ClockSource.Table(1).Sequence(count).General, 'IsPrimaryData')
            bool_sequence(count) = strcmpi(y.XML.ClockSource.Table(1).Sequence(count).General.IsPrimaryData, 'true');
        end
    end
    idxs_sequence = find(bool_sequence);
    if ~isfield(y.XML, 'MeasurementChain') || ...
            ~isequal(arrayfun(@(S) char(S.ChannelInformation.SignalName), y.XML.ClockSource.Table(1).Sequence(bool_sequence), UniformOutput = false), arrayfun(@(S) char(S.Name), y.XML.MeasurementChain.Configuration.Signals.Signal, UniformOutput = false))

        num_chs = numel(idxs_sequence);
        for count = num_chs:-1:1
            y.ChannelInfo(count) = dataio.pulse.bkc.channel();
            y.ChannelInfo(count).importFromSequence(y.XML.ClockSource.Table(1).Sequence(idxs_sequence(count)))
        end
    else
        for count = numel(y.XML.MeasurementChain.Configuration.Signals.Signal):-1:1
            y.ChannelInfo(count) = dataio.pulse.bkc.channel(y.XML.MeasurementChain.Configuration.Signals.Signal(count));
        end
        num_chs = y.NoChannels;
    end


    % dataformat & sampling rate
    y.DataType = lower(y.XML.ClockSource.Table(1).Sequence(idxs_sequence(1)).DataTypeAttribute);
    if isfield(y.XML.ClockSource.Table(1).Sequence(idxs_sequence(1)), 'ChannelInformation')
        y.SampleFrequency = 231211008000/y.XML.ClockSource.Table(1).Sequence(idxs_sequence(1)).ChannelInformation.SamplingPeriod;
    else
        idx_timespan = find(strcmpi(arrayfun(@(A) char(A.DataTypeAttribute), y.XML.ClockSource.Table(1).Sequence, UniformOutput = false), 'BKTimeSpan'), 1);
        y.SampleFrequency = 231211008000/y.XML.ClockSource.Table(1).Sequence(idx_timespan).IndexMapping.LinearDelta;
    end


    if any(strcmpi(y.DataType, {'single', 'double'}))
        dataformat = [y.DataType, '=>', y.DataType];
        K = ones(1, num_chs);
    else
        dataformat = [y.DataType, '=>double'];
        K = ones(1, num_chs);
        for count = 1:num_chs
            K(count) = y.XML.ClockSource.Table(1).Sequence(idxs_sequence(count)).Interpretation.Scale;
        end
    end


    % get binary header
    fseek(fid, idx_seek, 'bof');
    magic_number = int32(0);
    count = int32(0);
    target = 439041101;
    while magic_number ~= int32(target) && count < 120
        count = count + 1;
        magic_number = fread(fid, 1, 'int32=>int32');
    end
    if magic_number ~= int32(target)
        error('dataio:pulse:bkc:read:binary_data_read_error', 'Can''t find binary header in BKC-file.')
    end
    y.header = fread(fid, 7+5*num_chs, 'int32=>int32');
    y.header = [magic_number; y.header];

    num_per_block = uint64(y.header(7));
    num_values = uint64(y.header(5));
    y.TimeSignal = zeros(num_values, num_chs, class(y.TimeSignal));
    count_val = uint64(1);
    while count_val < num_values && ~feof(fid)
        if num_values-count_val+1 < num_per_block
            num_per_block = num_values-count_val+1;
        end
        y.TimeSignal(count_val:count_val+num_per_block-1, 1:num_chs) = fread(fid, [num_per_block, num_chs], dataformat) .* K;
        count_val = count_val + num_per_block;
    end


    fclose(fid);


    success = true;


catch err
    try
        fclose(fid);
    catch
    end
    rethrow(err)

end


end


