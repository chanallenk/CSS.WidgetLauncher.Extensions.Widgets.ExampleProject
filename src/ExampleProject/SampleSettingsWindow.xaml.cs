using System;
using System.Windows;

namespace ExampleProject
{
    public partial class SampleSettingsWindow : Window
    {
        public SampleSettingsWindow()
        {
            InitializeComponent();
        }

        private void Window_Loaded(object sender, RoutedEventArgs e)
        {
            var control = App.PrimaryWidget.GetSettingsControl();
            SettingsContainer.Child = control;
            
            System.Diagnostics.Debug.WriteLine("[SettingsWindow] Settings control loaded");
        }

        private void OkButton_Click(object sender, RoutedEventArgs e)
        {
            System.Diagnostics.Debug.WriteLine("[SettingsWindow] OK clicked - Confirming settings");
            App.PrimaryWidget.ConfirmSettings();
            
            var savedData = App.PrimaryWidget.GetSaveableData();
            System.Diagnostics.Debug.WriteLine($"[SettingsWindow] Saved data: {savedData}");
            
            MessageBox.Show("Settings confirmed!\nCheck the Main Window to see if the clock format changed.", "Settings Confirmed");
        }

        private void CancelButton_Click(object sender, RoutedEventArgs e)
        {
            System.Diagnostics.Debug.WriteLine("[SettingsWindow] Cancel clicked - Rejecting settings");
            App.PrimaryWidget.RejectSettings();
            
            MessageBox.Show("Settings cancelled!\nChanges were discarded.", "Settings Cancelled");
        }
    }
}
