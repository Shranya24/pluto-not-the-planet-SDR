classdef SetupComplete < matlab.hwmgr.internal.hwsetup.LaunchExamples
  %SetupComplete This is a PlutoSDR HSP specific implementation of a
  %Launch Examples screen. This screen will be displayed at the end of
  %the PlutoSDR HSP Setup to give the installer an option to open the
  %examples page for PlutoSDR HSP.
  
  % Copyright 2017-2025 The MathWorks, Inc.
  
  methods
    function obj = SetupComplete(workflow)
      obj@matlab.hwmgr.internal.hwsetup.LaunchExamples(workflow);
      obj.customizeScreen();
    end
    
    function id = getPreviousScreenID(~)
      id = 'plutoradio.internal.hwsetup.TestConnection';
    end
    
    function customizeScreen(obj)
      obj.Description.Text = message('plutoradio:hwsetup:SetupCompleteDescription').getString;
      obj.Description.Row = 1;
      
      %if the LaunchCheckbox is empty then there are no examples to
      %display. Set the ShowExamples property as is appropriate.
      if ~isempty(obj.LaunchCheckbox)
        obj.LaunchCheckbox.Row = 2;
        obj.LaunchCheckbox.ValueChangedFcn = @obj.checkboxCallback;
        obj.LaunchCheckbox.Value=obj.Workflow.ShowExamples;
      else
        obj.Workflow.ShowExamples = false;
      end
      
    end
  end
  
  methods(Access = 'private')
    function checkboxCallback(obj, src, ~)
      obj.Workflow.ShowExamples = src.Value;
    end
  end
  
end

