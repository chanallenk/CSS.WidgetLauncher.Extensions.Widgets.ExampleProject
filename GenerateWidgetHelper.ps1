<#
.SYNOPSIS
    Generates a new widget template for your Widget Extension project.

.DESCRIPTION
    Creates a complete widget folder structure with all necessary files including:
    - Widget class implementing required interfaces
    - ViewModels (Main and optionally Settings)
    - Views (Main and optionally Settings)
    By default, settings support is included unless -ExcludeSettings is specified.
    
    The script automatically detects the project name by scanning the src folder
    for the WPF project (the one containing a Widgets folder).

.PARAMETER WidgetName
    The name of the new widget to create (e.g., "Weather", "Calculator")

.PARAMETER ExcludeSettings
    Optional switch to exclude settings support from the generated widget

.PARAMETER IncludeRefreshing
    Optional switch to include IRefreshing interface support (default is off)

.EXAMPLE
    .\GenerateWidgetHelper.ps1 -WidgetName "Weather"
    Creates a Weather widget with settings support

.EXAMPLE
    .\GenerateWidgetHelper.ps1 -WidgetName "SimpleCounter" -ExcludeSettings
    Creates a SimpleCounter widget without settings support

.EXAMPLE
    .\GenerateWidgetHelper.ps1 -WidgetName "Clock" -IncludeRefreshing
    Creates a Clock widget with settings and refreshing support

.NOTES
    After running this script:
    1. The widget entry is automatically added to extensions.json
    2. Add the generated files to your .csproj if not auto-included
    3. Build and test the project
#>

param(
    [Parameter(Mandatory=$true, HelpMessage="Enter the name of the widget to create")]
    [string]$WidgetName,
    
    [Parameter(Mandatory=$false, HelpMessage="Exclude settings support from the widget")]
    [switch]$ExcludeSettings,
    
    [Parameter(Mandatory=$false, HelpMessage="Include refreshing interface support in the widget")]
    [switch]$IncludeRefreshing
)

# Show help if requested
if ($WidgetName -eq "-?" -or $WidgetName -eq "-h" -or $WidgetName -eq "--help") {
    Get-Help $MyInvocation.MyCommand.Path -Detailed
    exit 0
}

# Validate widget name
if ([string]::IsNullOrWhiteSpace($WidgetName)) {
    Write-Error "Widget name cannot be empty"
    Get-Help $MyInvocation.MyCommand.Path -Examples
    exit 1
}

# Get the script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcPath = Join-Path $scriptDir "src"

# Auto-detect the project name by finding the WPF project folder (contains Widgets subfolder)
$projectName = $null
$wpfProjectPath = $null

# Look for a folder in src that contains a "Widgets" subfolder (the WPF project)
$srcFolders = Get-ChildItem -Path $srcPath -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike "*.WinUI" }
foreach ($folder in $srcFolders) {
    $widgetsFolderCheck = Join-Path $folder.FullName "Widgets"
    if (Test-Path $widgetsFolderCheck) {
        $projectName = $folder.Name
        $wpfProjectPath = $folder.FullName
        break
    }
}

# Fallback: look for a .csproj file that's not .WinUI
if (-not $projectName) {
    $csprojFiles = Get-ChildItem -Path $srcPath -Filter "*.csproj" -Recurse -ErrorAction SilentlyContinue | 
                   Where-Object { $_.Name -notlike "*.WinUI.csproj" -and $_.Directory.Name -notlike "*.WinUI" }
    if ($csprojFiles) {
        $firstCsproj = $csprojFiles | Select-Object -First 1
        $projectName = $firstCsproj.BaseName
        $wpfProjectPath = $firstCsproj.Directory.FullName
    }
}

if (-not $projectName) {
    Write-Error "Could not auto-detect project name. Ensure the script is in the root of your widget extension project and the src folder contains a WPF project with a Widgets subfolder."
    exit 1
}

Write-Host "Detected project: $projectName" -ForegroundColor Magenta

$widgetsPath = Join-Path $wpfProjectPath "Widgets"
$newWidgetPath = Join-Path $widgetsPath $WidgetName

# Check if widget already exists
if (Test-Path $newWidgetPath) {
    Write-Error "Widget '$WidgetName' already exists at: $newWidgetPath"
    exit 1
}

