<#
.NOTES
    Project        : Nakhla Boost
    Author         : kateba (https://github.com/mr-kateba)
    GitHub         : https://github.com/mr-kateba/Blazma-Boost
    Based on       : WinUtil by Chris Titus @christitustech (https://github.com/ChrisTitusTech/winutil)
    Runspace Author: @DeveloperDurp
    Version        : #{replaceme}
#>

param (
    [string]$Config,
    [ValidateSet("Standard", "Minimal", "Advanced", "Gaming", "GamerEssentials", "")]
    [string]$Preset,
    [switch]$Offline
)

function Test-WinUtilOwnsFileProcess {
    <#
        .SYNOPSIS
            Whether the current process was launched with this script as its file target
    #>
    param(
        [string]$ScriptPath = $PSCommandPath,
        [string[]]$CommandLineArgs = [Environment]::GetCommandLineArgs()
    )

    if ([string]::IsNullOrWhiteSpace($ScriptPath)) { return $false }

    $hostOptionKinds = [ordered]@{
        Command           = "Command"
        EncodedCommand    = "Command"
        CommandWithArgs   = "Command"
        File              = "File"
        ConfigurationFile = "Value"
        ConfigurationName = "Value"
        CustomPipeName    = "Value"
        ExecutionPolicy   = "Value"
        InputFormat       = "Value"
        Interactive       = "Switch"
        Login             = "Switch"
        MTA               = "Switch"
        NoLogo            = "Switch"
        NonInteractive    = "Switch"
        NoProfile         = "Switch"
        NoProfileLoadTime = "Switch"
        OutputFormat      = "Value"
        PSConsoleFile     = "Value"
        SettingsFile      = "Value"
        SSHServerMode     = "Switch"
        STA               = "Switch"
        Version           = "Value"
        WindowStyle       = "Value"
        WorkingDirectory  = "Value"
        NoExit            = "NoExit"
    }
    $hostOptionAliases = @{
        c = "Command"; cwa = "Command"; e = "Command"; ec = "Command"; f = "File"
        noe = "NoExit"
        config = "Value"; ConfigName = "Value"; CustomPipe = "Value"; ep = "Value"; ex = "Value"
        i = "Switch"; Input = "Value"; In = "Value"; if = "Value"
        Output = "Value"; Out = "Value"; of = "Value"
        Settings = "Value"; Window = "Value"; w = "Value"; Working = "Value"; wd = "Value"
    }

    function Get-WinUtilHostOptionKind {
        param([string]$Argument)

        if ([string]::IsNullOrWhiteSpace($Argument) -or -not $Argument.StartsWith("-")) {
            return $null
        }

        $optionName = $Argument.TrimStart("-")
        if ($hostOptionAliases.ContainsKey($optionName)) {
            return $hostOptionAliases[$optionName]
        }

        # pwsh accepts any unambiguous prefix of a host option, such as -WorkingD.
        $matchingOptions = @($hostOptionKinds.Keys | Where-Object {
            $_.StartsWith($optionName, [StringComparison]::OrdinalIgnoreCase)
        })
        $matchingKinds = @($matchingOptions | ForEach-Object { $hostOptionKinds[$_] } | Select-Object -Unique)
        if ($matchingKinds.Count -eq 1) {
            return $matchingKinds[0]
        }

        return $null
    }

    :hostArguments for ($index = 1; $index -lt $CommandLineArgs.Count; $index++) {
        $optionKind = Get-WinUtilHostOptionKind -Argument $CommandLineArgs[$index]
        switch ($optionKind) {
            "Command" { return $false }
            "NoExit" { return $false }
            "Switch" { continue hostArguments }
            "File" {
                if ($index + 1 -ge $CommandLineArgs.Count) { return $false }
                $fileTarget = $CommandLineArgs[$index + 1]
                if ([string]::IsNullOrWhiteSpace($fileTarget) -or $fileTarget -eq "-") {
                    return $false
                }

                return [string]::Equals(
                    [IO.Path]::GetFullPath($fileTarget),
                    [IO.Path]::GetFullPath($ScriptPath),
                    [StringComparison]::OrdinalIgnoreCase
                )
            }
            "Value" {
                $index++
                continue hostArguments
            }
        }

        if ($CommandLineArgs[$index].StartsWith("-")) {
            continue
        }

        return [string]::Equals(
            [IO.Path]::GetFullPath($CommandLineArgs[$index]),
            [IO.Path]::GetFullPath($ScriptPath),
            [StringComparison]::OrdinalIgnoreCase
        )
    }

    return $false
}

# A headless script launched with powershell.exe/pwsh.exe -File owns its process and must set
# that process's exit code. An invoked or in-memory script must return without closing its caller.
$script:WinUtilIsFileProcess = Test-WinUtilOwnsFileProcess

$PARAM_OFFLINE = $false
if ($Offline) {
    $PARAM_OFFLINE = $true
}

if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Write-Host "WinUtil is unable to run on your system. PowerShell execution is restricted by security policies." -ForegroundColor Red
    $global:LASTEXITCODE = 1
    if ($env:WINUTIL_HEADLESS_CHILD -eq "1" -or $script:WinUtilIsFileProcess) { exit 1 }
    return 1
}

function New-WinUtilElevationCommand {
    <#
        .SYNOPSIS
            Encodes the relaunch target and bound parameters as data for an elevated child
    #>
    param(
        [string]$ScriptPath,
        [hashtable]$Parameters = @{},
        [switch]$Headless
    )

    $launchData = @{
        ScriptPath = $ScriptPath
        Parameters = $Parameters
        Headless = [bool]$Headless
    }
    $serializedLaunch = [System.Management.Automation.PSSerializer]::Serialize($launchData)
    $launchPayload = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($serializedLaunch))

    # Only base64 is embedded in executable text. User-controlled values are deserialized and
    # splatted as parameter data in the child, so quotes in Config cannot become PowerShell code.
    $bootstrap = @"
`$launchXml = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('$launchPayload'))
`$launch = [System.Management.Automation.PSSerializer]::Deserialize(`$launchXml)
`$invokeParameters = `$launch.Parameters
if (`$launch.Headless) { `$env:WINUTIL_HEADLESS_CHILD = '1' }
if (`$launch.ScriptPath) {
    & `$launch.ScriptPath @invokeParameters
} else {
    `$remoteScript = [ScriptBlock]::Create((Invoke-RestMethod 'https://github.com/mr-kateba/Blazma-Boost/releases/latest/download/winutil.ps1'))
    & `$remoteScript @invokeParameters
}
"@

    return [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($bootstrap))
}

# ---- Nakhla start-up window: a small branded window while the tool loads, so no console shows.
# Shared by Nakhla Boost and Nakhla Tweak; keep both copies identical.
function Start-NakhlaSplash {
    param([string]$Name)
    $sp = [hashtable]::Synchronized(@{ Name = $Name; Window = $null; Closed = $false })
    try {
        $rs = [runspacefactory]::CreateRunspace()
        $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread'; $rs.Open()
        $rs.SessionStateProxy.SetVariable('sp', $sp)
        $ps = [powershell]::Create(); $ps.Runspace = $rs
        [void]$ps.AddScript({
            Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
            $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="$($sp.Name)" Width="380" Height="196" WindowStyle="None" ResizeMode="NoResize" WindowStartupLocation="CenterScreen"
        Background="#0B0B0C" BorderBrush="#3A3A40" BorderThickness="1" ShowInTaskbar="True" FlowDirection="RightToLeft" FontFamily="Segoe UI">
  <Grid Margin="28,26,28,24">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <StackPanel Orientation="Horizontal">
      <Border Width="52" Height="52" Background="#F5C518">
        <Viewbox><Canvas Width="48" Height="48">
          <Path Fill="#0B0B0C" Data="F1 M24 16.5 Q14 6 3 14.5 Q14 10.5 24 19.5 Z M 24 16.5 Q 34 6 45 14.5 Q 34 10.5 24 19.5 Z M24 16.5 Q18 3 8.5 4 Q18.5 8 24 18.5 Z M 24 16.5 Q 30 3 39.5 4 Q 29.5 8 24 18.5 Z M24 17.5 Q11 16 6 29 Q13 19.5 24 21 Z M 24 17.5 Q 37 16 42 29 Q 35 19.5 24 21 Z M23.2 17 Q21.5 8 25 2 Q27 10 25.6 17 Z M22.4 19 L25.6 19 L25 42 L20.4 42 Z M15 42 h16 v2.8 h-16 Z"/>
          <Path Stroke="#F5C518" StrokeThickness="1.3" Data="M20.8 25.5h6M20.8 30.5h6M20.4 35.5h6"/>
        </Canvas></Viewbox>
      </Border>
      <StackPanel Margin="16,0,0,0" VerticalAlignment="Center">
        <TextBlock Text="$($sp.Name)" FlowDirection="LeftToRight" HorizontalAlignment="Right" Foreground="#F3F3F0" FontSize="21" FontWeight="SemiBold"/>
        <TextBlock Text="&#x0645;&#x0646; &#x0639;&#x0627;&#x0626;&#x0644;&#x0629; &#x0646;&#x062E;&#x0644;&#x0629;" Foreground="#A6A6A0" FontSize="13" Margin="0,2,0,0"/>
      </StackPanel>
    </StackPanel>
    <TextBlock Grid.Row="2" Text="&#x062C;&#x0627;&#x0631;&#x064D; &#x0627;&#x0644;&#x062A;&#x0634;&#x063A;&#x064A;&#x0644;&#x2026;" Foreground="#D4D4CF" FontSize="14" Margin="0,0,0,10"/>
    <Border Grid.Row="3" Height="3" Background="#2B2B2F" ClipToBounds="True">
      <Rectangle Width="96" Fill="#F5C518" HorizontalAlignment="Left">
        <Rectangle.RenderTransform><TranslateTransform x:Name="Run" X="-96"/></Rectangle.RenderTransform>
        <Rectangle.Triggers><EventTrigger RoutedEvent="Loaded"><BeginStoryboard><Storyboard RepeatBehavior="Forever">
          <DoubleAnimation Storyboard.TargetName="Run" Storyboard.TargetProperty="X" From="-96" To="330" Duration="0:0:1.4"/>
        </Storyboard></BeginStoryboard></EventTrigger></Rectangle.Triggers>
      </Rectangle>
    </Border>
  </Grid>
</Window>
"@
            $w = [Windows.Markup.XamlReader]::Parse($xaml)
            $sp.Window = $w
            # Tests show it off-screen.
            if ($env:NAKHLA_SPLASH_OFFSCREEN) { $w.WindowStartupLocation = 'Manual'; $w.Left = -32000; $w.Top = -32000; $w.ShowInTaskbar = $false; $w.ShowActivated = $false }
            if ($sp.Closed) { return }
            # Never left behind: it closes itself if the tool never opens.
            $t = New-Object Windows.Threading.DispatcherTimer; $t.Interval = [TimeSpan]::FromSeconds(90)
            $t.Add_Tick({ $t.Stop(); $w.Close() }); $t.Start()
            try { [void]$w.ShowDialog() } catch { }
        })
        $sp.PS = $ps; $sp.Async = $ps.BeginInvoke()
    } catch { }
    $sp
}

function Close-NakhlaSplash {
    param($Splash)
    if (-not $Splash -or $Splash.Closed) { return }
    $Splash.Closed = $true
    $w = $Splash.Window
    # A plain .NET delegate: a script block would run in the wrong runspace on the window's thread.
    if ($w) { try { [void]$w.Dispatcher.BeginInvoke([Delegate]::CreateDelegate([Action], $w, 'Close')) } catch { } }
}

# When the console is hidden, a failure is shown in a window instead.
function Show-NakhlaError {
    param([string]$Name, [string]$Details)
    try {
        Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
        $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Title="$Name" Width="520" Height="340" WindowStartupLocation="CenterScreen"
        Background="#0B0B0C" Foreground="#F3F3F0" FlowDirection="RightToLeft" FontFamily="Segoe UI" ResizeMode="CanResize">
  <Grid Margin="24">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <TextBlock Text="&#x0645;&#x0627; &#x0642;&#x062F;&#x0631;&#x0646;&#x0627; &#x0646;&#x0634;&#x063A;&#x0651;&#x0644; &#x0627;&#x0644;&#x0623;&#x062F;&#x0627;&#x0629;" FontSize="19" FontWeight="SemiBold"/>
    <TextBlock Grid.Row="1" Text="&#x0627;&#x0646;&#x0633;&#x062E; &#x0627;&#x0644;&#x062A;&#x0641;&#x0627;&#x0635;&#x064A;&#x0644; &#x0648;&#x0623;&#x0631;&#x0633;&#x0644;&#x0647;&#x0627; &#x0641;&#x064A; &#x0635;&#x0641;&#x062D;&#x0629; &#x0627;&#x0644;&#x0623;&#x062F;&#x0627;&#x0629; &#x0639;&#x0644;&#x0649; GitHub." Foreground="#A6A6A0" FontSize="13" Margin="0,4,0,12" TextWrapping="Wrap"/>
    <TextBox Grid.Row="2" Name="Details" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FlowDirection="LeftToRight"
             Background="#141416" Foreground="#D4D4CF" BorderBrush="#2B2B2F" FontFamily="Consolas" FontSize="12" Padding="8"/>
    <StackPanel Grid.Row="3" Orientation="Horizontal" Margin="0,14,0,0">
      <Button Name="Copy" Content="&#x0646;&#x0633;&#x062E;" Width="96" Height="34" Background="#F5C518" Foreground="#0B0B0C" BorderThickness="0" FontWeight="SemiBold"/>
      <Button Name="Close" Content="&#x0625;&#x063A;&#x0644;&#x0627;&#x0642;" Width="96" Height="34" Margin="8,0,0,0" Background="Transparent" Foreground="#F3F3F0" BorderBrush="#3A3A40"/>
    </StackPanel>
  </Grid>
</Window>
"@
        $w = [Windows.Markup.XamlReader]::Parse($xaml)
        $w.FindName('Details').Text = $Details
        $w.FindName('Copy').Add_Click({ [Windows.Clipboard]::SetText($Details) })
        $w.FindName('Close').Add_Click({ $w.Close() })
        [void]$w.ShowDialog()
    } catch { }
}

# Runs an elevated copy of the tool with its console hidden; the start-up window covers the wait.
# $Invoke is the PowerShell that starts the tool in the new process.
function Start-NakhlaElevated {
    param([string]$Name, [string]$Invoke)
    $boot = @(
        "`${function:Start-NakhlaSplash} = {$(${function:Start-NakhlaSplash})}"
        "`${function:Close-NakhlaSplash} = {$(${function:Close-NakhlaSplash})}"
        "`${function:Show-NakhlaError} = {$(${function:Show-NakhlaError})}"
        "`$env:NAKHLA_HEADLESS = '1'"
        "`$global:NakhlaSplash = Start-NakhlaSplash '$Name'"
        "try { $Invoke } catch { Close-NakhlaSplash `$global:NakhlaSplash; if (-not `$global:NakhlaErrorShown) { Show-NakhlaError '$Name' (`$_ | Out-String) } }"
        "finally { Close-NakhlaSplash `$global:NakhlaSplash }"
    ) -join "`r`n"
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($boot))
    Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -EncodedCommand $enc"
}
# ---- end of the Nakhla start-up window

