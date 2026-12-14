classdef UnexpectedFirmware < matlab.hwmgr.internal.hwsetup.TemplateBase
    % UnexpectedFirmware - Screen implementation to let users opt-out of
    % firmware update

    %   Copyright 2018-2025 The MathWorks, Inc.

    properties
        InfoText1
        InfoText2
        UpdateFirmwareCheckbox
    end

    methods
        function obj = UnexpectedFirmware(workflow)
            % Call to class constructor
            obj@matlab.hwmgr.internal.hwsetup.TemplateBase(workflow)
            obj.ContentGrid.RowHeight = {'fit','fit','fit'};
            obj.ContentGrid.ColumnWidth = {'1x'};
            % Set Title
            obj.Title.Text = message('plutoradio:hwsetup:UnexpectedFirmware_Title').getString;

            % Set info text
            obj.InfoText1 = matlab.hwmgr.internal.hwsetup.Label.getInstance(obj.ContentGrid);
            obj.InfoText1.Text = message('plutoradio:hwsetup:UnexpectedFirmware_InfoText1', ...
                getSerialNum(obj.Workflow), ...
                obj.Workflow.CurrentFirmwareVersion, ...
                obj.Workflow.ExpectedFirmwareVersion).getString;
            obj.InfoText1.Color = matlab.hwmgr.internal.hwsetup.util.Color.WHITE;
            obj.InfoText1.Row = 1;

            % Set info text
            obj.InfoText2 = matlab.hwmgr.internal.hwsetup.Label.getInstance(obj.ContentGrid);
            obj.InfoText2.Text = message('plutoradio:hwsetup:UnexpectedFirmware_InfoText2').getString;
            obj.InfoText2.Color = matlab.hwmgr.internal.hwsetup.util.Color.WHITE;
            obj.InfoText2.Row = 2;

            % Set the update firmware checkbox
            obj.UpdateFirmwareCheckbox = matlab.hwmgr.internal.hwsetup.CheckBox.getInstance(obj.ContentGrid);
            obj.UpdateFirmwareCheckbox.Text = message('plutoradio:hwsetup:UnexpectedFirmware_UpdateCheckbox').getString;
            obj.UpdateFirmwareCheckbox.ValueChangedFcn = @obj.checkboxValueChanged;
            obj.UpdateFirmwareCheckbox.Value = true;
            obj.UpdateFirmwareCheckbox.Row = 3;

            % Set the HelpText
            obj.HelpText.WhatToConsider = [...
                message('plutoradio:hwsetup:UnexpectedFirmware_WhatToConsiderInfo', ...
                obj.Workflow.ExpectedFirmwareVersion).getString, ...
                '<br><br>', ...
                message('plutoradio:hwsetup:UnexpectedFirmware_WhatToConsiderRevert', ...
                obj.Workflow.CurrentFirmwareVersion).getString];
            obj.HelpText.AboutSelection = '';
            obj.HelpText.Additional = '';
        end

        function reinit(obj)
            obj.InfoText1.Text = message('plutoradio:hwsetup:UnexpectedFirmware_InfoText1', ...
                getSerialNum(obj.Workflow), ...
                obj.Workflow.CurrentFirmwareVersion, ...
                obj.Workflow.ExpectedFirmwareVersion).getString;
        end

        function out = getPreviousScreenID(obj) %#ok<MANU>
            out = 'plutoradio.internal.hwsetup.ConnectHardware';
        end

        function out = getNextScreenID(obj)
            logMessage(obj, ...
                sprintf('UpdateFirmwareSelected = %d', ...
                obj.Workflow.UpdateFirmwareSelected));

            if obj.Workflow.UpdateFirmwareSelected == true
                out = 'plutoradio.internal.hwsetup.UpdateFirmware';
            else
                out = 'plutoradio.internal.hwsetup.TestConnection';
            end
        end

        function checkboxValueChanged(obj, src, ~)
            if src.Value == true
                obj.Workflow.UpdateFirmwareSelected = true;
            else
                obj.Workflow.UpdateFirmwareSelected = false;
            end
        end
    end
end