Write-Host "Creating widget: $WidgetName" -ForegroundColor Green
Write-Host "Location: $newWidgetPath" -ForegroundColor Cyan
if ($ExcludeSettings) {
    Write-Host "Settings: Disabled" -ForegroundColor Cyan
} else {
    Write-Host "Settings: Enabled" -ForegroundColor Cyan
}
if ($IncludeRefreshing) {
    Write-Host "Refreshing: Enabled" -ForegroundColor Cyan
} else {
    Write-Host "Refreshing: Disabled" -ForegroundColor Cyan
}

# Create directory structure
Write-Host "`nCreating directory structure..." -ForegroundColor Yellow
New-Item -ItemType Directory -Path $newWidgetPath -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $newWidgetPath "ViewModels") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $newWidgetPath "Views") -Force | Out-Null

# Create Widget class file
Write-Host "Creating $($WidgetName)Widget.cs..." -ForegroundColor Yellow

# Determine which interfaces to implement
$interfaces = "IWidgetExtension, IExiting, ILog"
if (-not $ExcludeSettings) {
    $interfaces += ", ISettings"
}
if ($IncludeRefreshing) {
    $interfaces += ", IRefreshing"
}

# Build using statements
$usingStatements = @"
using CSS.WidgetExtension.Core;
using CSS.WidgetExtension.Core.Interfaces;
using $projectName.Widgets.$WidgetName.ViewModels;
using System;
using System.Windows;
using Microsoft.Extensions.DependencyInjection;
"@

if (-not $ExcludeSettings) {
    $usingStatements += "`nusing Newtonsoft.Json;"
}

# Build constructor for dependency injection
if (-not $ExcludeSettings) {
    $constructor = @"
        public $($WidgetName)Widget()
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
"@
} else {
    $constructor = @"
        public $($WidgetName)Widget()
        {
            var services = new ServiceCollection();
            
            // Register MainViewModel
            services.AddSingleton<MainViewModel>();
            
            // Register views with their DataContexts
            services.AddTransient<Views.MainUserControl>(sp =>
            {
                var vm = sp.GetRequiredService<MainViewModel>();
                var ctrl = new Views.MainUserControl();
                ctrl.DataContext = vm;
                return ctrl;
            });

            _serviceProvider = services.BuildServiceProvider();
        }
"@
}

# Build refreshing interface implementation
$refreshingImpl = ""
if ($IncludeRefreshing) {
    $refreshingImpl = @"

        public int RefreshInterval => 1;
        public bool RefreshOnBackground => true;
        public bool AllowUserManualRefresh => true;

        public void OnRefresh()
        {
            var mainViewModel = (MainViewModel?)_serviceProvider?.GetService(typeof(MainViewModel));
            mainViewModel?.Refresh();
        }
"@
}

# Build settings interface implementation
$settingsImpl = ""
if (-not $ExcludeSettings) {
    $settingsImpl = @"

        public string GetSaveableData()
        {
            var settings = (SettingsViewModel?)_serviceProvider?.GetService(typeof(SettingsViewModel));
            if (settings == null)
                return string.Empty;

            var data = new { ExampleSetting = settings.ExampleSetting };
            return JsonConvert.SerializeObject(data);
        }

        public FrameworkElement GetSettingsControl()
        {
            // Load current settings into temporary staging area
            var settings = _serviceProvider.GetRequiredService<SettingsViewModel>();
            settings.LoadTempSettings();
            return _serviceProvider.GetRequiredService<Views.SettingsUserControl>();
        }

        public void LoadSavedData(string data)
        {
            if (string.IsNullOrWhiteSpace(data))
                return;

            var settings = (SettingsViewModel?)_serviceProvider?.GetService(typeof(SettingsViewModel));
            if (settings == null)
                return;

            var savedData = JsonConvert.DeserializeObject<dynamic>(data);
            if (savedData?.ExampleSetting != null)
                settings.ExampleSetting = savedData.ExampleSetting;
        }

        // Apply temporary settings to actual settings when user confirms
        public void ConfirmSettings()
        {
            var settings = _serviceProvider.GetRequiredService<SettingsViewModel>();
            settings.ApplySettings();
            
            var mainViewModel = _serviceProvider.GetRequiredService<MainViewModel>();
            mainViewModel.Refresh();
        }

        // Discard temporary settings when user cancels
        public void RejectSettings()
        {
            var settings = _serviceProvider.GetRequiredService<SettingsViewModel>();
            settings.DiscardSettings();
        }
"@
}

