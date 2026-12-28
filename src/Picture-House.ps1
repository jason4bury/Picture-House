<#
    Picture House — a film library for the NAS
    -------------------------------------------
    Version : 1.12 (26 Dec 2026)
    Author  : Jason Rhodes
    Licence : MIT (see LICENSE)
    Needs   : Windows PowerShell 5.1, .NET Framework 4.7.2+ (WPF)
    Launch  : the "Picture House" shortcut made by "Picture House.cmd" (release), or
              Start-PictureHouse.cmd in the repo (or: powershell -STA -ExecutionPolicy Bypass -File src\Picture-House.ps1)

    Everything the app writes (settings and API keys, the film list, your watched history,
    the artwork cache, logs and backups) lives in %APPDATA%\Picture House, never in the
    repo or the release folder. The films themselves stay on the NAS and are only read
    (the one exception is "Move to shelf", which you confirm each time).
#>
# $ComboStyles is used by the parts (src\parts), which PSScriptAnalyzer checks file by file.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', 'ComboStyles', Justification = 'Used by the parts')]
param()

$ErrorActionPreference = 'Continue'

# Shared dropdown look (inserted into every window's resources)
$ComboStyles = @'
    <!-- ===== Dropdowns: cream pill, teal when a filter is in use ===== -->
    <Style x:Key="PHComboToggle" TargetType="ToggleButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="ClickMode" Value="Press"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value><ControlTemplate TargetType="ToggleButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#1F1B16"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="b" Background="Transparent" CornerRadius="6" Padding="10,6" Margin="0,1">
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <ContentPresenter x:Name="cp" VerticalAlignment="Center"/>
                <TextBlock x:Name="tick" Grid.Column="1" Text="✓" Foreground="#173F3E" FontWeight="Bold" Margin="12,0,0,0" VerticalAlignment="Center" Visibility="Collapsed"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="#ECE3D2"/></Trigger>
              <Trigger Property="IsSelected" Value="True">
                <Setter TargetName="b" Property="Background" Value="#E3D7C2"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
                <Setter TargetName="cp" Property="TextElement.FontWeight" Value="SemiBold"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Foreground" Value="#1F1B16"/>
      <Setter Property="Height" Value="30"/>
      <Setter Property="MinWidth" Value="90"/>
      <Setter Property="MaxDropDownHeight" Value="700"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="ScrollViewer.HorizontalScrollBarVisibility" Value="Disabled"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <Border x:Name="box" Background="#FFFCF6" BorderBrush="#E2D9C9" BorderThickness="1" CornerRadius="15"/>
              <ContentPresenter x:Name="content" Margin="14,0,30,0" VerticalAlignment="Center" HorizontalAlignment="Left" IsHitTestVisible="False"
                                Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                ContentTemplateSelector="{TemplateBinding ItemTemplateSelector}" ContentStringFormat="{TemplateBinding SelectionBoxItemStringFormat}"
                                TextElement.Foreground="#1F1B16"/>
              <Path x:Name="arrow" Data="M0,0 L4,4 L8,0" Stroke="#7B7266" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                    HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,1,14,0" IsHitTestVisible="False"/>
              <ToggleButton Style="{StaticResource PHComboToggle}" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}"/>
              <Popup x:Name="PART_Popup" Placement="Bottom" VerticalOffset="4" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade"
                     IsOpen="{Binding IsDropDownOpen, RelativeSource={RelativeSource TemplatedParent}}">
                <Border Margin="0,0,12,14" MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}"
                        MaxHeight="{TemplateBinding MaxDropDownHeight}" Background="#FFFCF6" BorderBrush="#E2D9C9" BorderThickness="1" CornerRadius="10" Padding="5">
                  <Border.Effect><DropShadowEffect BlurRadius="18" ShadowDepth="4" Direction="270" Opacity="0.18"/></Border.Effect>
                  <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                    <ItemsPresenter KeyboardNavigation.DirectionalNavigation="Contained"/>
                  </ScrollViewer>
                </Border>
              </Popup>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="Background" Value="#F7F1E6"/></Trigger>
              <!-- filter dropdowns (Tag="filter") turn teal when something other than the first 'Any…' choice is picked -->
              <Trigger Property="Tag" Value="filter">
                <Setter TargetName="box" Property="Background" Value="#173F3E"/>
                <Setter TargetName="box" Property="BorderBrush" Value="#173F3E"/>
                <Setter TargetName="content" Property="TextElement.Foreground" Value="#F6EBD9"/>
                <Setter TargetName="arrow" Property="Stroke" Value="#CCF6EBD9"/>
              </Trigger>
              <MultiTrigger>
                <MultiTrigger.Conditions><Condition Property="Tag" Value="filter"/><Condition Property="SelectedIndex" Value="0"/></MultiTrigger.Conditions>
                <Setter TargetName="box" Property="Background" Value="#FFFCF6"/>
                <Setter TargetName="box" Property="BorderBrush" Value="#E2D9C9"/>
                <Setter TargetName="content" Property="TextElement.Foreground" Value="#1F1B16"/>
                <Setter TargetName="arrow" Property="Stroke" Value="#7B7266"/>
              </MultiTrigger>
              <MultiTrigger>
                <MultiTrigger.Conditions><Condition Property="Tag" Value="filter"/><Condition Property="SelectedIndex" Value="-1"/></MultiTrigger.Conditions>
                <Setter TargetName="box" Property="Background" Value="#FFFCF6"/>
                <Setter TargetName="box" Property="BorderBrush" Value="#E2D9C9"/>
                <Setter TargetName="content" Property="TextElement.Foreground" Value="#1F1B16"/>
                <Setter TargetName="arrow" Property="Stroke" Value="#7B7266"/>
              </MultiTrigger>
              <Trigger Property="IsDropDownOpen" Value="True">
                <Setter TargetName="box" Property="BorderBrush" Value="#C8432B"/>
                <Setter TargetName="arrow" Property="Data" Value="M0,4 L4,0 L8,4"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <!-- ===== Slim scrollbars: thin beige thumb, no arrows, no grey track ===== -->
    <Style x:Key="PHScrollPage" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PHScrollThumb" TargetType="Thumb">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Border x:Name="t" Background="#877F73" CornerRadius="4"/>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="Background" Value="#6E675D"/></Trigger>
              <Trigger Property="IsDragging" Value="True"><Setter TargetName="t" Property="Background" Value="#58524A"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Stylus.IsFlicksEnabled" Value="False"/>
      <Setter Property="Width" Value="12"/>
      <Setter Property="MinWidth" Value="12"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True" Width="6" HorizontalAlignment="Center" Margin="0,4">
                <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource PHScrollPage}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource PHScrollThumb}" MinHeight="28"/></Track.Thumb>
                <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource PHScrollPage}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
              </Track>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="PART_Track" Property="Width" Value="9"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/>
          <Setter Property="MinWidth" Value="0"/>
          <Setter Property="Height" Value="12"/>
          <Setter Property="MinHeight" Value="12"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ScrollBar">
                <Grid Background="Transparent">
                  <Track x:Name="PART_Track" Height="6" VerticalAlignment="Center" Margin="4,0">
                    <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource PHScrollPage}" Command="ScrollBar.PageLeftCommand"/></Track.DecreaseRepeatButton>
                    <Track.Thumb><Thumb Style="{StaticResource PHScrollThumb}" MinWidth="28"/></Track.Thumb>
                    <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource PHScrollPage}" Command="ScrollBar.PageRightCommand"/></Track.IncreaseRepeatButton>
                  </Track>
                </Grid>
                <ControlTemplate.Triggers>
                  <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="PART_Track" Property="Height" Value="9"/></Trigger>
                </ControlTemplate.Triggers>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>
    <!-- ===== Tooltips: dark teal card, cream text (every window) ===== -->
    <Style TargetType="ToolTip">
      <Setter Property="Foreground" Value="#F6EBD9"/>
      <Setter Property="FontFamily" Value="Segoe UI"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="MaxWidth" Value="460"/>
      <Setter Property="HasDropShadow" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToolTip">
            <Border Background="#173F3E" BorderBrush="#2A5F5C" BorderThickness="1" CornerRadius="8" Padding="14,10" Margin="4,4,10,10">
              <Border.Effect><DropShadowEffect BlurRadius="14" ShadowDepth="3" Direction="270" Opacity="0.35"/></Border.Effect>
              <ContentPresenter>
                <ContentPresenter.Resources>
                  <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="LineHeight" Value="19"/></Style>
                </ContentPresenter.Resources>
              </ContentPresenter>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <!-- ===== Right-click and "More" menus: cream card, rounded, roomy rows, tan hover ===== -->
    <Style TargetType="ContextMenu">
      <Setter Property="HasDropShadow" Value="True"/>  <!-- also lets the menu's rounded corners be see-through -->
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ContextMenu">
            <Border Background="#FFFCF6" BorderBrush="#E2D9C9" BorderThickness="1" CornerRadius="10" Padding="6" Margin="0,4,10,12" MinWidth="220">
              <Border.Effect><DropShadowEffect BlurRadius="16" ShadowDepth="3" Direction="270" Opacity="0.22"/></Border.Effect>
              <ItemsPresenter KeyboardNavigation.DirectionalNavigation="Cycle"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="{x:Static MenuItem.SeparatorStyleKey}" TargetType="Separator">
      <Setter Property="Template">
        <Setter.Value><ControlTemplate TargetType="Separator"><Border Height="1" Background="#ECE3D2" Margin="10,5"/></ControlTemplate></Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="MenuItem">
      <Setter Property="Foreground" Value="#1F1B16"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="MenuItem">
            <Grid>
              <Border x:Name="bg" Background="Transparent" CornerRadius="6" Padding="10,7,12,7">
                <Grid>
                  <Grid.ColumnDefinitions><ColumnDefinition Width="28"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                  <ContentPresenter x:Name="ic" ContentSource="Icon" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                  <ContentPresenter Grid.Column="1" ContentSource="Header" RecognizesAccessKey="True" VerticalAlignment="Center"/>
                  <TextBlock x:Name="arrow" Grid.Column="2" Text="›" FontSize="15" Foreground="#7B7266" Margin="14,0,0,0" VerticalAlignment="Center" Visibility="Collapsed"/>
                </Grid>
              </Border>
              <Popup x:Name="PART_Popup" Placement="Right" HorizontalOffset="2" IsOpen="{Binding IsSubmenuOpen, RelativeSource={RelativeSource TemplatedParent}}"
                     AllowsTransparency="True" Focusable="False" PopupAnimation="Fade">
                <Border Background="#FFFCF6" BorderBrush="#E2D9C9" BorderThickness="1" CornerRadius="10" Padding="6" Margin="0,0,10,12" MinWidth="200">
                  <Border.Effect><DropShadowEffect BlurRadius="16" ShadowDepth="3" Direction="270" Opacity="0.22"/></Border.Effect>
                  <ScrollViewer VerticalScrollBarVisibility="Auto" MaxHeight="520"><ItemsPresenter/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="bg" Property="Background" Value="#ECE3D2"/></Trigger>
              <Trigger Property="HasItems" Value="True"><Setter TargetName="arrow" Property="Visibility" Value="Visible"/></Trigger>
              <Trigger Property="Icon" Value="{x:Null}"><Setter TargetName="ic" Property="Visibility" Value="Collapsed"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Foreground" Value="#9C9385"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
