


classdef channel < matlab.mixin.SetGet & matlab.mixin.Copyable

    properties
        Calibration      dataio.pulse.bkc.calibration
        Grounding        char
        HighpassFilter   char
        InputRange       struct
        InputSource      char
        LowpassFilter    char
        Name             char
        PhysicalQuantity char
        Transducer       dataio.pulse.bkc.transducer
        Unit             char
    end

    properties (Hidden = true)
        ChannelId                 char
        ChannelType               char
        EnablePolarizationVoltage logical
        ExternalAmplifierGain     struct
        Interpretation
        Recorded                  logical
        SignalWeighting           char
    end


    methods

        function obj = channel(S)
            arguments (Input)
                S struct = struct.empty()
            end

            arguments (Output)
                obj
            end


            if ~isempty(S)
                obj.importFromXML(S)
            end

        end % end "channel"


        function importFromSequence(obj, S)

            arguments (Input)
                obj
                S struct {mustBeStruct}
            end

            % empty values
            obj.Grounding = char.empty();
            obj.InputRange = struct.empty();
            obj.HighpassFilter = char.empty();
            obj.InputSource = char.empty();
            obj.LowpassFilter = char.empty();
            obj.SignalWeighting = char.empty();

            % actual values
            obj.Name = char(S.NameAttribute);
            obj.PhysicalQuantity = S.Interpretation.Unit.Part.PhysicalQuantity;
            obj.Unit = S.Interpretation.Unit.Part.Text;

            % empty
            obj.Calibration = dataio.pulse.bkc.calibration();

            % empty
            obj.Transducer = dataio.pulse.bkc.transducer();


        end


        function importFromXML(obj, S)

            arguments (Input)
                obj
                S struct {mustBeStruct}
            end


            % direct transfer
            props = { ...
                'Name', ...
                'ChannelId',  ...
                'SignalWeighting', ...
                'ExternalAmplifierGain', ...
                'Grounding', ...
                'HighpassFilter', ...
                'LowpassFilter', ...
                'InputRange', ...
                'InputSource', ...
                'ChannelType', ...
                'Interpretation', ...
                'PhysicalQuantity', ...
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


            % convert from text to logical
            props = { ...
                'EnablePolarizationVoltage', ...
                'Recorded', ...
                };
            for count = 1:numel(props)
                prop = props{count};
                if isprop(obj, prop) && isfield(S, prop)
                    obj.(prop) = strcmpi(S.(prop), 'true');
                else
                    obj.(prop) = logical.empty();
                end
            end


            % extract/update calibration data
            obj.Calibration = dataio.pulse.bkc.calibration(S);


            % extract/update transducer data
            obj.Transducer = dataio.pulse.bkc.transducer(S);


            obj.Unit = strrep(obj.Calibration.Unit, 'V/', char.empty());


        end % end "importFromXML"

    end % end methods


end % end classdef