$widgetClassContent = @"
$usingStatements

namespace $projectName.Widgets.$WidgetName
{
    public class $($WidgetName)Widget : $interfaces
    {
        private readonly IServiceProvider _serviceProvider;

$constructor
$refreshingImpl
        public Action<string, string> Logger { get; set; }
$settingsImpl
        public FrameworkElement GetWidgetControl()
        {
            return _serviceProvider.GetRequiredService<Views.MainUserControl>();
        }

        public void OnExit()
        {
            // Cleanup code here if needed
        }
    }
}
"@

Set-Content -Path (Join-Path $newWidgetPath "$($WidgetName)Widget.cs") -Value $widgetClassContent

# Create MainViewModel.cs
Write-Host "Creating MainViewModel.cs..." -ForegroundColor Yellow

if (-not $ExcludeSettings) {
    $mainViewModelContent = @"
using CommunityToolkit.Mvvm.ComponentModel;

namespace $projectName.Widgets.$WidgetName.ViewModels
{
    public class MainViewModel : ObservableObject
    {
        private string _displayText;
        private readonly SettingsViewModel _settings;

        public string DisplayText
        {
            get => _displayText;
            set => SetProperty(ref _displayText, value);
        }

        public MainViewModel(SettingsViewModel settings)
        {
            _settings = settings;
            UpdateDisplay();
        }

        public void Refresh()
        {
            UpdateDisplay();
        }

        private void UpdateDisplay()
        {
            // TODO: Implement your widget's display logic here
            DisplayText = `$"$WidgetName Widget";
        }
    }
}
"@
} else {
    $mainViewModelContent = @"
using CommunityToolkit.Mvvm.ComponentModel;

namespace $projectName.Widgets.$WidgetName.ViewModels
{
    public class MainViewModel : ObservableObject
    {
        private string _displayText;

        public string DisplayText
        {
            get => _displayText;
            set => SetProperty(ref _displayText, value);
        }

        public MainViewModel()
        {
            UpdateDisplay();
        }

        public void Refresh()
        {
            UpdateDisplay();
        }

        private void UpdateDisplay()
        {
            // TODO: Implement your widget's display logic here
            DisplayText = `$"$WidgetName Widget";
        }
    }
}
"@
}

Set-Content -Path (Join-Path $newWidgetPath "ViewModels\MainViewModel.cs") -Value $mainViewModelContent

# Create SettingsViewModel.cs (if settings enabled)
if (-not $ExcludeSettings) {
    Write-Host "Creating SettingsViewModel.cs..." -ForegroundColor Yellow
    $settingsViewModelContent = @"
using CommunityToolkit.Mvvm.ComponentModel;

namespace $projectName.Widgets.$WidgetName.ViewModels
{
    public partial class SettingsViewModel : ObservableObject
    {
        // Actual applied setting
        private string _exampleSetting = "Default Value";
        
        // Temporary setting for the settings UI (staging)
        [ObservableProperty]
        private string _tempExampleSetting = "Default Value";

        // Public property that MainViewModel uses
        public string ExampleSetting
        {
            get => _exampleSetting;
            set => SetProperty(ref _exampleSetting, value);
        }

        // Call this when opening settings to sync temp with actual
        public void LoadTempSettings()
        {
            TempExampleSetting = ExampleSetting;
        }

        // Call this to apply temporary settings to actual settings
        public void ApplySettings()
        {
            ExampleSetting = TempExampleSetting;
        }

        // Call this to discard temporary settings
        public void DiscardSettings()
        {
            TempExampleSetting = ExampleSetting;
        }
    }
}
"@

    Set-Content -Path (Join-Path $newWidgetPath "ViewModels\SettingsViewModel.cs") -Value $settingsViewModelContent
}

