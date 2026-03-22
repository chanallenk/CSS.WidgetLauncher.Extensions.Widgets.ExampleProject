using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using System;
using System.Collections.Generic;
using System.Text;

namespace ExampleProject.Widgets.Clock.ViewModels
{
    public partial class SettingsViewModel : ObservableObject
    {
        // Actual applied setting
        private bool _is24Hour = true;
        
        // Temporary setting for the settings UI (staging)
        [ObservableProperty]
        private bool _tempIs24Hour = true;

        // Public property that MainViewModel uses
        public bool Is24Hour
        {
            get => _is24Hour;
            set => SetProperty(ref _is24Hour, value);
        }

        [RelayCommand]
        private void ToggleFormat()
        {
            TempIs24Hour = !TempIs24Hour;
        }

        // Call this when opening settings to sync temp with actual
        public void LoadTempSettings()
        {
            TempIs24Hour = Is24Hour;
        }

        // Call this to apply temporary settings to actual settings
        public void ApplySettings()
        {
            Is24Hour = TempIs24Hour;
        }

        // Call this to discard temporary settings
        public void DiscardSettings()
        {
            TempIs24Hour = Is24Hour;
        }
    }
}
