using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;

namespace ExampleProject
{
    /// <summary>
    /// Interaction logic for App.xaml
    /// </summary>
    public partial class App : Application
    {
        public static Widgets.Clock.ExampleProjectWidget PrimaryWidget { get; private set; }

        private void Application_Startup(object sender, StartupEventArgs e)
        {
            // Create a single shared widget instance
            PrimaryWidget = new();
            PrimaryWidget.Logger = (title, msg) => System.Diagnostics.Debug.WriteLine($"[Widget] {title}: {msg}");

            var mainWindow = new SampleMainWindow();
            mainWindow.Show();

            var settingsWindow = new SampleSettingsWindow();
            settingsWindow.Show();
        }
    }
}