'@

$AppName    = 'Picture House'
$AppVersion = '1.14'   # <major>.<two-digit minor>; matches CHANGELOG.md and the release folder name
$AppId      = 'jason4bury.Picture-House'   # taskbar ID; the same as the shortcut's (src\New-PictureHouseShortcut.ps1)

# ---- WPF needs an STA thread -------------------------------------------------------
if ([Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    $exe = (Get-Process -Id $PID).Path
    Start-Process -FilePath $exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$PSCommandPath`"")
    return
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml, System.Windows.Forms, System.Drawing

# ---------------------------------------------------------------------------
#  Home Tools folder picker (shared helper, v1.00)
#
#  Windows' own Explorer-style "Select Folder" box (IFileOpenDialog with
#  FOS_PICKFOLDERS) in place of the old "Browse For Folder" tree.
#
#  HomeTools.FolderDialog has the same members as
#  System.Windows.Forms.FolderBrowserDialog, so a tool swaps
#      New-Object System.Windows.Forms.FolderBrowserDialog
#  for
#      New-Object HomeTools.FolderDialog
#  and keeps the rest of its code (Description, SelectedPath, ShowDialog,
#  Dispose, the "-eq 'OK'" checks).
#
#  - Description becomes the box's title; SelectedPath is where it opens
#    (or the nearest folder above it that still exists).
#  - ShowDialog() / ShowDialog($owner): $owner can be a WinForms form, a WPF
#    window, a window handle or nothing (then the active window owns it).
#  - Returns [System.Windows.Forms.DialogResult] OK / Cancel when WinForms is
#    loaded, or the text 'OK' / 'Cancel' when it isn't (compares the same).
#  - No generic collections, so it compiles in Windows PowerShell 5.1 and
#    PowerShell 7 alike.
#
#  Canonical copy: E:\Created\_shared\Folder-Picker\Folder-Picker.ps1.
#  Tools are single-file builds, so each tool carries its own copy of this block.
# ---------------------------------------------------------------------------
if (-not ('HomeTools.FolderDialog' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
namespace HomeTools {
    [ComImport, Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")] internal class FileOpenDialogCom { }
    [ComImport, Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IShellItem {
        void BindToHandler(IntPtr pbc, ref Guid bhid, ref Guid riid, out IntPtr ppv);
        void GetParent(out IShellItem ppsi);
        void GetDisplayName(uint sigdnName, [MarshalAs(UnmanagedType.LPWStr)] out string ppszName);
        void GetAttributes(uint sfgaoMask, out uint psfgaoAttribs);
        void Compare(IShellItem psi, uint hint, out int piOrder);
    }
    [ComImport, Guid("42f85136-db7e-439c-85f1-e4075d135fc8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IFileOpenDialog {
        [PreserveSig] int Show(IntPtr parent);
        void SetFileTypes(uint cFileTypes, IntPtr rgFilterSpec);
        void SetFileTypeIndex(uint iFileType);
        void GetFileTypeIndex(out uint piFileType);
        void Advise(IntPtr pfde, out uint pdwCookie);
        void Unadvise(uint dwCookie);
        void SetOptions(uint fos);
        void GetOptions(out uint pfos);
        void SetDefaultFolder(IShellItem psi);
        void SetFolder(IShellItem psi);
        void GetFolder(out IShellItem ppsi);
        void GetCurrentSelection(out IShellItem ppsi);
        void SetFileName([MarshalAs(UnmanagedType.LPWStr)] string pszName);
        void GetFileName([MarshalAs(UnmanagedType.LPWStr)] out string pszName);
        void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string pszTitle);
        void SetOkButtonLabel([MarshalAs(UnmanagedType.LPWStr)] string pszText);
        void SetFileNameLabel([MarshalAs(UnmanagedType.LPWStr)] string pszLabel);
        void GetResult(out IShellItem ppsi);
    }
    public class FolderDialog : IDisposable {
        [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
        private static extern void SHCreateItemFromParsingName(string pszPath, IntPtr pbc, ref Guid riid, out IShellItem ppv);
        [DllImport("user32.dll")] private static extern IntPtr GetActiveWindow();

        public string Description = "";
        public string SelectedPath = "";
        public string InitialDirectory = "";
        public string OkButtonLabel = "";
        public bool ShowNewFolderButton = true;      // kept for FolderBrowserDialog code; the new box always has New folder
        public bool UseDescriptionForTitle = true;
        public bool AutoUpgradeEnabled = true;      // kept for FolderBrowserDialog code; always the new box
        public object RootFolder;                    // kept for FolderBrowserDialog code; not used
        public object Tag;

        public object ShowDialog() { return ShowDialog(null); }

        public object ShowDialog(object owner) {
            IFileOpenDialog dlg = (IFileOpenDialog)new FileOpenDialogCom();
            try {
                uint options;
                dlg.GetOptions(out options);
                dlg.SetOptions(options | 0x20 | 0x40 | 0x800);   // pick folders, file system only, must exist
                if (!string.IsNullOrEmpty(Description)) { dlg.SetTitle(Description.Replace("\r", " ").Replace("\n", " ")); }
                if (!string.IsNullOrEmpty(OkButtonLabel)) { dlg.SetOkButtonLabel(OkButtonLabel); }
                string start = NearestFolder(string.IsNullOrEmpty(SelectedPath) ? InitialDirectory : SelectedPath);
                if (start != null) {
                    try { Guid g = typeof(IShellItem).GUID; IShellItem item; SHCreateItemFromParsingName(start, IntPtr.Zero, ref g, out item); dlg.SetFolder(item); }
                    catch (Exception) { }
                }
                if (dlg.Show(OwnerHandle(owner)) != 0) { return Result("Cancel"); }
                IShellItem result;
                dlg.GetResult(out result);
                string path;
                result.GetDisplayName(0x80058000, out path);   // SIGDN_FILESYSPATH
                SelectedPath = path;
                return Result("OK");
            } finally { Marshal.ReleaseComObject(dlg); }
        }

        public void Reset() { Description = ""; SelectedPath = ""; InitialDirectory = ""; OkButtonLabel = ""; }
        public void Dispose() { }

        private static string NearestFolder(string path) {
            try {
                string p = string.IsNullOrEmpty(path) ? null : path.Trim().Trim('"');
                while (!string.IsNullOrEmpty(p)) {
                    if (Directory.Exists(p)) { return p; }
                    p = Path.GetDirectoryName(p);
                }
            } catch (Exception) { }
            return null;
        }

        private static IntPtr OwnerHandle(object owner) {
            try {
                if (owner is IntPtr) { return (IntPtr)owner; }
                if (owner != null) {
                    PropertyInfo h = owner.GetType().GetProperty("Handle");
                    if (h != null && h.PropertyType == typeof(IntPtr)) { return (IntPtr)h.GetValue(owner, null); }
                    Type helper = FindType("System.Windows.Interop.WindowInteropHelper");   // WPF window
                    if (helper != null) {
                        object w = Activator.CreateInstance(helper, new object[] { owner });
                        return (IntPtr)helper.GetProperty("Handle").GetValue(w, null);
                    }
                }
            } catch (Exception) { }
            return GetActiveWindow();
        }

        private static object Result(string name) {
            Type t = FindType("System.Windows.Forms.DialogResult");
            if (t != null) { return Enum.Parse(t, name); }
            return name;
        }

        private static Type FindType(string fullName) {
            foreach (Assembly a in AppDomain.CurrentDomain.GetAssemblies()) {
                Type t = a.GetType(fullName, false);
                if (t != null) { return t; }
            }
            return null;
        }
    }
}
'@
}


# One taskbar button with Picture House's own icon (not PowerShell's), and pinning it pins Picture House.
try {
    Add-Type -Namespace 'PictureHouse' -Name 'Shell' -MemberDefinition '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);'
    [void][PictureHouse.Shell]::SetCurrentProcessExplicitAppUserModelID($AppId)
} catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }  # optional: without it the taskbar shows PowerShell's icon

# ---- The Picture House icon (window, taskbar, splash) — drawn here, so there's no image file to lose ----
function New-AppIcon([int]$size = 256) {
    $dv = New-Object Windows.Media.DrawingVisual
    $dc = $dv.RenderOpen()
    $s = [double]$size
    $teal = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0x17, 0x3F, 0x3E))
    $cream = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xF6, 0xEB, 0xD9))
    $red = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xC8, 0x43, 0x2B))
    # teal tile with rounded corners
    $dc.DrawRoundedRectangle($teal, $null, (New-Object Windows.Rect 0, 0, $s, $s), ($s * 0.2), ($s * 0.2))
    # film-strip sprocket holes along the top and bottom
    $hw = $s * 0.085; $hh = $s * 0.06; $gap = ($s - 6 * $hw) / 7
    for ($i = 0; $i -lt 6; $i++) {
        $x = $gap + $i * ($hw + $gap)
        $dc.DrawRoundedRectangle($cream, $null, (New-Object Windows.Rect $x, ($s * 0.075), $hw, $hh), ($s * 0.015), ($s * 0.015))
        $dc.DrawRoundedRectangle($cream, $null, (New-Object Windows.Rect $x, ($s * 0.865), $hw, $hh), ($s * 0.015), ($s * 0.015))
    }
    # a big cream italic "P" in Georgia, like the app's title
    $tf = New-Object Windows.Media.Typeface ((New-Object Windows.Media.FontFamily 'Georgia'), [Windows.FontStyles]::Italic, [Windows.FontWeights]::Bold, [Windows.FontStretches]::Normal)
    $ft = New-Object Windows.Media.FormattedText ('P', [Globalization.CultureInfo]::InvariantCulture, [Windows.FlowDirection]::LeftToRight, $tf, ($s * 0.62), $cream)
    $dc.DrawText($ft, (New-Object Windows.Point (($s - $ft.Width) / 2 - $s * 0.02), (($s - $ft.Height) / 2)))
    # red "play" dot
    $dc.DrawEllipse($red, $null, (New-Object Windows.Point ($s * 0.74), ($s * 0.66)), ($s * 0.075), ($s * 0.075))
    $dc.Close()
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap $size, $size, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($dv); $bmp.Freeze()
    return $bmp
}
function Save-AppIcon([string]$path) {
    # a .ico holding one 256px PNG — a spare copy in the data folder for your own shortcuts
    try {
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
        [void]$enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create((New-AppIcon 256)))
        $ms = New-Object IO.MemoryStream; $enc.Save($ms); $png = $ms.ToArray(); $ms.Dispose()
        $fs = [IO.File]::Create($path); $bw = New-Object IO.BinaryWriter $fs
        $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]1)                       # ICONDIR
        $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0)         # 256x256, no palette
        $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$png.Length); $bw.Write([uint32]22)
        $bw.Write($png); $bw.Close()
    } catch { Write-Log "Couldn't save the app icon to ${path}: $($_.Exception.Message)" }
}
# The icon file has every size from 16 to 256 px, so it stays sharp in the title bar and taskbar.
# It's in assets\ beside the script (release) or beside src\ (repo); if it's missing, draw it.
$Script:AppIcon = $null
if ($PSScriptRoot) {
    foreach ($ico in @((Join-Path $PSScriptRoot 'assets\Picture-House.ico'), (Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\Picture-House.ico'))) {
        if (-not (Test-Path -LiteralPath $ico)) { continue }
        try { $Script:AppIcon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$ico, [Windows.Media.Imaging.BitmapCreateOptions]::None, [Windows.Media.Imaging.BitmapCacheOption]::OnLoad); break } catch { Write-Verbose ('a damaged .ico: the drawn icon is used instead' + ': ' + $_.Exception.Message) }
    }
}
if (-not $Script:AppIcon) { try { $Script:AppIcon = New-AppIcon 256 } catch { $Script:AppIcon = $null } }

# ---- Little "opening…" card so you can see it's on its way (the main window takes a few seconds) ----
$Script:Splash = $null
try {
    $sp = New-Object Windows.Window
    $sp.WindowStyle = 'None'; $sp.ResizeMode = 'NoResize'; $sp.AllowsTransparency = $false; $sp.Topmost = $true
    $sp.Width = 380; $sp.Height = 150; $sp.WindowStartupLocation = 'CenterScreen'; $sp.Title = 'Picture House'
    $sp.Background = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0x17, 0x3F, 0x3E))
    $cream = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xF6, 0xEB, 0xD9))
    $stk = New-Object Windows.Controls.StackPanel; $stk.VerticalAlignment = 'Center'; $stk.HorizontalAlignment = 'Center'
    $t1 = New-Object Windows.Controls.TextBlock; $t1.Text = 'Picture House'; $t1.FontFamily = 'Georgia'; $t1.FontStyle = [Windows.FontStyles]::Italic; $t1.FontSize = 30; $t1.Foreground = $cream; $t1.HorizontalAlignment = 'Center'
    $t2 = New-Object Windows.Controls.TextBlock; $t2.Text = 'Opening your film library…'; $t2.FontSize = 13; $t2.Margin = (New-Object Windows.Thickness 0, 8, 0, 0); $t2.Foreground = $cream; $t2.Opacity = 0.8; $t2.HorizontalAlignment = 'Center'
    [void]$stk.Children.Add($t1); [void]$stk.Children.Add($t2); $sp.Content = $stk
    if ($Script:AppIcon) { $sp.Icon = $Script:AppIcon }
    $sp.Show()
    $sp.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background)   # let it paint now
    $Script:Splash = $sp
} catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }  # best effort: the opening card is only a courtesy; the main window still opens
function Close-Splash { if ($Script:Splash) { try { $Script:Splash.Close() } catch { Write-Verbose ('already closed' + ': ' + $_.Exception.Message) }; $Script:Splash = $null } }

# ---- Folders ------------------------------------------------------------------------
# $Base is where the script is (src\ in the repo, "Builds\Picture House v1.xx" for a release). Picture House's
# own data lives in %APPDATA%\Picture House, so a new release or a commit can never touch it.
$Base = $PSScriptRoot
if (-not $Base) { $Base = Split-Path -Parent $MyInvocation.MyCommand.Definition }
$DataDir  = Join-Path ([Environment]::GetFolderPath('ApplicationData')) $AppName
$CacheDir = Join-Path $DataDir 'Cache'
if (-not (Test-Path -LiteralPath $DataDir)) { [void](New-Item -ItemType Directory -Path $DataDir -Force) }
$Files = @{
    Settings = Join-Path $DataDir 'settings.json'
    Library  = Join-Path $DataDir 'library.json'
    Meta     = Join-Path $DataDir 'metadata.json'
    User     = Join-Path $DataDir 'userdata.json'
    Colls    = Join-Path $DataDir 'collections.json'
    Log      = Join-Path $DataDir 'picture-house.log'
}

# ---- Look: cream (light) or a dark "cinema at night" version ---------------------------
# Settings > Look picks Light (the look so far), Dark, or Follow Windows. In the dark look every
# window's XAML and the colours made in code pass through Convert-PHColour, which swaps each
# cream, paper and ink colour for its dark partner. The teal header bands, the red buttons, the
# cream text on them and the shelf colours stay the same. The look is chosen at start.
$Script:DarkColours = @{
    '#F3EEE4' = '#1A1714'; '#FFFCF6' = '#25211C'; '#FAF5EC' = '#221E19'; '#F8EFDF' = '#2A251F'; '#F7F1E6' = '#2C2722'
    '#EFE6D6' = '#2B2621'; '#ECE3D2' = '#332D26'; '#E3D7C2' = '#3A342C'; '#E2D9C9' = '#3E3830'; '#D8CCB7' = '#4A4339'
    '#1F1B16' = '#EDE5D8'; '#2B2620' = '#E4DBCD'; '#2E2924' = '#DDD3C4'; '#4A433B' = '#CFC5B6'; '#5B5348' = '#BFB5A6'
    '#7B7266' = '#A89F92'; '#9C9385' = '#8A8174'; '#1F1B17' = '#24524F'
    '#877F73' = '#CFC4B1'; '#6E675D' = '#A89C87'; '#58524A' = '#8C8070'   # scrollbar thumb: darker in the light look, unchanged in the dark
}
$Script:LookMode = 'Light'
try {
    if (Test-Path -LiteralPath $Files.Settings) {
        $lm = [string]((Get-Content -LiteralPath $Files.Settings -Raw -Encoding UTF8 | ConvertFrom-Json).Look)
        if ($lm -in 'Light', 'Dark', 'System') { $Script:LookMode = $lm }
    }
} catch { $Script:LookMode = 'Light' }
$Script:PHDark = ($Script:LookMode -eq 'Dark')
if ($Script:LookMode -eq 'System') {
    try { $Script:PHDark = ([int](Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name AppsUseLightTheme -ErrorAction Stop).AppsUseLightTheme -eq 0) } catch { $Script:PHDark = $false }
}
function Convert-PHColour([string]$Text) {
    if (-not $Script:PHDark -or -not $Text) { return $Text }
    # teal as a text or line colour would vanish on the dark page; teal backgrounds stay
    $Text = [regex]::Replace($Text, '(Foreground|Stroke)(=""?|"\s+Value=")#173F3E', '$1$2#8CC9C3')
    return [regex]::Replace($Text, '#[0-9A-Fa-f]{6}\b', { param($m) $k = $m.Value.ToUpperInvariant(); if ($Script:DarkColours.ContainsKey($k)) { $Script:DarkColours[$k] } else { $m.Value } })
}
function Set-PHTitleBar($Win) {
    if (-not $Script:PHDark) { return }
    try {
        if (-not ('PictureHouse.Dwm' -as [type])) {
            Add-Type -Namespace 'PictureHouse' -Name 'Dwm' -MemberDefinition '[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);'
        }
        $hwnd = (New-Object Windows.Interop.WindowInteropHelper($Win)).Handle
        $v = 1
        if ($hwnd -ne [IntPtr]::Zero) { [void][PictureHouse.Dwm]::DwmSetWindowAttribute($hwnd, 20, [ref]$v, 4) }
    } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }  # cosmetic: older Windows keeps a light title bar
}

function Write-Log([string]$msg) {
    try {
        if ((Test-Path -LiteralPath $Files.Log) -and ((Get-Item -LiteralPath $Files.Log).Length -gt 1MB)) {
            Move-Item -LiteralPath $Files.Log -Destination ($Files.Log + '.old') -Force
        }
        Add-Content -LiteralPath $Files.Log -Value ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + '  ' + $msg) -Encoding UTF8
    } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }  # the log itself can't be written, so there's nowhere to say so
}
function Stop-Startup([string]$why) {
    # something stopped the window from being built — say so instead of vanishing
    Write-Log "Could not open: $why"
    Close-Splash
    [void][Windows.MessageBox]::Show("Picture House couldn't open.`n`n$why`n`nThe details are in $($Files.Log)", 'Picture House', 'OK', 'Error')
    exit 1
}
# Pop-up windows share the app's look: red / cream pill buttons and a teal header band
$DialogStyles = @'
    <Style x:Key="PHDlgPrimary" TargetType="Button">
      <Setter Property="Foreground" Value="White"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="#C8432B" CornerRadius="16" Padding="18,7"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#A3341F"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="PHDlgGhost" TargetType="Button">
      <Setter Property="Foreground" Value="#1F1B16"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="#FFFCF6" BorderBrush="#E2D9C9" BorderThickness="1" CornerRadius="16" Padding="18,7"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#ECE3D2"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
'@
function New-DialogHeader([string]$title) {
    return '<Border DockPanel.Dock="Top" Background="#173F3E" Padding="22,14,22,16"><StackPanel>' +
           '<TextBlock Text="P I C T U R E   H O U S E" Foreground="#A6F6EBD9" FontSize="10.5"/>' +
           '<TextBlock Text="' + $title + '" FontFamily="Georgia" FontSize="22" Foreground="#F6EBD9" Margin="0,4,0,0"/></StackPanel></Border>'
}

# Message and question boxes in Picture House's own look (they replace Windows' plain grey MessageBox).
# $kind: Information, Warning, Error or Question. $buttons: the first is the main (red) button and is pressed by Enter;
# the last is pressed by Esc or the window's X. Returns the text of the button pressed.
$Script:MsgKinds = @{
    Information = @{ Glyph = 'i'; Color = '#2A7F7A'; Heading = 'Good to know' }
    Warning     = @{ Glyph = '!'; Color = '#D9902F'; Heading = 'Heads up' }
    Error       = @{ Glyph = '×'; Color = '#C8432B'; Heading = 'Something went wrong' }
    Question    = @{ Glyph = '?'; Color = '#173F3E'; Heading = 'Just checking' }
}
function Show-PHMessage([string]$msg, [string]$kind = 'Information', [string[]]$buttons = @('OK'), $owner = $null, [string]$heading = '') {
    if (-not $Script:MsgKinds.ContainsKey($kind)) { $kind = 'Information' }
    $k = $Script:MsgKinds[$kind]
    if (-not $heading) { $heading = $k.Heading }
    if (-not $buttons -or $buttons.Count -eq 0) { $buttons = @('OK') }
    $cancel = $buttons[-1]
    # sit on top of whichever Picture House window is in front (the main window, or a dialog that's open)
    if (-not $owner) {
        try {
            if ($Window -and $Window.IsVisible) {
                $owner = $Window
                foreach ($w in $Window.OwnedWindows) { if ($w.IsVisible -and $w.IsActive) { $owner = $w } }
            }
        } catch { $owner = $null }
    }
    # wide enough for the buttons in one row (about 7.5 px a letter plus padding), and wider for a long message
    $need = 54; foreach ($bt in $buttons) { $need += [int]($bt.Length * 7.5) + 46 }
    $width = 460; if ($msg.Length -gt 380) { $width = 560 }; if ($need -gt $width) { $width = [math]::Min(720, $need) }
    $x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Picture House" Width="#WIDTH#" SizeToContent="Height" WindowStartupLocation="CenterOwner" Background="#F3EEE4"
        FontFamily="Segoe UI" FontSize="13" ResizeMode="NoResize" ShowInTaskbar="False">
  <Window.Resources><!--STYLES--></Window.Resources>
  <DockPanel>
  <!--HEADER-->
  <StackPanel Margin="22,18,22,20">
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
      <Border x:Name="mBadge" Width="30" Height="30" CornerRadius="15" VerticalAlignment="Top" Margin="0,1,14,0">
        <TextBlock x:Name="mGlyph" FontFamily="Georgia" FontSize="17" FontWeight="Bold" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="0,-2,0,0"/>
      </Border>
      <ScrollViewer Grid.Column="1" MaxHeight="420" VerticalScrollBarVisibility="Auto">
        <TextBox x:Name="mText" IsReadOnly="True" IsTabStop="False" TextWrapping="Wrap" BorderThickness="0" Background="Transparent"
                 Foreground="#2B2620" Padding="0" Margin="0,5,0,0"/>
      </ScrollViewer>
    </Grid>
    <StackPanel x:Name="mButtons" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,0,0"/>
  </StackPanel>
  </DockPanel>
</Window>
'@
    $enc = { param($t) [Security.SecurityElement]::Escape([string]$t) }
    $x = $x.Replace('#WIDTH#', [string]$width).Replace('<!--STYLES-->', $DialogStyles).Replace('<!--HEADER-->', (New-DialogHeader (& $enc $heading)))
    [xml]$dx = $x
    $dx = [xml](Convert-PHColour $dx.OuterXml)
    $dw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $dx))
    $dw.Add_SourceInitialized({ Set-PHTitleBar $this })
    if ($Script:AppIcon) { try { $dw.Icon = $Script:AppIcon } catch { Write-Verbose ('cosmetic: the window keeps the default icon' + ': ' + $_.Exception.Message) } }
    if ($owner) { try { $dw.Owner = $owner } catch { $owner = $null } }
    if (-not $owner) { $dw.WindowStartupLocation = 'CenterScreen'; $dw.Topmost = $true; $dw.ShowInTaskbar = $true }
    $bc = New-Object Windows.Media.BrushConverter
    $dw.FindName('mBadge').Background = $bc.ConvertFromString($k.Color)
    $dw.FindName('mGlyph').Text = $k.Glyph
    $dw.FindName('mText').Text = $msg
    $panel = $dw.FindName('mButtons')
    # the main button goes on the right, as in Picture House's other windows
    for ($i = $buttons.Count - 1; $i -ge 0; $i--) {
        $b = New-Object Windows.Controls.Button
        $b.Content = $buttons[$i]; $b.Tag = $buttons[$i]
        if ($i -eq 0) { $b.Style = $dw.FindResource('PHDlgPrimary'); $b.IsDefault = $true }
        else { $b.Style = $dw.FindResource('PHDlgGhost') }
        if ($i -eq $buttons.Count - 1) { $b.IsCancel = $true }
        if ($i -gt 0) { $b.Margin = New-Object Windows.Thickness 0, 0, 8, 0 }
        $b.Add_Click({ param($s, $e) $w = [Windows.Window]::GetWindow($s); $w.Tag = [string]$s.Tag; $w.Close() })
        [void]$panel.Children.Add($b)
    }
    $dw.Add_ContentRendered({ param($s, $e) try { $s.FindName('mButtons').Children[$s.FindName('mButtons').Children.Count - 1].Focus() | Out-Null } catch { Write-Verbose ('focus is only a nicety' + ': ' + $_.Exception.Message) } })
    [void]$dw.ShowDialog()
    if ($dw.Tag) { return [string]$dw.Tag }
    return $cancel
}

# ---- One-time move from the old "Data" folder beside the script (Picture House 1.3.x and earlier) ----
# Looks beside the script and one folder up (the old repo root, when the script is now in src\).
# The old folder is copied, never deleted, then renamed "Data (moved to AppData)" so it's only used once.
# settings.json is copied last, so a move that stops half-way is simply tried again next time.
function Move-OldDataFolder {
    if (Test-Path -LiteralPath (Join-Path $DataDir 'settings.json')) { return }
    $old = $null
    foreach ($cand in @((Join-Path $Base 'Data'), (Join-Path (Split-Path -Parent $Base) 'Data'))) {
        if (Test-Path -LiteralPath (Join-Path $cand 'settings.json')) { $old = $cand; break }
    }
    if (-not $old) { return }
    Write-Log "Moving data from $old to $DataDir…"
    if ($Script:Splash) {
        try { $Script:Splash.Content.Children[1].Text = 'Moving your data to its new home…'; $Script:Splash.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background) } catch { Write-Verbose ('the opening card may already be closed' + ': ' + $_.Exception.Message) }
    }
    try {
        $items = @(Get-ChildItem -LiteralPath $old -Force | Sort-Object { $_.Name -eq 'settings.json' })
        foreach ($item in $items) {
            $dest = Join-Path $DataDir $item.Name
            if (-not (Test-Path -LiteralPath $dest)) { Copy-Item -LiteralPath $item.FullName -Destination $dest -Recurse -Force -ErrorAction Stop }
        }
        $newName = 'Data (moved to AppData)'
        if (-not (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $old) $newName))) {
            try { Rename-Item -LiteralPath $old -NewName $newName -ErrorAction Stop } catch { Write-Log "Couldn't rename the old Data folder: $($_.Exception.Message)" }
        }
        Write-Log 'Data moved.'
    } catch {
        Write-Log "Moving the old Data folder stopped: $($_.Exception.Message)"
        [void](Show-PHMessage "Picture House couldn't finish moving your data from`n$old`nto`n$DataDir`n`n$($_.Exception.Message)`n`nNothing has been deleted. It will try again next time, or you can copy the files across yourself." 'Warning' @('OK') $null "Your data didn't finish moving")
    }
}
Move-OldDataFolder
foreach ($d in @($CacheDir, (Join-Path $CacheDir 'posters'), (Join-Path $CacheDir 'thumbs'),
                 (Join-Path $CacheDir 'backdrops'), (Join-Path $DataDir 'Exports'))) {
    if (-not (Test-Path -LiteralPath $d)) { [void](New-Item -ItemType Directory -Path $d -Force) }
}

