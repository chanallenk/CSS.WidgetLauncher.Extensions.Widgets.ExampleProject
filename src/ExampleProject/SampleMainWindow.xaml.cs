using System;
using System.Windows;

namespace ExampleProject
{
    public partial class SampleMainWindow : Window
    {
        public SampleMainWindow()
        {
            InitializeComponent();
        }

        private void Window_Loaded(object sender, RoutedEventArgs e)
        {
            var control = App.PrimaryWidget.GetWidgetControl();
            WidgetContainer.Content = control;
            
            System.Diagnostics.Debug.WriteLine("[MainWindow] Widget control loaded");
        }
    }
}
