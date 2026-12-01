


classdef calibration < matlab.mixin.SetGet & matlab.mixin.Copyable

    properties
        Date char
        Gain double
        Offset double
        Sensitivity double
        Unit char
    end


    properties (Constant = true)
        DateFormat = 'yyyy-mm-dd'
    end


    methods

        function obj = calibration(S)

            arguments (Input)
                S struct = struct.empty()
            end

            arguments (Output)
                obj
            end


            if ~isempty(S)
                obj.importFromXML(S)
            end

        end % end "calibration"


        function importFromXML(obj, S)

            try
                if isfield(S, 'CalibrationDateTime') && ~isempty(S.CalibrationDateTime)
                    if isa(S.CalibrationDateTime, 'datetime')
                        obj.Date = datestr(S.CalibrationDateTime, obj.DateFormat);
                    elseif isa(S.CalibrationDateTime, 'matlab.io.struct.internal.read.DatetimeWrapper')
                        obj.Date = char.empty();
                    elseif ~isempty(char(S.CalibrationDateTime))
                        obj.Date = datestr(datetime(S.CalibrationDateTime, InputFormat = 'yyyy-MM-dd''T''HH:mm:ss.SSS'), obj.DateFormat);
                    else
                        obj.Date = char.empty();
                    end
                else
                    obj.Date = char.empty();
                end
            catch
                obj.Date = char.empty();
            end
            if isfield(S, 'CalibrationGain')
                obj.Gain = S.CalibrationGain;
            else
                obj.Gain = 1;
            end
            if isfield(S, 'CalibrationOffset')
                obj.Offset = S.CalibrationOffset;
            else
                obj.Offset = 0;
            end
            if isfield(S, 'CalibrationSensitivity') && isfield(S.CalibrationSensitivity, 'Text')
                obj.Sensitivity = S.CalibrationSensitivity.Text;
                obj.Unit = S.CalibrationSensitivity.UnitAttribute;
            else
                obj.Sensitivity = 1;
                obj.Unit = char.empty();
            end

        end % end "importFromXML"

    end % end methods

end % end classdef