Write-Log "Opening Picture House $AppVersion (process $PID)…"
# tidy the Data folder: files older versions used, and keep the launch log short
foreach ($old in 'people-depts.json', 'console.log') { $f = Join-Path $DataDir $old; if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue } }
try { $ll = Join-Path $DataDir 'launch.log'; if (Test-Path -LiteralPath $ll) { $lines = @(Get-Content -LiteralPath $ll); if ($lines.Count -gt 200) { Set-Content -LiteralPath $ll -Value ($lines | Select-Object -Last 200) } } } catch { Write-Verbose ('best effort: a long launch log does no harm' + ': ' + $_.Exception.Message) }
# keep only the last few launcher console logs (empty ones mean that start was fine)
try { Get-ChildItem -LiteralPath $DataDir -Filter 'console-*.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -Skip 10 | Remove-Item -Force -ErrorAction SilentlyContinue } catch { Write-Verbose ('best effort: old console logs are tried again next start' + ': ' + $_.Exception.Message) }

# Picture House is split into parts in parts\ (src\parts in the repo), loaded here in this order into
# this script's own scope, so they work exactly as one script. Each part says at its top what it holds.
# A part's own $PSCommandPath is the part, so Start-PictureHouseAgain uses this script's path from here.
$Script:PHMainScript = $PSCommandPath
$Script:PHPartsFolder = Join-Path $Base 'parts'
. (Join-Path $Script:PHPartsFolder '01-Shared-code.ps1')
. (Join-Path $Script:PHPartsFolder '02-JSON-helpers.ps1')
. (Join-Path $Script:PHPartsFolder '03-Window-layout.ps1')
. (Join-Path $Script:PHPartsFolder '04-Build-window-and-settings.ps1')
. (Join-Path $Script:PHPartsFolder '05-Helpers-and-film-views.ps1')
. (Join-Path $Script:PHPartsFolder '06-Workers-and-scanning.ps1')
. (Join-Path $Script:PHPartsFolder '07-TMDb-coming-soon-and-awards.ps1')
. (Join-Path $Script:PHPartsFolder '08-Rail-and-poster-wall.ps1')
. (Join-Path $Script:PHPartsFolder '09-Film-panel-and-actions.ps1')
. (Join-Path $Script:PHPartsFolder '10-Collections-Radarr-and-Seerr.ps1')
. (Join-Path $Script:PHPartsFolder '11-Tonights-Pick.ps1')
. (Join-Path $Script:PHPartsFolder '12-People.ps1')
. (Join-Path $Script:PHPartsFolder '13-Health-and-upgrades.ps1')
. (Join-Path $Script:PHPartsFolder '14-Stats-year-and-exports.ps1')
. (Join-Path $Script:PHPartsFolder '15-Backup-reset-and-settings.ps1')
. (Join-Path $Script:PHPartsFolder '16-Stats-charts.ps1')
. (Join-Path $Script:PHPartsFolder '17-Choose-a-copy-and-picks.ps1')
. (Join-Path $Script:PHPartsFolder '18-About-and-utilities.ps1')
. (Join-Path $Script:PHPartsFolder '19-Navigation-and-events.ps1')
. (Join-Path $Script:PHPartsFolder '20-Help-keyboard-and-start-up.ps1')
