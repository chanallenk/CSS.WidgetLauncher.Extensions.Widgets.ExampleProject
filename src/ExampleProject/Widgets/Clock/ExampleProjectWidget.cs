using CSS.WidgetExtension.Core;
using CSS.WidgetExtension.Core.Interfaces;
using ExampleProject.Widgets.Clock.ViewModels;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Text;
using System.Windows;
using Microsoft.Extensions.DependencyInjection;

namespace ExampleProject.Widgets.Clock
{
    public class ExampleProjectWidget : IWidgetExtension, ISettings, IExiting, IRefreshing, ILog
    {
        private readonly IServiceProvider _serviceProvider;

        public ExampleProjectWidget()
        {
            var services = new ServiceCollection();

            // Register shared SettingsViewModel as singleton so MainViewModel can reference it
            services.AddSingleton<SettingsViewModel>();
            
            // Register MainViewModel with SettingsViewModel injected
            services.AddSingleton<MainViewModel>();
            
            // Register views with their DataContexts
            services.AddTransient<Views.MainUserControl>(sp =>
            {
                var vm = sp.GetRequiredService<MainViewModel>();
                var ctrl = new Views.MainUserControl();
                ctrl.DataContext = vm;
                return ctrl;
            });
            
            services.AddTransient<Views.SettingsUserControl>(sp =>
            {
                var vm = sp.GetRequiredService<SettingsViewModel>();
                var ctrl = new Views.SettingsUserControl();
                ctrl.DataContext = vm;
                return ctrl;
            });

            _serviceProvider = services.BuildServiceProvider();
        }

        public int RefreshInterval => 1;
        public bool RefreshOnBackground => true;
        public bool AllowUserManualRefresh => true;

        public Action<string, string> Logger { get; set; }

        public string GetSaveableData()
        {
            var settings = (SettingsViewModel?)_serviceProvider?.GetService(typeof(SettingsViewModel));
            if (settings == null)
                return string.Empty;

            var data = new { Is24Hour = settings.Is24Hour };
            return JsonConvert.SerializeObject(data);
        }

        public FrameworkElement GetSettingsControl()
        {
            // Load current settings into temporary staging area
            var settings = _serviceProvider.GetRequiredService<SettingsViewModel>();
            settings.LoadTempSettings();
            return _serviceProvider.GetRequiredService<Views.SettingsUserControl>();
        }

        public FrameworkElement GetWidgetControl()
        {
            return _serviceProvider.GetRequiredService<Views.MainUserControl>();
        }

        public void LoadSavedData(string data)
        {
            if (string.IsNullOrWhiteSpace(data))
                return;

            var settings = (SettingsViewModel?)_serviceProvider?.GetService(typeof(SettingsViewModel));
            if (settings == null)
                return;

            var savedData = JsonConvert.DeserializeObject<dynamic>(data);
            if (savedData?.Is24Hour != null)
                settings.Is24Hour = savedData.Is24Hour;
        }

        // Apply temporary settings to actual settings when user confirms
        public void ConfirmSettings()
        {
            var settings = _serviceProvider.GetRequiredService<SettingsViewModel>();
            settings.ApplySettings();
            
            var mainViewModel = _serviceProvider.GetRequiredService<MainViewModel>();
            mainViewModel.RefreshFormat();
        }

        public void OnExit()
        { }

        public void OnRefresh()
        { }

        // Discard temporary settings when user cancels
        public void RejectSettings()
        {
            var settings = _serviceProvider.GetRequiredService<SettingsViewModel>();
            settings.DiscardSettings();
        }
    }
}
