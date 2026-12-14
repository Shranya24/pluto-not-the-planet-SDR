classdef SDRTxPluto< comm.plutoradio.tx
%   Run "doc comm.SDRTxPluto" for more information.

 
%   Copyright 2016-2026 The MathWorks, Inc.

    methods
        function out=SDRTxPluto
        end

        function out=infoImpl(~) %#ok<STOUT>
            %info Return characteristic information about the ADALM-PLUTO transmitter
            %   S = info(TX) returns a structure containing characteristic
            %   information, S, about the ADALM-PLUTO transmitter.  If the receiver object
            %   can connect to the radio, the structure has the following fields:
            %
            %   Status                  - Character vector stating 'Full information'
            %   CenterFrequency         - Actual center frequency, in Hz
            %   BasebandSampleRate      - Actual baseband sample rate, in sps
            %   SerialNum               - Character vector of the device's serial number
            %   Gain                    - Actual gain, in dB (only if the GainSource
            %                             property is 'Manual')
            %   RadioFirmwareVersion    - String of the firmware version loaded on the
            %                             device
            %   ExpectedFirmwareVersion - String of the expected firmware version to be
            %                             loaded on the device
            %   HardwareVersion         - String of the PCB version along with the
            %                             model variant (if exists)
            %
            %   If the ShowAdvancedProperties property is true, the structure has
            %   the following additional field:
            %
            %   FrequencyCorrection - Frequency correction, in ppm
            %
            %   If the transmitter object cannot connect with the radio, the structure
            %   has only the following field:
            %
            %   Status - Character vector stating 'No connection with device'
        end

        function out=processTunedPropertiesImpl(~) %#ok<STOUT>
        end

        function out=setupImpl(~) %#ok<STOUT>
        end

        function out=writeXOCorrectionValue(~) %#ok<STOUT>
        end

    end
    properties
        FrequencyCorrection;

    end
end
