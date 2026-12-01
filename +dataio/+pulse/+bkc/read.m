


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
    idx_seek = strfind(str, '</Storage>');
    idx_init = strfind(str, '<?xml');
    if ~isempty(idx_seek) && ~isempty(idx_init)
        idx_seek = uint32(idx_seek(1) + 9); % numel('</Storage>')-1 = 9
        idx_init = uint32(idx_init(1));
        is_done = true;
    end


    if ~is_done
        y = 'Failed to parse XML part of BKC file.';
        fclose(fid);
        return
    end


    temp_filepath = [tempname(), '.XML'];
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

    for count_clock = 1:numel(y.XML.ClockSource)

        clock_source = y.XML.ClockSource(count_clock);

        % date/time
        if ~isa(clock_source.Table(1).StartTime.DateTimeUtc, 'datetime') && ~contains(clock_source.Table(1).StartTime.DateTimeUtc, '.')
            dateformat = 'yyyy-MM-dd''T''HH:mm:ssZ';
        else
            dateformat = 'yyyy-MM-dd''T''HH:mm:ss.SSSSSSSZ';
        end
        try
            if isfield(clock_source.Table(1).StartTime, 'TimeZone')
                timezone = char(clock_source.Table(1).StartTime.TimeZone);
                if strcmpi(timezone, 'W. Europe Standard Time')
                    timezone = 'Europe/Stockholm';
                end
            else
                timezone = 'local';
            end
            time_start = datetime(clock_source.Table(1).StartTime.DateTimeUtc, InputFormat = dateformat, TimeZone = timezone);
        catch
            time_start = datetime(clock_source.Table(1).StartTime.DateTimeUtc, InputFormat = dateformat, TimeZone = 'local');
        end
        y.Date = datestr(time_start, y.DateFormat);
        y.Time = datestr(time_start, y.TimeFormat);


        % version
        if isfield(y.XML, 'VersionAttribute') && isnumeric(y.XML.VersionAttribute)
            y.Version = y.XML.VersionAttribute;
        else
            y.Version = 0;
        end

        bool_sequence = false(1, numel(clock_source.Table(1).Sequence));
        for count = 1:numel(bool_sequence)
            if isfield(clock_source.Table(1).Sequence(count).General, 'IsPrimaryData')
                bool_sequence(count) = strcmpi(clock_source.Table(1).Sequence(count).General.IsPrimaryData, 'true');
            end
        end
        idxs_sequence = find(bool_sequence);

        if isempty(idxs_sequence)
            continue
        end

        if ~isfield(y.XML, 'MeasurementChain') || ...
                ~isequal(arrayfun(@(S) char(S.ChannelInformation.SignalName), clock_source.Table(1).Sequence(bool_sequence), UniformOutput = false), arrayfun(@(S) char(S.Name), y.XML.MeasurementChain.Configuration.Signals.Signal, UniformOutput = false))

            num_chs = numel(idxs_sequence);
            for count = num_chs:-1:1
                y.ChannelInfo(count) = dataio.pulse.bkc.channel();
                y.ChannelInfo(count).importFromSequence(clock_source.Table(1).Sequence(idxs_sequence(count)))
            end
        else
            for count = numel(y.XML.MeasurementChain.Configuration.Signals.Signal):-1:1
                y.ChannelInfo(count) = dataio.pulse.bkc.channel(y.XML.MeasurementChain.Configuration.Signals.Signal(count));
            end
            num_chs = y.NoChannels;
        end


        % get dataformat
        y.DataType = lower(clock_source.Table(1).Sequence(idxs_sequence(1)).DataTypeAttribute);


        % get sample rate
        if isfield(clock_source.Table(1).Sequence(idxs_sequence(1)), 'ChannelInformation')
            y.SampleFrequency = 231211008000/clock_source.Table(1).Sequence(idxs_sequence(1)).ChannelInformation.SamplingPeriod;
        else
            idx_timespan = find(strcmpi(arrayfun(@(A) char(A.DataTypeAttribute), clock_source.Table(1).Sequence, UniformOutput = false), 'BKTimeSpan'), 1);
            y.SampleFrequency = 231211008000/clock_source.Table(1).Sequence(idx_timespan).IndexMapping.LinearDelta;
        end


        if any(strcmpi(y.DataType, {'single', 'double'}))
            dataformat = [y.DataType, '=>', y.DataType];
            K = ones(1, num_chs);
        else
            if strcmpi(y.DataType, 'int24')
                dataformat = 'bit24=>double';
            else
                dataformat = [y.DataType, '=>double'];
            end
            K = ones(1, num_chs);
            for count = 1:num_chs
                K(count) = clock_source.Table(1).Sequence(idxs_sequence(count)).Interpretation.Scale;
            end
        end


        % get binary header
        fseek(fid, idx_seek, 'bof');
        target = uint8([77, 60, 43, 26]); % key component seems to be [60, 43] '<+'
        start_found = false;
        count = uint32(0);
        while ~start_found && count < 480
            do_continue = false;
            for idx = 1:numel(target)
                count = count + 1;
                val = fread(fid, 1, 'uint8=>uint8');
                if val ~= target(idx)
                    do_continue = true;
                    break
                end
            end
            if do_continue
                continue
            end
            start_found = true;
        end
        if ~start_found
            error('dataio:pulse:bkc:read:binary_data_read_error', 'Can''t find binary header in BKC-file.')
        end
        y.header = fread(fid, 7+5*num_chs, 'uint32=>uint32');


        num_values = y.header(4);


        if num_chs == 1
            y.TimeSignal = fread(fid, [num_values, 1], dataformat) * K;
        else
            num_per_block = y.header(6);
            y.TimeSignal = zeros(num_values, num_chs, class(y.TimeSignal));
            count_val = uint32(1);
            while count_val < num_values && ~feof(fid)
                if num_values-count_val+1 < num_per_block
                    num_per_block = num_values-count_val+1;
                end
                y.TimeSignal(count_val:count_val+num_per_block-1, 1:num_chs) = fread(fid, [num_per_block, num_chs], dataformat) .* K;
                count_val = count_val + num_per_block;
            end
        end

        break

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