# Create MainUserControl.xaml
Write-Host "Creating MainUserControl.xaml..." -ForegroundColor Yellow
$mainUserControlXaml = @"
<UserControl x:Class="$projectName.Widgets.$WidgetName.Views.MainUserControl"
             xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"
             xmlns:d="http://schemas.microsoft.com/expression/blend/2008"
             xmlns:local="clr-namespace:$projectName.Widgets.$WidgetName.Views"
             xmlns:vm="clr-namespace:$projectName.Widgets.$WidgetName.ViewModels"
             xmlns:fui="http://chansoftwaresolutions.com/FluidUI"
             mc:Ignorable="d"
             Width="320" Height="180">
    <Viewbox>
        <Grid Width="320" Height="180">
            <fui:FluidBackground Margin="5" CornerRadius="30" DataContext="{Binding}">
                <TextBlock Text="{Binding DisplayText}"
                   TextWrapping="Wrap"
                   VerticalAlignment="Center"
                   HorizontalAlignment="Center"
                   FontSize="32"
                   FontWeight="Bold"
                   Foreground="{DynamicResource ResourceKey=ItemText}"/>
            </fui:FluidBackground>
        </Grid>
    </Viewbox>
</UserControl>
"@

Set-Content -Path (Join-Path $newWidgetPath "Views\MainUserControl.xaml") -Value $mainUserControlXaml

# Create MainUserControl.xaml.cs
Write-Host "Creating MainUserControl.xaml.cs..." -ForegroundColor Yellow
$mainUserControlCs = @"
using System;
using System.Collections.Generic;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Navigation;
using System.Windows.Shapes;

namespace $projectName.Widgets.$WidgetName.Views
{
    /// <summary>
    /// Interaction logic for MainUserControl.xaml
    /// </summary>
    public partial class MainUserControl : UserControl
    {
        public MainUserControl()
        {
            InitializeComponent();
        }
    }
}
"@

Set-Content -Path (Join-Path $newWidgetPath "Views\MainUserControl.xaml.cs") -Value $mainUserControlCs

# Create SettingsUserControl.xaml (if settings enabled)
if (-not $ExcludeSettings) {
    Write-Host "Creating SettingsUserControl.xaml..." -ForegroundColor Yellow
    $settingsUserControlXaml = @"
<UserControl x:Class="$projectName.Widgets.$WidgetName.Views.SettingsUserControl"
             xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"
             xmlns:d="http://schemas.microsoft.com/expression/blend/2008"
             xmlns:local="clr-namespace:$projectName.Widgets.$WidgetName.Views"
             xmlns:vm="clr-namespace:$projectName.Widgets.$WidgetName.ViewModels"
             mc:Ignorable="d"
             d:DesignHeight="250" d:DesignWidth="300">
    <Grid>
        <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
            <TextBlock Text="$WidgetName Settings" FontSize="16" FontWeight="Bold" HorizontalAlignment="Center" Margin="0,0,0,10" Foreground="{DynamicResource ResourceKey=ItemText}"/>
            <TextBlock Text="Configure your $WidgetName widget here" FontSize="12" HorizontalAlignment="Center" Margin="0,0,0,20" Foreground="{DynamicResource ResourceKey=ItemText}"/>
            
            <!-- TODO: Add your settings controls here -->
            <TextBox Text="{Binding TempExampleSetting, Mode=TwoWay}" Width="200" Margin="0,10,0,0" Padding="8"/>
        </StackPanel>
    </Grid>
</UserControl>
"@

    Set-Content -Path (Join-Path $newWidgetPath "Views\SettingsUserControl.xaml") -Value $settingsUserControlXaml

    # Create SettingsUserControl.xaml.cs
    Write-Host "Creating SettingsUserControl.xaml.cs..." -ForegroundColor Yellow
    $settingsUserControlCs = @"
using System;
using System.Collections.Generic;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Documents;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Navigation;
using System.Windows.Shapes;

namespace $projectName.Widgets.$WidgetName.Views
{
    /// <summary>
    /// Interaction logic for SettingsUserControl.xaml
    /// </summary>
    public partial class SettingsUserControl : UserControl
    {
        public SettingsUserControl()
        {
            InitializeComponent();
        }
    }
}
"@

    Set-Content -Path (Join-Path $newWidgetPath "Views\SettingsUserControl.xaml.cs") -Value $settingsUserControlCs
}

# Generate a new GUID for the widget
$newGuid = [Guid]::NewGuid().ToString()

# Update extensions.json
Write-Host "`nUpdating extensions.json..." -ForegroundColor Yellow
$extensionsJsonPath = Join-Path $scriptDir "src\$projectName.WinUI\Public\Definitions\extensions.json"