if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Output "WinUtil needs to be run as Administrator. Attempting to relaunch."
    $elevationParameters = @{}
    foreach ($parameter in $PSBoundParameters.GetEnumerator()) {
        $elevationParameters[$parameter.Key] = if ($parameter.Value -is [switch]) {
            [bool]$parameter.Value
        } else {
            $parameter.Value
        }
    }

    $powershellCmd = if (Get-Command pwsh -ErrorAction SilentlyContinue) { "pwsh" } else { "powershell" }

    # A headless caller is waiting on this process for an outcome, so the elevated run has to be
    # waited on and its code handed back. A terminal tab is skipped for the same reason: the
    # exit code of wt.exe is its own, not the run's.
    if ($Config -or $Preset) {
        # A declined UAC prompt throws, which would leave $elevated null and exit 0: the caller
        # waiting on this process would read that as a successful run
        try {
            $elevationCommand = New-WinUtilElevationCommand -ScriptPath $PSCommandPath -Parameters $elevationParameters -Headless
            $elevated = Start-Process $powershellCmd -ArgumentList @("-ExecutionPolicy", "Bypass", "-NoProfile", "-EncodedCommand", $elevationCommand) -Verb RunAs -Wait -PassThru -ErrorAction Stop
        } catch {
            Write-Host "Elevation was declined or failed: $($_.Exception.Message)" -ForegroundColor Red
            $global:LASTEXITCODE = 1
            if ($script:WinUtilIsFileProcess) { exit 1 }
            return 1
        }
        $global:LASTEXITCODE = $elevated.ExitCode
        if ($script:WinUtilIsFileProcess) { exit $elevated.ExitCode }
        return $elevated.ExitCode
    }

    # The window: an elevated copy with no console, behind the Nakhla start-up window.
    $elevationCommand = New-WinUtilElevationCommand -ScriptPath $PSCommandPath -Parameters $elevationParameters
    $invoke = "& ([ScriptBlock]::Create([Text.Encoding]::Unicode.GetString([Convert]::FromBase64String('$elevationCommand'))))"
    try { Start-NakhlaElevated 'Nakhla Boost' $invoke } catch { Write-Host "Nakhla Boost needs administrator rights." -ForegroundColor Yellow }

    break
}

