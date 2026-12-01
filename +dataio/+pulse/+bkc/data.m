


classdef data < matlab.mixin.SetGet & matlab.mixin.Copyable

    properties (Dependent = true)
        NoChannels uint32
    end

    properties
        ApplicationName char
        ChannelInfo     dataio.pulse.bkc.channel
        DataType        char
        Date            char
        SampleFrequency double = 1
        SetupName       char
        TestName        char
        Time            char
        TimeSignal      single
        Version         int32
        XML             struct
    end

    properties (Constant = true)
        DateFormat char = 'yyyy-mm-dd'
        TimeFormat char = 'HH:MM:SS.FFF'
    end

    properties (Hidden = true)
        header uint32
    end


    methods

        function y = get.NoChannels(obj)

            arguments (Input)
                obj
            end

            arguments (Output)
                y uint32
            end


            y = numel(obj.ChannelInfo);

        end


        function set.XML(obj, S)

            arguments (Input)
                obj
                S struct
            end


            props = { ...
                'ApplicationName', ...
                'SetupName', ...
                'TestName',
                };
            for count = 1:numel(props)
                prop = props{count};
                if isprop(obj, prop) && isfield(S, prop)
                    if isstruct(obj.(prop)) && isstring(S.(prop))
                        obj.(prop) = struct();
                    else
                        obj.(prop) = S.(prop);
                    end
                else
                    switch class(obj.(prop))
                        case 'char'
                            obj.(prop) = char.empty();

                        case 'struct'
                            obj.(prop) = struct.empty();

                        otherwise
                            obj.(prop) = [];

                    end
                end
            end

            obj.XML = S;

        end

    end

end