if (Test-Path $extensionsJsonPath) {
    try {
        $extensionsJson = Get-Content $extensionsJsonPath -Raw | ConvertFrom-Json
        
        # Create new widget entry with ordered properties to match existing format
        $newWidget = [ordered]@{
            SearchTags = @($WidgetName)
            DisplayName = "$WidgetName Widget"
            GuidIdentifier = $newGuid
            Version = "6.0.1"
            Description = "Description for $WidgetName widget"
            AssemblyName = "$projectName.dll"
            MainClass = "$projectName.Widgets.$WidgetName.$($WidgetName)Widget"
            ImagePath = "Assets/WidgetIcons/$($projectName)Icon.png"
            MaximumInstances = 2
            SupportsTransparency = $true
            SupportsSkins = $true
        }
        
        # Add to widgets array
        $extensionsJson.Widgets += $newWidget
        
        # Save back to file with proper 2-space indentation
        $json = $extensionsJson | ConvertTo-Json -Depth 10
        # Convert PowerShell's 4-space indentation to 2-space
        $lines = $json -split "`r`n"
        $formattedLines = foreach ($line in $lines) {
            if ($line -match '^(\s+)(.*)$') {
                $spaces = $matches[1]
                $content = $matches[2]
                $newSpaces = '  ' * ($spaces.Length / 4)
                "$newSpaces$content"
            } else {
                $line
            }
        }
        $formattedJson = $formattedLines -join "`r`n"
        $formattedJson | Set-Content $extensionsJsonPath -Encoding UTF8 -NoNewline
        
        Write-Host "Successfully added widget to extensions.json" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to update extensions.json automatically: $_"
        Write-Host "You will need to manually add the widget entry to extensions.json" -ForegroundColor Yellow
    }
} else {
    Write-Warning "extensions.json not found at: $extensionsJsonPath"
    Write-Host "You will need to manually create or update extensions.json" -ForegroundColor Yellow
}

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "Widget '$WidgetName' created successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host "`nLocation: $newWidgetPath" -ForegroundColor Cyan
Write-Host "`nFiles created:" -ForegroundColor Yellow
Write-Host "  - $($WidgetName)Widget.cs" -ForegroundColor White
Write-Host "  - ViewModels\MainViewModel.cs" -ForegroundColor White
if (-not $ExcludeSettings) {
    Write-Host "  - ViewModels\SettingsViewModel.cs" -ForegroundColor White
}
Write-Host "  - Views\MainUserControl.xaml" -ForegroundColor White
Write-Host "  - Views\MainUserControl.xaml.cs" -ForegroundColor White
if (-not $ExcludeSettings) {
    Write-Host "  - Views\SettingsUserControl.xaml" -ForegroundColor White
    Write-Host "  - Views\SettingsUserControl.xaml.cs" -ForegroundColor White
}

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "NEXT STEPS:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "`n1. Widget GUID Generated: $newGuid" -ForegroundColor Yellow

Write-Host "`n2. (Optional) Add a widget icon:" -ForegroundColor Yellow
Write-Host "   Add your icon to: src\$projectName\Assets\WidgetIcons\" -ForegroundColor White
Write-Host "   Update the 'ImagePath' in extensions.json to point to your icon" -ForegroundColor White
Write-Host "   Current default: Assets/WidgetIcons/$($projectName)Icon.png" -ForegroundColor White

Write-Host "`n3. Customize your widget:" -ForegroundColor Yellow
Write-Host "   - Edit MainViewModel.cs to implement your widget logic" -ForegroundColor White
if (-not $ExcludeSettings) {
    Write-Host "   - Edit SettingsViewModel.cs to add your settings properties" -ForegroundColor White
}
Write-Host "   - Edit MainUserControl.xaml to design your widget UI" -ForegroundColor White
if (-not $ExcludeSettings) {
    Write-Host "   - Edit SettingsUserControl.xaml to design your settings UI" -ForegroundColor White
}

Write-Host "`n4. Review the generated extensions.json entry and adjust as needed" -ForegroundColor Yellow

Write-Host "`n5. Build and run the $projectName.WinUI project (x64)" -ForegroundColor Yellow

Write-Host "`n========================================`n" -ForegroundColor Green
