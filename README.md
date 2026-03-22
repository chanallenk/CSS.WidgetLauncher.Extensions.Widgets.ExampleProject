# Widget Launcher Extension - Development Guide

This guide provides instructions for .NET developers to build custom widget extensions for **[Widget Launcher](https://apps.microsoft.com/detail/9wzdncrdqfbt)** by Chan Software (CSS).

## Quick Start

Get started quickly by installing this template and creating a new widget extension:

### Install the Template

```powershell
# Install from NuGet
dotnet new install CSS.WidgetExtension.Template

# Or install from a local .nupkg file (if cloned and pack BuildPackage.csproj)
dotnet new install path\to\CSS.WidgetExtension.Template.6.0.0.nupkg
```

### Create a New Extension

```powershell
# Create a new widget extension project
dotnet new CSS.Widget.Extension -n MyWidgetExtension

# Navigate to your new project
cd MyWidgetExtension
```

### Build and Run

Ensure [Widget Launcher](https://apps.microsoft.com/detail/9wzdncrdqfbt) is installed. Then go to settings and enable "Developer Mode"

Open the solution in Visual Studio 2022+ and:
1. Set the startup project to `MyWidgetExtension.WinUI`
2. Ensure **x64** platform selected
3. Build and run (F5)

Widget Launcher will automatically load your extension if you followed the configuration requirements.

### Adding New Widgets with GenerateWidgetHelper.ps1

The project includes a PowerShell helper script that automatically generates widget boilerplate code. Use this to quickly add new widgets to your extension:

```powershell
# Navigate to your extension project directory
cd MyWidgetExtension

# Generate a widget with settings support (default)
.\GenerateWidgetHelper.ps1 -WidgetName "Weather"

# Generate a widget without settings
.\GenerateWidgetHelper.ps1 -WidgetName "SimpleCounter" -ExcludeSettings

# Generate a widget with refreshing interface support
.\GenerateWidgetHelper.ps1 -WidgetName "Clock" -IncludeRefreshing

# View help and examples
Get-Help .\GenerateWidgetHelper.ps1 -Detailed
```

The script will:
- Create a complete widget folder structure under `src\YourExtension\Widgets\[WidgetName]\`
- Generate all necessary C# and XAML files with proper namespacing
- Automatically add the widget entry to `extensions.json` with a new GUID
- Support optional settings and refreshing interfaces

After running the script, customize the generated files and rebuild your project. You can run the script multiple times to add as many widgets as you need to your extension!

---

## Table of Contents
- [Quick Start](#quick-start)
- [Prerequisites](#prerequisites)
- [Project Structure](#project-structure)
- [Building Your Extension](#building-your-extension)
- [Extension Configuration](#extension-configuration)
- [Creating Widgets](#creating-widgets)
- [Interface Reference](#interface-reference)
- [Local Development & Testing](#local-development--testing)
- [Known Issues & Workarounds](#known-issues--workarounds)
- [Deployment](#deployment)
- [Quick Checklist](#quick-checklist)
- [Additional Resources](#additional-resources)

---

## Prerequisites

- **Visual Studio 2022** or later
- **.NET 10.0 SDK** (.NET version **MUST** match, and extensions should have Windows Desktop WPF support)
- **Windows App SDK** (for the packaging project)
- **x64 Architecture** - Extensions **MUST** be built for x64 architecture


### Required NuGet Packages

Your widget extension must reference two core NuGet packages:

- **CSS.FluidUI**: Provides theming and UI components for skin support.
- **CSS.WidgetExtension.Core**: Supplies the interfaces and base types required for widget implementation.

Both packages should use a minimum version of **6.0.x** to ensure compatibility with the latest Widget Launcher features and APIs. You can specify this in your project file as follows:

```xml
<PackageReference Include="CSS.FluidUI" Version="6.0.1" />
<PackageReference Include="CSS.WidgetExtension.Core" Version="6.0.1" />
```

You may use a higher patch version (e.g., 6.0.2, 6.0.3, etc.) if available. All other dependencies are optional and based on your implementation needs.

---

## Project Structure

A widget extension consists of two projects:

### 1. **Main Extension Project** (e.g., `YourExtension.csproj`)
- **Type**: WPF Application (WinExe)
- **Target Framework**: `net10.0-windows`
- **Platform**: **x64 (REQUIRED)**
- Contains your widget implementation, UI controls, and assets

### 2. **Packaging Project** (e.g., `YourExtension.WinUI.csproj`)
- **Type**: WinUI3 Application (MSIX packaging)
- **Purpose**: Packages the extension for distribution
- **Platform**: **x64 (REQUIRED)**
- Automatically includes the main project's DLL output and definitions

**Important**: The WinUI project is purely for packaging and does not contain widget logic. It references the main project and copies its build output to the `Public` folder.

---

## Building Your Extension

### Step 1: Configure Main Project

```xml
<Project Sdk="Microsoft.NET.Sdk.WindowsDesktop">
  <PropertyGroup>
    <OutputType>WinExe</OutputType>
    <TargetFramework>net10.0-windows</TargetFramework>
    <UseWPF>true</UseWPF>
    <Platforms>x64</Platforms>
  </PropertyGroup>

  <ItemGroup>
    <!-- Your widget icons -->
    <Content Include="Assets\WidgetIcons\YourIcon.png" />
  </ItemGroup>

  <ItemGroup>
    <!-- Required Nuget packages -->
    <PackageReference Include="CSS.FluidUI" Version="6.0.1" />
    <PackageReference Include="CSS.WidgetExtension.Core" Version="6.0.1" />
    
    <!-- Add any other packages your implementation needs -->
  </ItemGroup>
</Project>
```

### Step 2: Build Settings

**Critical**: Always build using the **x64** platform configuration:
- In Visual Studio: Set the solution platform to **x64**
- Command line: `dotnet build -c Release -p:Platform=x64`

---

## Extension Configuration

### The `extensions.json` File

**Location**: `src\YourExtension.WinUI\Public\Definitions\extensions.json`

This file **MUST** be included and properly configured in your WinUI packaging project. It defines all widgets in your extension and must be set to copy to the output directory.

#### Format & Fields

```json
{
  "Widgets": [
    {
      "SearchTags": ["Digital", "Clock", "Time"],
      "DisplayName": "Clock Widget",
      "GuidIdentifier": "11111111-1111-1111-1111-111111111111",
      "Version": "6.0.1",
      "Description": "This is the default description for the Example Project",
      "AssemblyName": "ExampleProject.dll",
      "MainClass": "ExampleProject.Widgets.Clock.ExampleProjectWidget",
      "ImagePath": "Assets/WidgetIcons/ExampleProjectIcon.png",
      "MaximumInstances": 2,
      "SupportsSkins": false,
      "SupportsTransparency": true
    }
  ]
}
```

#### Field Descriptions

| Field | Type | Description |
|-------|------|-------------|
| **SearchTags** | Array[String] | Keywords users can search to find your widget |
| **DisplayName** | String | User-friendly name shown in Widget Launcher |
| **GuidIdentifier** | String (GUID) | Unique identifier for each of your widgets. <br>**Purpose:** Used to identify and relaunch your widget. <br>**Requirements:** Must be globally unique and assigned only once per widget. <br>**Update Compatibility:** Do not change this GUID after release. Keeping it the same ensures users' settings and updates remain compatible. <br>**How to generate:** You may use `[Guid]::NewGuid()` in PowerShell. |
| **Version** | String | Nuget ref library version (must be compatible with Widget Launcher) |
| **Description** | String | Detailed description of your widget's functionality |
| **AssemblyName** | String | Name of your main project DLL (e.g., `YourExtension.dll`) |
| **MainClass** | String | Fully qualified class name of your widget implementation (namespace.classname) |
| **ImagePath** | String | Relative path to widget icon (from Public folder) |
| **MaximumInstances** | Integer | Maximum number of instances users can place (0 = unlimited) |
| **SupportsSkins** | Boolean | Set to `true` to enable FluidUI theming support (default=`false`) |
| **SupportsTransparency** | Boolean | Set to `false` to disable transparency support (default=`true`) |

#### Multiple Widgets Per Extension

You can add multiple widgets in a single extension:

```json
{
  "Widgets": [
    {
      "DisplayName": "Clock Widget",
      "GuidIdentifier": "11111111-1111-1111-1111-111111111111",
      "MainClass": "ExampleProject.Widgets.Clock.ClockWidget",
      ...
    },
    {
      "DisplayName": "Weather Widget",
      "GuidIdentifier": "22222222-2222-2222-2222-222222222222",
      "MainClass": "ExampleProject.Widgets.Weather.WeatherWidget",
      ...
    }
  ]
}
```

#### Version Compatibility

Ensure the `Version` field matches a version supported by the user's Widget Launcher. The version should align with the CSS Nuget libraries.

---

## Creating Widgets

### Implementing IWidgetExtension

Your widget class must implement `IWidgetExtension` from `CSS.WidgetExtension.Core`. You can structure your implementation however you prefer.

```csharp
using CSS.WidgetExtension.Core;
using CSS.WidgetExtension.Core.Interfaces;
using System;
using System.Windows;

namespace YourNamespace.Widgets
{
    public class YourWidget : IWidgetExtension, ISettings, IRefreshing
    {
        public YourWidget()
        {
            // Initialize your widget - structure as needed
        }

        // Required: Return the main widget UI (a WPF UserControl)
        public FrameworkElement GetWidgetControl()
        {
            // Return your widget's main UI control
            return new YourMainControl();
        }

        // Required if using ISettings: Return the settings UI (a WPF UserControl)
        public FrameworkElement GetSettingsControl()
        {
            // Return your widget's settings control
            return new YourSettingsControl();
        }

        public void ConfirmSettings() { }

        // Required if using ISettings: Save widget data/settings as a string (typically JSON)
        public string GetSaveableData()
        {
            // Return serialized settings
            return string.Empty;
        }

        // Required if using ISettings: Load previously saved widget data
        public void LoadSavedData(string data)
        {
            // Deserialize and apply saved settings
        }

        // Optional interfaces - implement as needed
        public int RefreshInterval => 1; // Refresh interval in seconds
        public bool RefreshOnBackground => true;
        public bool AllowUserManualRefresh => true;

        public void OnRefresh() { }
        public void OnExit() { }
        public void RejectSettings() { }
    }
}
```

### Optional Interfaces

Implement additional interfaces from `CSS.WidgetExtension.Core.Interfaces` for extended functionality:
- `ISettings` - Settings UI support
- `IRefreshing` - Periodic refresh support
- `ILog` - Logging capability
- `IExiting` - Cleanup on widget removal

### Using FluidUI for Theming

FluidUI enables automatic theming support, allowing your widget to adapt to user-selected skins, colors, and backgrounds.

**XAML Example**:
```xml
<UserControl xmlns:fui="http://chansoftwaresolutions.com/FluidUI"
             Width="310" Height="180">
    <!-- You may use a viewbox to handle control sizes during zoom -->
    <Viewbox>
        <Grid Width="310" Height="180">
            <!-- Wrap around FluidUI for Skin compatability -->
            <fui:FluidBackground Margin="5" CornerRadius="30">
                <!-- Your widget content here -->
                <TextBlock Text="Widget Content" Foreground="{DynamicResource ItemText}"/>
            </fui:FluidBackground>
        </Grid>
    </Viewbox>
</UserControl>
```

**Key Points**:
- `<fui:FluidBackground>` automatically applies user's selected skin/background
- Use `{DynamicResource ItemText}` to bind to the user's chosen text color
- Other resources may be available: `ItemBackground`, `ItemForeground`, `AccentColor`
- Set `SupportsSkins="true"` in extensions.json to enable theming

---

## Interface Reference

Your widget class must implement specific interfaces from `CSS.WidgetExtension.Core.Interfaces`:

### Required Interface

#### `IWidgetExtension` (REQUIRED)
Every widget **must** implement this interface. It provides the core functionality for displaying and managing your widget.

**Required Methods**:
- `FrameworkElement GetWidgetControl()` - Returns the main UI control for your widget
- `FrameworkElement GetSettingsControl()` - Returns the settings UI control (can be empty if no settings)
- `string GetSaveableData()` - Serializes widget data to be saved
- `void LoadSavedData(string data)` - Loads previously saved widget data

### Optional Interfaces

Implement these interfaces to add specific functionality to your widget:

#### `ISettings` (Optional)
Implement if your widget has configurable settings.
- `void ConfirmSettings()` - Called when user confirms/saves settings
- `void RejectSettings()` - Called when user cancels settings changes

Settings Staging (short): use a temporary property for the settings UI and only copy it to the actual property when `ConfirmSettings()` is called. Call `LoadTempSettings()` from `GetSettingsControl()` to initialize the UI, then `ApplySettings()` or `DiscardSettings()` from `ConfirmSettings()`/`RejectSettings()`.

Minimal example:
```csharp
// SettingsViewModel
public bool Is24Hour { get; private set; }
public bool TempIs24Hour { get; set; }
public void LoadTempSettings() => TempIs24Hour = Is24Hour;
public void ApplySettings() => Is24Hour = TempIs24Hour;
public void DiscardSettings() => TempIs24Hour = Is24Hour;

// Widget hooks
public FrameworkElement GetSettingsControl() { _settings.LoadTempSettings(); return new SettingsControl(); }
public void ConfirmSettings() { _settings.ApplySettings(); }
public void RejectSettings() { _settings.DiscardSettings(); }
```

#### `IRefreshing` (Optional)
Implement if your widget needs periodic updates or manual refresh capability.
- `int RefreshInterval` - Refresh interval in seconds
- `bool RefreshOnBackground` - Whether to refresh when widget is not visible
- `bool AllowUserManualRefresh` - Whether users can manually trigger refresh
- `void OnRefresh()` - Called when refresh is triggered

#### `ILog` (Optional)
Implement if you want to receive logging capability from Widget Launcher.
- `Action<string, string> Logger { get; set; }` - Logger delegate provided by the host

#### `IExiting` (Optional)
Implement if you need cleanup when the widget is removed or application closes.
- `void OnExit()` - Called before widget is disposed

---

## Local Development & Testing

**Important**: It is strongly recommended to develop, debug, and finalize your widget locally before testing in Widget Launcher.

### Testing Your Extension Locally

The main extension project can be launched as a standalone WPF application for testing:

1. Set your main project (e.g., `ExampleProject`) as the startup project
2. Press F5 to run in debug mode
3. A test window (`SampleWindow.xaml`) will launch, allowing you to:
   - See how your widget looks and behaves
   - Debug your code with breakpoints
   - Test settings and data persistence
   - Iterate quickly without reinstalling packages

### Development Workflow

1. **Develop** - Write and test your widget code in the main project
2. **Debug** - Use the SampleWindow to debug and refine functionality
3. **Finalize** - Once satisfied with local testing, proceed to packaging
4. **Package** - Build the WinUI packaging project to create MSIX
5. **Install** - Install the MSIX package and test in Widget Launcher

This approach saves significant time by avoiding the need to uninstall/reinstall the MSIX package for every code change during development.

---

## Known Issues & Workarounds

### 1. WinUI Project Not Detecting DLL Changes

**Issue**: After modifying the main project, the WinUI packaging project may not pick up the latest DLL.

**Workaround**:
1. In Solution Explorer, right-click the `ExampleProject.WinUI` project
2. Select **Unload Project**
3. Right-click again and select **Reload Project**
4. Rebuild the solution

### 2. Changes Not Reflecting After Deployment

**Issue**: After installing the extension, widget changes don't appear in Widget Launcher.

**Required Steps**:
1. **Uninstall** the extension app from Windows:
   - Settings > Apps > Installed Apps
   - Find your extension package
   - Click Uninstall
2. Rebuild your solution (**x64 Release**)
3. **Reinstall** the MSIX package
4. Restart Widget Launcher

**Note**: This is required for most changes to take effect properly. Widget Launcher will have a button to refresh if you use the default protocol launching methodology in the `App.xaml.cs` of the WinUI project.

---

## Deployment

### Building for Release

1. Set configuration to **Release**
2. Set platform to **x64**
3. Build the solution (or just the WinUI packaging project):
   ```powershell
   dotnet build -c Release -p:Platform=x64
   ```

### Creating MSIX Package

1. Right-click your WinUI packaging project
2. Select **Package and Publish** > **Create App Packages**
3. Follow the wizard to generate the MSIX package
4. The package will be in your WinUI project's `AppPackages\` folder

### Installing the Extension

Users can install by:
1. Double-clicking the `.msix` file
2. Following the installation prompts (this may not work without valid certificates)
3. Launching Widget Launcher to find your widgets

### Publishing to Windows Store

To distribute your extension through the Microsoft Store, refer to the official Microsoft documentation:

- **[Package a desktop app using Visual Studio](https://learn.microsoft.com/windows/apps/windows-app-sdk/single-project-msix)** - Guide for creating MSIX packages
- **[Publish your app to the Microsoft Store](https://learn.microsoft.com/windows/apps/publish/publish-your-app/overview)** - Complete publishing process
- **[App submission checklist](https://learn.microsoft.com/windows/apps/publish/publish-your-app/checklist)** - Requirements before submission
- **[Create app store listings](https://learn.microsoft.com/windows/apps/publish/publish-your-app/create-app-store-listing)** - Setting up your store page

**Key Requirements**:
- Microsoft Partner Center account (one-time registration fee)
- App certification compliance
- Proper app manifest with store-ready metadata
- Privacy policy URL (if your app collects data)

**Publish Recommendations**:
- Name your store app with suffix "for Widget Launcher" so users can find it
- Add notes to the certification that Widget Launcher is required to test your extension

---

## Architecture Summary

```
┌─────────────────────────────────────────────┐
│ YourExtension.WinUI (Packaging Project)     │
│ - MSIX Container                            │
│ - Contains extensions.json                  │
│ - Bundles DLLs from main project            │
└──────────────────┬──────────────────────────┘
                   │ Project Reference
                   ▼
┌─────────────────────────────────────────────┐
│ YourExtension (Main Project)                │
│ - WPF Application                           │
│ - Widget implementation (IWidgetExtension)  │
│ - UI Controls (XAML with FluidUI)           │
│ - Assets & Icons                            │
│ - Your custom logic and structure           │
└─────────────────────────────────────────────┘
```

---

## Quick Checklist

Before releasing your extension:

- [ ] Platform set to **x64** in both projects
- [ ] `extensions.json` properly configured with *completely random and unique GUIDs*
- [ ] Widget class implements `IWidgetExtension`
- [ ] All widget icons included in content folders with copy to output
- [ ] Version number matches Widget Launcher compatibility and extension version
- [ ] Tested installation and uninstallation flow
- [ ] Verified changes by uninstalling/reinstalling package

---

## Additional Resources

- **CSS.WidgetExtension.Core**: Core interfaces for widget implementation
- **CSS.FluidUI**: Theming and UI components for skin support

