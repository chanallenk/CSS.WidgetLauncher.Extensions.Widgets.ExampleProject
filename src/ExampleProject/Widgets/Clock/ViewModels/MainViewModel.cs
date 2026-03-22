using CommunityToolkit.Mvvm.ComponentModel;
using System;
using System.Windows.Threading;

namespace ExampleProject.Widgets.Clock.ViewModels
{
    public class MainViewModel : ObservableObject
    {
        private string _currentTime;
        private DispatcherTimer _timer;
        private readonly SettingsViewModel _settings;

        public string CurrentTime
        {
            get => _currentTime;
            set => SetProperty(ref _currentTime, value);
        }

        public MainViewModel(SettingsViewModel settings)
        {
            _settings = settings;
            UpdateTime();
            _timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
            _timer.Tick += (s, e) => UpdateTime();
            _timer.Start();
        }

        public void RefreshFormat()
        {
            UpdateTime();
        }

        private void UpdateTime()
        {
            var format = _settings.Is24Hour ? "HH:mm:ss" : "hh:mm:ss tt";
            CurrentTime = DateTime.Now.ToString(format);
        }
    }
}
