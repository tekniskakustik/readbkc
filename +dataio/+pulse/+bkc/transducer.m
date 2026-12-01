


classdef transducer < matlab.mixin.SetGet & matlab.mixin.Copyable

    properties
        Description  char
        Family       char
        Manufacturer char
        Name         char
        SerialNumber int64 = 0
        Type         char
    end


    methods

        function obj = transducer(S)
            arguments (Input)
                S struct = struct.empty()
            end

            arguments (Output)
                obj
            end


            if ~isempty(S)
                obj.importFromXML(S)
            end

        end % end "transducer"


        function importFromXML(obj, S)

            if isfield(S, 'TransducerDescription')
                obj.Description = S.TransducerDescription;
            else
                obj.Description = char.empty();
            end
            if isfield(S, 'TransducerFamily')
                obj.Family = S.TransducerFamily;
            else
                obj.Family = char.empty();
            end
            if isfield(S, 'TransducerManufacturer')
                obj.Manufacturer = obj.convertManufacturerName(S.TransducerManufacturer);
            else
                obj.Manufacturer = char.empty();
            end
            if isfield(S, 'TransducerName')
                obj.Name = S.TransducerName;
            else
                obj.Name = char.empty();
            end
            if isfield(S, 'TransducerSerialNumber') && ~isempty(S.TransducerSerialNumber) && isnumeric(S.TransducerSerialNumber)
                obj.SerialNumber = S.TransducerSerialNumber;
            else
                obj.SerialNumber = 0;
            end
            if isfield(S, 'TransducerType')
                obj.Type = S.TransducerType;
            else
                obj.Type = char.empty();
            end

        end % end "importFromXML"

    end % end methods


    methods (Static = true)

        function y = convertManufacturerName(str)

            arguments (Input)
                str char
            end

            arguments (Output)
                y char
            end


            if any(strcmpi(str, {'BrÃ¼el & KjÃ¦r', 'B&K'}))
                y = ['Br', 252, 'el & Kj', 230, 'r'];
            else
                y = str;
            end

        end % "convertManufacturerName"

    end % end static methods

end % end classdef


