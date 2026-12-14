classdef InstallDriver < matlab.hwmgr.internal.hwsetup.TemplateBase

    %   Copyright 2017-2025 The MathWorks, Inc.

    properties
        InfoText1
        InfoText2
        InfoText3
    end

    methods
        function obj = InstallDriver(varargin)
            obj@matlab.hwmgr.internal.hwsetup.TemplateBase(varargin{:});

            obj.Workflow.InstallDriverWorkflow = true;

            parentContainer = obj.ContentGrid;
            obj.ContentGrid.RowHeight = {'fit','fit','fit'};
            obj.ContentGrid.ColumnWidth = {'1x'};

            obj.InfoText1 = matlab.hwmgr.internal.hwsetup.Label.getInstance(parentContainer);
            obj.InfoText1.Row = 1;
            obj.InfoText1.Text = '';
            obj.InfoText1.Color = matlab.hwmgr.internal.hwsetup.util.Color.WHITE;

            obj.InfoText2 = matlab.hwmgr.internal.hwsetup.Label.getInstance(parentContainer);
            obj.InfoText2.Row = 2;
            obj.InfoText2.Text = '';
            obj.InfoText2.Color = matlab.hwmgr.internal.hwsetup.util.Color.WHITE;

            obj.InfoText3 = matlab.hwmgr.internal.hwsetup.Label.getInstance(parentContainer);
            obj.InfoText3.Row = 3;
            obj.InfoText3.Text = '';
            obj.InfoText3.Color = matlab.hwmgr.internal.hwsetup.util.Color.WHITE;

            obj.HelpText.AboutSelection = '';
            obj.HelpText.WhatToConsider = '';

            if strcmp(obj.Workflow.FirstScreenID, class(obj))
                obj.BackButton.Visible = 'off';
                obj.BackButton.Enable = 'off';
            end
        end

        function restoreScreen(obj)
            obj.enableScreen();
        end
    end

    methods (Access = protected, Abstract)
        status = installDriverImpl(obj)
    end

    methods (Access = protected)
        function installDriver(obj)
            obj.disableScreen();
            restoreOnCleanup = onCleanup(@obj.restoreScreen);

            obj.BusyIndicator.Visible = 'on';
            obj.BusyIndicator.Text = 'Checking drivers';

            [status,msg] = installDriverImpl(obj);

            if status
                error(message('plutoradio:hwsetup:DriverInstallFailed', msg));
            end

            refocus(obj.Workflow);
        end

        function out = getNextScreenIDImpl(obj)
            out = 'plutoradio.internal.hwsetup.ConnectHardware';
            installDriver(obj);
        end
    end
end
