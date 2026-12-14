classdef ConnectHardware < matlab.hwmgr.internal.hwsetup.ManualConfiguration
  % ConnectHardware - Screen implementation to enable users to connect
  % the PlutoSDR device to the host
  
  %   Copyright 2017-2025 The MathWorks, Inc.
  
  properties
  end
  
  methods
    function obj = ConnectHardware(varargin)
      % Call to the base class constructor
      obj@matlab.hwmgr.internal.hwsetup.ManualConfiguration(varargin{:});
      obj.ContentGrid.RowHeight = {'fit', '1x'};
      obj.ContentGrid.ColumnWidth = {'1x'};
      % Set the Title Text
      obj.Title.Text = message('plutoradio:hwsetup:ConnectHardwareTitle').getString;
      
      obj.ConfigurationInstructions.Text = ...
        message('plutoradio:hwsetup:ConnectHardware_Instruction').getString;
      obj.ConfigurationInstructions.Row = 1;
      
      % Increase the Height and Width of the Image before setting the
      % ImageFile
      obj.ConfigurationImage.ImageFile = fullfile(obj.Workflow.ResourceDir,...
        'adalm-pluto_connect.png');
      obj.ConfigurationImage.Row = 2;

      if isunix
        if ~ismac
          obj.ConfigurationInstructions.addWidth(15);
        end
      end
      
      % Set the HelpText
      obj.HelpText.WhatToConsider = [...
        message('plutoradio:hwsetup:ConnectHardware_WhatToConsider').getString];
      obj.HelpText.AboutSelection = '';
      obj.HelpText.Additional = '';
      
      if strcmp(obj.Workflow.FirstScreenID, class(obj))
        obj.BackButton.Visible = 'off';
        obj.BackButton.Enable = 'off';
      end

    end
    
    function restoreScreen(obj)
      obj.enableScreen();
    end
    
    function out = getPreviousScreenID(obj) %#ok<MANU>
      switch computer('arch')
        case 'win64'
          out = 'plutoradio.internal.hwsetup.InstallDriverWindows';
        case {'maci64', 'maca64'}
          out = '';
        case 'glnxa64'
          out = 'plutoradio.internal.hwsetup.InstallDriverLinux';
      end
    end
    
    function out = getNextScreenID(obj)
      % Disable next button
      obj.NextButton.Enable = 'off';
      enableNextButtonOnCleanup = onCleanup(@()enableButton(obj.NextButton));
      obj.BusyIndicator.Visible='on';
      obj.BusyIndicator.Text = message('plutoradio:hwsetup:ConnectHardware_SearchingForRadios').getString;

      % Find the connected radio
      evalc('findRadio(obj)');
      obj.BusyIndicator.Text = message('plutoradio:hwsetup:ConnectHardware_CheckingFirmware').getString;


      % Check radio firmware version
      [~, success] = evalc('isFirmwareCompatible(obj.Workflow)');

      logMessage(obj, sprintf('isFirmwareCompatible returned %d', success));
      obj.BusyIndicator.Visible='off';
      if ~success
        obj.Workflow.UpdateFirmwareWorkflow = true;
        out = 'plutoradio.internal.hwsetup.UnexpectedFirmware';
      else
        obj.Workflow.UpdateFirmwareWorkflow = false;
        out = 'plutoradio.internal.hwsetup.TestConnection';
      end
    end   
  end
  
  methods (Access = private)
      function findRadio(obj)
          radios = getConnectedRadios(obj.Workflow.HardwareInterface);
          numRadios = length(radios);
          if numRadios == 0
              error(message('plutoradio:hwsetup:ConnectHardware_NoRadio').getString);
          elseif numRadios > 1
              error(message('plutoradio:hwsetup:ConnectHardware_MoreThanOneRadio').getString);
          else
              if isRadioBusy(obj.Workflow.HardwareInterface, radios.RadioID)
                  error(message('plutoradio:hwsetup:ConnectHardware_RadioBusy', radios.RadioID));
              else
                  setRadioID(obj.Workflow, radios.RadioID);
                  setSerialNum(obj.Workflow, radios.SerialNum);
                  logMessage(obj, ...
                      sprintf('Found radio with ID: %s and SN: %s', ...
                      radios.RadioID, radios.SerialNum));
              end
          end
      end
  end
end



function enableButton(button)
button.Enable = 'on';
end