# Variable to sync between runspaces
$sync = [Hashtable]::Synchronized(@{})
# The start-up window, also when started from an administrator console; the interface closes it.
if (-not $Config -and -not $Preset -and -not $env:WINUTIL_HEADLESS_CHILD -and -not $global:NakhlaSplash) { $global:NakhlaSplash = Start-NakhlaSplash 'Nakhla Boost' }
$sync.NakhlaSplash = $global:NakhlaSplash
$sync.version = "#{replaceme}"
$sync.IsLocalCompile = "#{islocalcompile}" -eq "true"
$sync.configs = @{}
$sync.Buttons = [System.Collections.Generic.List[PSObject]]::new()
$sync.preferences = @{}
# Name of the job currently running, or $null when idle. Owned by Start-WinUtilJob.
$sync.ActiveJob = $null
# Serializes worker-pool startup with recycling and shutdown.
$sync.RunspacePoolLock = [object]::new()
# Serializes the speculative and UI-thread taskbar overlay renderers.
$sync.AssetRenderLock = [object]::new()
$sync.RenderedAssetCache = [Hashtable]::Synchronized(@{})
# Every step recorded by Measure-WinUtilStep, from any thread
$sync.StepTimings = [System.Collections.ArrayList]::Synchronized([System.Collections.ArrayList]::new())
# Every error logged, so a job can report that something went wrong even when it did not throw
$sync.LoggedErrors = [System.Collections.ArrayList]::Synchronized([System.Collections.ArrayList]::new())
$sync.StartedAt = Get-Date
$sync.selectedAppx = [System.Collections.Generic.List[string]]::new()
$sync.selectedApps = [System.Collections.Generic.List[string]]::new()
$sync.selectedTweaks = [System.Collections.Generic.List[string]]::new()
$sync.selectedToggles = [System.Collections.Generic.List[string]]::new()
$sync.selectedFeatures = [System.Collections.Generic.List[string]]::new()
$sync.currentTab = "Install"

$dateTime = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$winutildir = "$env:LocalAppData\winutil"
$sync.winutildir = $winutildir

$logdir = "$winutildir\logs"
# Start-Transcript fails outright when the directory is missing, which is every first run
if (-not (Test-Path $logdir)) {
    New-Item -ItemType Directory -Path $logdir -Force | Out-Null
}
# Keep console output and structured entries in the path reported to the user. Write-WinUtilLog
# writes through the host while this transcript owns the file, avoiding competing file handles.
$sync.logPath = "$logdir\winutil_$dateTime.log"
$sync.transcriptPath = $sync.logPath
Start-Transcript -Path $sync.transcriptPath -Append -NoClobber | Out-Null

$Host.UI.RawUI.WindowTitle = "Nakhla Boost"
Clear-Host
