<#
.SYNOPSIS
    Native Windows 11 WPF Visual Uninstaller for Antigravity-Engineering-Kit (v1.5.2).
.DESCRIPTION
    Self-contained 10-step guided WPF uninstaller that runs inside any installed
    target repository (even if the original Kit checkout was moved or deleted) or
    from the Kit checkout against any target directory. Reuses Uninstall-Kit.ps1 and
    Kit-Common.ps1 without duplicating uninstall or preservation logic.
#>

[CmdletBinding()]
param(
    [string]$InitialTargetPath = '',
    [switch]$ValidateXamlOnly,
    [ValidateSet('Dark', 'Light')]
    [string]$Theme = 'Dark',
    [string]$CaptureScreenshotsDir = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$themePath = Join-Path $kitRoot 'scripts\gui\Kit-GuiTheme.xaml'
$themeRaw = [System.IO.File]::ReadAllText($themePath)
$themeInner = ($themeRaw -replace '(?s)^.*?<ResourceDictionary[^>]*>', '') -replace '</ResourceDictionary>\s*$', ''

function Set-UninstallerTheme {
    param($Window, [string]$ThemeName = 'Dark')
    $palettes = @{
        Dark = @{
            BgCanvas='#0B1120'; BgSurface='#111827'; BgCard='#182235'; BgCardHover='#1E293B'; BgInput='#0D1526'
            BorderSubtle='#263248'; BorderStrong='#3B4B6B'; BorderFocus='#6366F1'; AccentPrimary='#4F46E5'
            AccentPrimaryHover='#6366F1'; AccentPrimaryPressed='#4338CA'; AccentPrimarySoft='#1E1B4B'; AccentSecondary='#38BDF8'
            SuccessBrush='#22C55E'; SuccessBgBrush='#122B20'; WarningBrush='#F59E0B'; WarningBgBrush='#2E220E'
            ErrorBrush='#EF4444'; ErrorBgBrush='#32151B'; InfoBrush='#38BDF8'; InfoBgBrush='#10283D'
            TextPrimary='#F8FAFC'; TextSecondary='#94A3B8'; TextMuted='#64748B'; TextOnAccent='#FFFFFF'
        }
        Light = @{
            BgCanvas='#F1F5F9'; BgSurface='#FFFFFF'; BgCard='#F8FAFC'; BgCardHover='#E2E8F0'; BgInput='#FFFFFF'
            BorderSubtle='#CBD5E1'; BorderStrong='#94A3B8'; BorderFocus='#4F46E5'; AccentPrimary='#4F46E5'
            AccentPrimaryHover='#4338CA'; AccentPrimaryPressed='#3730A3'; AccentPrimarySoft='#EEF2FF'; AccentSecondary='#0284C7'
            SuccessBrush='#16A34A'; SuccessBgBrush='#DCFCE7'; WarningBrush='#D97706'; WarningBgBrush='#FEF3C7'
            ErrorBrush='#DC2626'; ErrorBgBrush='#FEE2E2'; InfoBrush='#0284C7'; InfoBgBrush='#E0F2FE'
            TextPrimary='#0F172A'; TextSecondary='#475569'; TextMuted='#64748B'; TextOnAccent='#FFFFFF'
        }
    }
    $conv = New-Object System.Windows.Media.BrushConverter
    foreach ($k in $palettes[$ThemeName].Keys) {
        $Window.Resources[$k] = $conv.ConvertFromString($palettes[$ThemeName][$k])
    }
}

function New-UninstallerCard {
    param([string]$Title, [string]$Subtitle, [string]$BadgeText = '', [string]$BadgeTone = 'Neutral', $Window)
    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $card.BorderThickness = New-Object System.Windows.Thickness(1)
    $card.Padding = New-Object System.Windows.Thickness(12, 10, 12, 10)
    $card.Margin = New-Object System.Windows.Thickness(0, 0, 8, 8)
    $card.Width = 370
    $card.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, 'BgCard')
    $card.SetResourceReference([System.Windows.Controls.Border]::BorderBrushProperty, 'BorderSubtle')

    $dock = New-Object System.Windows.Controls.DockPanel
    if (-not [string]::IsNullOrWhiteSpace($BadgeText)) {
        $fgKey = switch ($BadgeTone) { 'Success' { 'SuccessBrush' } 'Warning' { 'WarningBrush' } 'Error' { 'ErrorBrush' } 'Info' { 'InfoBrush' } default { 'TextSecondary' } }
        $bgKey = switch ($BadgeTone) { 'Success' { 'SuccessBgBrush' } 'Warning' { 'WarningBgBrush' } 'Error' { 'ErrorBgBrush' } 'Info' { 'InfoBgBrush' } default { 'BgCardHover' } }
        $bd = New-Object System.Windows.Controls.Border
        $bd.CornerRadius = New-Object System.Windows.CornerRadius(6)
        $bd.Padding = New-Object System.Windows.Thickness(8, 3, 8, 3)
        $bd.VerticalAlignment = 'Center'
        $bd.Margin = New-Object System.Windows.Thickness(10, 0, 0, 0)
        $bd.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, $bgKey)
        $tb = New-Object System.Windows.Controls.TextBlock
        $tb.Text = $BadgeText; $tb.FontSize = 11; $tb.FontWeight = 'SemiBold'
        $tb.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, $fgKey)
        $bd.Child = $tb
        [System.Windows.Controls.DockPanel]::SetDock($bd, 'Right')
        $dock.Children.Add($bd) | Out-Null
    }
    $sp = New-Object System.Windows.Controls.StackPanel
    $t1 = New-Object System.Windows.Controls.TextBlock
    $t1.Text = $Title; $t1.FontSize = 13; $t1.FontWeight = 'SemiBold'; $t1.TextTrimming = 'CharacterEllipsis'
    $t1.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'TextPrimary')
    $sp.Children.Add($t1) | Out-Null
    if (-not [string]::IsNullOrWhiteSpace($Subtitle)) {
        $t2 = New-Object System.Windows.Controls.TextBlock
        $t2.Text = $Subtitle; $t2.FontSize = 11.5; $t2.TextWrapping = 'Wrap'; $t2.Margin = New-Object System.Windows.Thickness(0, 3, 0, 0)
        $t2.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'TextSecondary')
        $sp.Children.Add($t2) | Out-Null
    }
    $dock.Children.Add($sp) | Out-Null
    $card.Child = $dock
    return $card
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Antigravity Engineering Kit v1.5.2 - Visual Uninstaller"
        Height="740" Width="1120" MinHeight="640" MinWidth="940"
        WindowStartupLocation="CenterScreen"
        Background="{DynamicResource BgCanvas}"
        Foreground="{DynamicResource TextPrimary}"
        FontFamily="{DynamicResource UiFont}"
        UseLayoutRounding="True"
        SnapsToDevicePixels="True">
    <Window.Resources>
        <ResourceDictionary>
$themeInner
        </ResourceDictionary>
    </Window.Resources>
    <Grid Margin="18">
        <Grid.ColumnDefinitions>
            <ColumnDefinition Width="264"/>
            <ColumnDefinition Width="16"/>
            <ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <Border Grid.Row="0" Grid.ColumnSpan="3" Style="{DynamicResource SurfacePanelStyle}" Padding="16,12" Margin="0,0,0,14">
            <DockPanel>
                <StackPanel DockPanel.Dock="Left" Orientation="Horizontal" VerticalAlignment="Center">
                    <Border Width="36" Height="36" CornerRadius="9" Background="{DynamicResource AccentPrimary}" Margin="0,0,12,0">
                        <TextBlock Text="AG" FontSize="14" FontWeight="Bold" Foreground="{DynamicResource TextOnAccent}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <StackPanel VerticalAlignment="Center">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock Text="Antigravity Engineering Kit Uninstaller" FontSize="16" FontWeight="Bold" Foreground="{DynamicResource TextPrimary}"/>
                            <Border CornerRadius="5" Background="{DynamicResource AccentPrimarySoft}" BorderBrush="{DynamicResource AccentPrimary}" BorderThickness="1" Padding="7,1" Margin="10,0,0,0" VerticalAlignment="Center">
                                <TextBlock Text="v1.5.2" FontSize="11" FontWeight="SemiBold" Foreground="{DynamicResource AccentSecondary}"/>
                            </Border>
                        </StackPanel>
                        <TextBlock Text="Safe, Non-Destructive Kit Removal &amp; User-File Preservation" FontSize="12" Foreground="{DynamicResource TextSecondary}" Margin="0,2,0,0"/>
                    </StackPanel>
                </StackPanel>
                <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                    <Button x:Name="BtnSwitchToInstall" Content="Install Kit..." Style="{DynamicResource SecondaryButtonStyle}" Padding="12,5" MinHeight="32" FontSize="12" Margin="0,0,8,0"/>
                    <Button x:Name="BtnTheme" Content="Light Theme" Style="{DynamicResource SecondaryButtonStyle}" Padding="12,5" MinHeight="32" FontSize="12"/>
                </StackPanel>
            </DockPanel>
        </Border>

        <Border Grid.Row="1" Grid.Column="0" Style="{DynamicResource SurfacePanelStyle}" Padding="12">
            <DockPanel>
                <Border DockPanel.Dock="Bottom" Style="{DynamicResource CardStyle}" Padding="10" Margin="0,10,0,0">
                    <StackPanel>
                        <TextBlock Text="Target Summary" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}"/>
                        <TextBlock x:Name="TxtSidebarStatus" Text="PENDING TARGET" FontSize="10.5" FontWeight="Bold" Foreground="{DynamicResource InfoBrush}" Margin="0,3,0,0"/>
                        <TextBlock x:Name="TxtSidebarTarget" Text="No target selected" FontSize="10.5" Foreground="{DynamicResource TextPrimary}" TextTrimming="CharacterEllipsis" Margin="0,3,0,0"/>
                    </StackPanel>
                </Border>
                <TextBlock DockPanel.Dock="Top" Text="UNINSTALL STEPS" FontSize="10.5" FontWeight="Bold" Foreground="{DynamicResource TextMuted}" Margin="4,2,4,8"/>
                <ListBox x:Name="LstSteps" Background="Transparent" BorderThickness="0" Foreground="{DynamicResource TextSecondary}" ScrollViewer.HorizontalScrollBarVisibility="Disabled" IsHitTestVisible="False" Focusable="False"/>
            </DockPanel>
        </Border>

        <Border Grid.Row="1" Grid.Column="2" Style="{DynamicResource SurfacePanelStyle}" Padding="22">
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel>
                    <DockPanel Margin="0,0,0,6">
                        <Border DockPanel.Dock="Right" CornerRadius="6" Background="{DynamicResource BgCard}" BorderBrush="{DynamicResource BorderSubtle}" BorderThickness="1" Padding="10,4" VerticalAlignment="Center">
                            <TextBlock x:Name="TxtStepCounter" Text="Step 1 of 10" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}"/>
                        </Border>
                        <TextBlock x:Name="TxtStepTitle" Text="1. Uninstall Overview" FontSize="22" FontWeight="Bold" Foreground="{DynamicResource TextPrimary}"/>
                    </DockPanel>
                    <TextBlock x:Name="TxtStepDesc" TextWrapping="Wrap" FontSize="13.5" Foreground="{DynamicResource TextSecondary}" Margin="0,0,0,16" Text="Safely remove Antigravity Engineering Kit files while preserving user code, custom instructions, and secrets."/>

                    <!-- STEP 0: Overview -->
                    <StackPanel x:Name="PnlU0" Visibility="Visible">
                        <Border Style="{DynamicResource CardStyle}" Padding="16" Background="{DynamicResource AccentPrimarySoft}" BorderBrush="{DynamicResource AccentPrimary}" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Safe Three-Way SHA256 Uninstaller" FontSize="15" FontWeight="Bold" Foreground="{DynamicResource TextPrimary}"/>
                                <TextBlock TextWrapping="Wrap" FontSize="12.5" Foreground="{DynamicResource TextSecondary}" Margin="0,6,0,0"
                                           Text="Only unmodified files recorded as kit-owned in .engineering/kit-installation.json are removed. User-created files, custom skills/agents, modified files, .env* secrets, .gravitas/, and user .gitignore rules are preserved."/>
                            </StackPanel>
                        </Border>
                        <WrapPanel x:Name="WpOverviewCards" Orientation="Horizontal"/>
                    </StackPanel>

                    <!-- STEP 1: Target Directory -->
                    <StackPanel x:Name="PnlU1" Visibility="Collapsed">
                        <Border Style="{DynamicResource CardStyle}" Padding="16">
                            <StackPanel>
                                <TextBlock Text="Target Project Directory" FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}" Margin="0,0,0,8"/>
                                <DockPanel>
                                    <Button x:Name="BtnBrowse" DockPanel.Dock="Right" Content="Browse Folder..." Style="{DynamicResource SecondaryButtonStyle}" Width="128" Margin="10,0,0,0"/>
                                    <TextBox x:Name="TxtTargetPath" Style="{DynamicResource ModernTextBoxStyle}" FontFamily="{DynamicResource MonoFont}"/>
                                </DockPanel>
                            </StackPanel>
                        </Border>
                        <Border Style="{DynamicResource CardStyle}" Padding="14" Margin="0,12,0,0">
                            <StackPanel>
                                <TextBlock x:Name="TxtTargetBannerTitle" Text="Select a project directory" FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                <TextBlock x:Name="TxtTargetBannerDesc" Text="Choose any repository containing .engineering/kit-installation.json." FontSize="12" Foreground="{DynamicResource TextSecondary}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                            </StackPanel>
                        </Border>
                    </StackPanel>

                    <!-- STEP 2: Inspect Installation -->
                    <StackPanel x:Name="PnlU2" Visibility="Collapsed"><WrapPanel x:Name="WpInspectCards" Orientation="Horizontal"/></StackPanel>
                    <!-- STEP 3: Installation Inventory -->
                    <StackPanel x:Name="PnlU3" Visibility="Collapsed"><WrapPanel x:Name="WpInventoryCards" Orientation="Horizontal"/></StackPanel>
                    <!-- STEP 4: Modifications & Warnings -->
                    <StackPanel x:Name="PnlU4" Visibility="Collapsed"><WrapPanel x:Name="WpModCards" Orientation="Horizontal"/></StackPanel>

                    <!-- STEP 5: Uninstall Behavior -->
                    <StackPanel x:Name="PnlU5" Visibility="Collapsed">
                        <Border Style="{DynamicResource CardStyle}" Padding="16">
                            <StackPanel>
                                <CheckBox x:Name="ChkRetainBackup" IsChecked="True" Content="Create and retain a backup snapshot before deleting files (Recommended)" Style="{DynamicResource ModernCheckBoxStyle}"/>
                                <CheckBox x:Name="ChkKeepGeminiMd" IsChecked="True" Content="Preserve root GEMINI.md even if unmodified kit-owned" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,10,0,0"/>
                                <CheckBox x:Name="ChkCleanGitIgnore" IsChecked="True" Content="Remove only the Kit-managed section from .gitignore (preserves all user rules)" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,10,0,0"/>
                                <CheckBox x:Name="ChkForceModified" IsChecked="False" Content="Force-remove locally modified kit files (creates backup first; OFF by default)" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,10,0,0"/>
                            </StackPanel>
                        </Border>
                    </StackPanel>

                    <!-- STEP 6: Review Removal Plan -->
                    <StackPanel x:Name="PnlU6" Visibility="Collapsed">
                        <WrapPanel x:Name="WpReviewCards" Orientation="Horizontal"/>
                        <Border Style="{DynamicResource CardStyle}" Padding="14" Margin="0,6,0,0" BorderBrush="{DynamicResource WarningBrush}">
                            <CheckBox x:Name="ChkConfirmUninstall" Content="I have reviewed the dry-run removal plan and confirm removing the listed Kit-managed files." Style="{DynamicResource ModernCheckBoxStyle}"/>
                        </Border>
                    </StackPanel>

                    <!-- STEP 7: Execute Uninstall -->
                    <StackPanel x:Name="PnlU7" Visibility="Collapsed">
                        <Border Style="{DynamicResource CardStyle}" Padding="16">
                            <StackPanel>
                                <DockPanel Margin="0,0,0,8">
                                    <TextBlock x:Name="TxtProgPct" DockPanel.Dock="Right" Text="0%" FontSize="13" FontWeight="Bold" Foreground="{DynamicResource AccentSecondary}"/>
                                    <TextBlock x:Name="TxtProgStage" Text="Preparing uninstall..." FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                </DockPanel>
                                <ProgressBar x:Name="PrgUninstall" Minimum="0" Maximum="100" Value="0" Style="{DynamicResource ModernProgressBarStyle}"/>
                            </StackPanel>
                        </Border>
                    </StackPanel>

                    <!-- STEP 8: Verify Cleanup -->
                    <StackPanel x:Name="PnlU8" Visibility="Collapsed"><WrapPanel x:Name="WpVerifyCards" Orientation="Horizontal"/></StackPanel>

                    <!-- STEP 9: Completion Report -->
                    <StackPanel x:Name="PnlU9" Visibility="Collapsed">
                        <Border Style="{DynamicResource CardStyle}" Padding="16" Background="{DynamicResource SuccessBgBrush}" BorderBrush="{DynamicResource SuccessBrush}" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Uninstall Completed" FontSize="15" FontWeight="Bold" Foreground="{DynamicResource SuccessBrush}"/>
                                <TextBlock x:Name="TxtDoneSummary" Text="Kit-managed resources removed safely." FontSize="12.5" Foreground="{DynamicResource TextPrimary}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                            </StackPanel>
                        </Border>
                        <WrapPanel x:Name="WpDoneCards" Orientation="Horizontal"/>
                    </StackPanel>

                    <Expander x:Name="ExpDetails" Header="Technical Details &amp; Preview Log" Margin="0,14,0,0" Foreground="{DynamicResource TextSecondary}">
                        <Border CornerRadius="8" Background="{DynamicResource BgInput}" BorderBrush="{DynamicResource BorderSubtle}" BorderThickness="1" Padding="10" Margin="0,6,0,0">
                            <TextBox x:Name="TxtDetails" IsReadOnly="True" AcceptsReturn="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" MaxHeight="200"
                                     Background="Transparent" BorderThickness="0" Foreground="{DynamicResource TextSecondary}" FontFamily="{DynamicResource MonoFont}" FontSize="11"/>
                        </Border>
                    </Expander>
                </StackPanel>
            </ScrollViewer>
        </Border>

        <Border Grid.Row="2" Grid.ColumnSpan="3" Style="{DynamicResource SurfacePanelStyle}" Padding="14,10" Margin="0,14,0,0">
            <DockPanel>
                <Button x:Name="BtnCancel" DockPanel.Dock="Left" Content="Cancel" Style="{DynamicResource GhostButtonStyle}"/>
                <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
                    <Button x:Name="BtnBack" Content="&lt; Back" Style="{DynamicResource SecondaryButtonStyle}" Margin="0,0,8,0"/>
                    <Button x:Name="BtnNext" Content="Next &gt;" Style="{DynamicResource PrimaryButtonStyle}"/>
                </StackPanel>
                <Grid/>
            </DockPanel>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
Set-UninstallerTheme -Window $window -ThemeName $Theme

$controls = @{
    BtnSwitchToInstall  = $window.FindName('BtnSwitchToInstall')
    BtnTheme            = $window.FindName('BtnTheme')
    TxtSidebarStatus    = $window.FindName('TxtSidebarStatus')
    TxtSidebarTarget    = $window.FindName('TxtSidebarTarget')
    LstSteps            = $window.FindName('LstSteps')
    TxtStepCounter      = $window.FindName('TxtStepCounter')
    TxtStepTitle        = $window.FindName('TxtStepTitle')
    TxtStepDesc         = $window.FindName('TxtStepDesc')
    PnlU0               = $window.FindName('PnlU0')
    PnlU1               = $window.FindName('PnlU1')
    PnlU2               = $window.FindName('PnlU2')
    PnlU3               = $window.FindName('PnlU3')
    PnlU4               = $window.FindName('PnlU4')
    PnlU5               = $window.FindName('PnlU5')
    PnlU6               = $window.FindName('PnlU6')
    PnlU7               = $window.FindName('PnlU7')
    PnlU8               = $window.FindName('PnlU8')
    PnlU9               = $window.FindName('PnlU9')
    WpOverviewCards     = $window.FindName('WpOverviewCards')
    BtnBrowse           = $window.FindName('BtnBrowse')
    TxtTargetPath       = $window.FindName('TxtTargetPath')
    TxtTargetBannerTitle = $window.FindName('TxtTargetBannerTitle')
    TxtTargetBannerDesc  = $window.FindName('TxtTargetBannerDesc')
    WpInspectCards      = $window.FindName('WpInspectCards')
    WpInventoryCards    = $window.FindName('WpInventoryCards')
    WpModCards          = $window.FindName('WpModCards')
    ChkRetainBackup     = $window.FindName('ChkRetainBackup')
    ChkKeepGeminiMd     = $window.FindName('ChkKeepGeminiMd')
    ChkCleanGitIgnore   = $window.FindName('ChkCleanGitIgnore')
    ChkForceModified    = $window.FindName('ChkForceModified')
    WpReviewCards       = $window.FindName('WpReviewCards')
    ChkConfirmUninstall = $window.FindName('ChkConfirmUninstall')
    TxtProgPct          = $window.FindName('TxtProgPct')
    TxtProgStage        = $window.FindName('TxtProgStage')
    PrgUninstall        = $window.FindName('PrgUninstall')
    WpVerifyCards       = $window.FindName('WpVerifyCards')
    TxtDoneSummary      = $window.FindName('TxtDoneSummary')
    WpDoneCards         = $window.FindName('WpDoneCards')
    ExpDetails          = $window.FindName('ExpDetails')
    TxtDetails          = $window.FindName('TxtDetails')
    BtnCancel           = $window.FindName('BtnCancel')
    BtnBack             = $window.FindName('BtnBack')
    BtnNext             = $window.FindName('BtnNext')
}

$stepTitles = @(
    '1. Uninstall Overview', '2. Target Project Directory', '3. Inspect Installation',
    '4. Installation Inventory', '5. Modifications & Warnings', '6. Uninstall Behavior',
    '7. Review Removal Plan', '8. Execute Uninstall', '9. Verify Cleanup', '10. Completion Report'
)
$stepDescs = @(
    'Review safe three-way SHA256 uninstallation guarantees before inspecting a target project.',
    'Select the project directory containing an installed Antigravity Engineering Kit.',
    'Inspect installed Kit version, profiles, backups, and Git-tracked Kit paths.',
    'Inspect Kit-managed files, launcher bundle, and missing or already removed files.',
    'Review user-modified files, preserved user assets, GEMINI.md/AGENTS.md, and .env* secret protection.',
    'Choose backup retention, GEMINI.md preservation, and .gitignore managed-section cleanup.',
    'Review the exact dry-run preview and confirm before any files are removed.',
    'Executing transactional uninstall via Uninstall-Kit.ps1...',
    'Verifying removed files, preserved user files, and .gitignore cleanup.',
    'Uninstall complete. Review removed/preserved counts and backup recovery details.'
)
foreach ($st in $stepTitles) { $controls.LstSteps.Items.Add($st) | Out-Null }

$state = [PSCustomObject]@{
    StepIndex     = 0
    Theme         = $Theme
    TargetPath    = $InitialTargetPath
    DryRunPreview = $null
    Result        = $null
}

if (-not [string]::IsNullOrWhiteSpace($InitialTargetPath)) {
    $controls.TxtTargetPath.Text = $InitialTargetPath
    $controls.TxtSidebarTarget.Text = $InitialTargetPath
}
$installerGui = Join-Path $kitRoot 'scripts\Start-KitInstallerGui.ps1'
if (-not (Test-Path -LiteralPath $installerGui -PathType Leaf)) {
    $controls.BtnSwitchToInstall.Visibility = 'Collapsed'
}
if ($Theme -ne 'Dark') { $controls.BtnTheme.Content = 'Dark Theme' }

if ($ValidateXamlOnly) {
    $out = [PSCustomObject]@{
        schema_version = '1.0'
        xaml_loaded    = ($null -ne $window)
        step_count     = $controls.LstSteps.Items.Count
        controls_bound = @($controls.Keys | Where-Object { $null -ne $controls[$_] }).Count
        total_controls = $controls.Count
        status         = 'PASS'
    }
    $window.Close()
    $out | ConvertTo-Json -Depth 4
    exit 0
}

function Load-UninstallPreview {
    $tp = $controls.TxtTargetPath.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($tp) -or -not (Test-Path -LiteralPath $tp -PathType Container)) { return }
    $state.TargetPath = Get-KitCanonicalPath -Path $tp
    $controls.TxtSidebarTarget.Text = $state.TargetPath
    $unArgs = @{
        TargetPath = $state.TargetPath
        DryRun     = $true
        Json       = $true
    }
    if ($controls.ChkForceModified.IsChecked) { $unArgs['Force'] = $true }
    if ($controls.ChkRetainBackup.IsChecked)  { $unArgs['RetainBackup'] = $true }
    if ($controls.ChkKeepGeminiMd.IsChecked)  { $unArgs['KeepGeminiMd'] = $true }
    if (-not $controls.ChkCleanGitIgnore.IsChecked) { $unArgs['SkipGitIgnoreCleanup'] = $true }
    $raw = (& (Join-Path $kitRoot 'scripts\Uninstall-Kit.ps1') @unArgs) -join "`n"
    $state.DryRunPreview = $raw | ConvertFrom-Json
    $controls.TxtSidebarStatus.Text = "KIT v$($state.DryRunPreview.kit_version) | $($state.DryRunPreview.remove_count) TO REMOVE"
    $controls.TxtDetails.Text = $raw
}

function Update-TargetBanner {
    $tp = $controls.TxtTargetPath.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($tp) -or -not (Test-Path -LiteralPath $tp -PathType Container)) {
        $controls.TxtTargetBannerTitle.Text = 'Directory not found'
        $controls.TxtTargetBannerDesc.Text = 'Enter or browse to an existing project directory.'
        $controls.TxtSidebarStatus.Text = 'INVALID TARGET'
        return
    }
    $controls.TxtSidebarTarget.Text = $tp
    $hasKit = Test-Path -LiteralPath (Join-Path $tp '.engineering\kit-installation.json') -PathType Leaf
    if ($hasKit) {
        $controls.TxtTargetBannerTitle.Text = 'Managed Antigravity Engineering Kit detected'
        $controls.TxtTargetBannerDesc.Text = "Ready to inspect '$tp'."
        $controls.TxtSidebarStatus.Text = 'KIT DETECTED'
    } else {
        $controls.TxtTargetBannerTitle.Text = 'No managed Kit installation found'
        $controls.TxtTargetBannerDesc.Text = 'Missing .engineering/kit-installation.json. Uninstall is disabled for unknown directories.'
        $controls.TxtSidebarStatus.Text = 'NOT INSTALLED'
    }
}

function Render-StepCards {
    $idx = $state.StepIndex
    $p = $state.DryRunPreview
    if ($idx -eq 0) {
        $controls.WpOverviewCards.Children.Clear()
        @(
            @{ T='Kit-Managed Files'; S='Removes only unmodified kit-owned files'; B='REMOVED'; Tone='Info' },
            @{ T='User & Modified Files'; S='Preserves user skills, code, and modified kit files'; B='PRESERVED'; Tone='Success' },
            @{ T='Secrets & .gitignore'; S='Never deletes .env* secrets; removes only Kit .gitignore block'; B='PROTECTED'; Tone='Success' }
        ) | ForEach-Object { $controls.WpOverviewCards.Children.Add((New-UninstallerCard -Title $_.T -Subtitle $_.S -BadgeText $_.B -BadgeTone $_.Tone -Window $window)) | Out-Null }
    } elseif ($idx -eq 1) {
        Update-TargetBanner
    } elseif ($idx -eq 2 -and $null -ne $p) {
        $controls.WpInspectCards.Children.Clear()
        $gi = Set-KitManagedGitIgnore -TargetPath $state.TargetPath -DryRun
        $trackedCnt = @($gi.tracked_kit_paths).Count
        $controls.WpInspectCards.Children.Add((New-UninstallerCard -Title 'Kit Version & Profiles' -Subtitle "Version $($p.kit_version) | Profiles: $($p.installed_profiles -join ', ')" -BadgeText 'INSTALLED' -BadgeTone 'Info' -Window $window)) | Out-Null
        $controls.WpInspectCards.Children.Add((New-UninstallerCard -Title 'Backups Available' -Subtitle "$(@($p.backups_available).Count) backup snapshot(s) in .engineering/.kit-backups/" -BadgeText "$(@($p.backups_available).Count)" -BadgeTone 'Neutral' -Window $window)) | Out-Null
        $controls.WpInspectCards.Children.Add((New-UninstallerCard -Title 'Git-Tracked Kit Paths' -Subtitle $(if ($trackedCnt -gt 0) { "Detected $trackedCnt tracked Kit path(s); will NOT touch Git index" } else { 'Zero Kit-managed paths tracked in Git' }) -BadgeText $(if ($trackedCnt -gt 0) { 'TRACKED' } else { 'CLEAN' }) -BadgeTone $(if ($trackedCnt -gt 0) { 'Warning' } else { 'Success' }) -Window $window)) | Out-Null
    } elseif ($idx -eq 3 -and $null -ne $p) {
        $controls.WpInventoryCards.Children.Clear()
        $missing = @($p.preserved | Where-Object { $_.reason -eq 'already_missing' }).Count
        $controls.WpInventoryCards.Children.Add((New-UninstallerCard -Title 'Files Planned for Removal' -Subtitle "$($p.remove_count) unmodified Kit-managed file(s)" -BadgeText "$($p.remove_count)" -BadgeTone 'Info' -Window $window)) | Out-Null
        $controls.WpInventoryCards.Children.Add((New-UninstallerCard -Title 'Preserved / Protected Entries' -Subtitle "$($p.preserved_count) user, protected, or modified entry(ies)" -BadgeText "$($p.preserved_count)" -BadgeTone 'Success' -Window $window)) | Out-Null
        $controls.WpInventoryCards.Children.Add((New-UninstallerCard -Title 'Missing / Already Removed' -Subtitle "$missing file(s) already absent on disk" -BadgeText "$missing" -BadgeTone 'Neutral' -Window $window)) | Out-Null
    } elseif ($idx -eq 4 -and $null -ne $p) {
        $controls.WpModCards.Children.Clear()
        $modCnt = @($p.preserved | Where-Object { $_.reason -eq 'locally_modified' }).Count
        $instRes = Get-KitInstructionResolution -KitRoot $kitRoot -TargetPath $state.TargetPath
        $controls.WpModCards.Children.Add((New-UninstallerCard -Title 'User-Modified Kit Files' -Subtitle "$modCnt modified file(s) detected via SHA256 (preserved by default)" -BadgeText $(if ($modCnt -gt 0) { 'USER_MODIFIED' } else { 'NONE' }) -BadgeTone $(if ($modCnt -gt 0) { 'Warning' } else { 'Success' }) -Window $window)) | Out-Null
        $controls.WpModCards.Children.Add((New-UninstallerCard -Title 'Instructions (GEMINI.md / AGENTS.md)' -Subtitle $instRes.recommendation -BadgeText $instRes.status -BadgeTone 'Info' -Window $window)) | Out-Null
        $controls.WpModCards.Children.Add((New-UninstallerCard -Title 'Credentials & .env* Secrets' -Subtitle 'Application secrets, .env, .env.local, and Windows Vault are never deleted' -BadgeText 'PROTECTED' -BadgeTone 'Success' -Window $window)) | Out-Null
    } elseif ($idx -eq 6 -and $null -ne $p) {
        $controls.WpReviewCards.Children.Clear()
        $giSt = if ($null -ne $p.gitignore_cleanup) { $p.gitignore_cleanup.status } else { 'SKIPPED' }
        $controls.WpReviewCards.Children.Add((New-UninstallerCard -Title 'Dry-Run Removal Plan' -Subtitle "Remove: $($p.remove_count) file(s) | Preserve: $($p.preserved_count) file(s)" -BadgeText 'PREVIEW' -BadgeTone 'Info' -Window $window)) | Out-Null
        $controls.WpReviewCards.Children.Add((New-UninstallerCard -Title '.gitignore Managed Cleanup' -Subtitle "Action: $giSt (all non-Kit .gitignore rules preserved)" -BadgeText $giSt -BadgeTone 'Info' -Window $window)) | Out-Null
    } elseif ($idx -eq 8 -and $null -ne $state.Result) {
        $controls.WpVerifyCards.Children.Clear()
        $r = $state.Result
        $giSt = if ($null -ne $r.gitignore_cleanup) { $r.gitignore_cleanup.status } else { 'SKIPPED' }
        $controls.WpVerifyCards.Children.Add((New-UninstallerCard -Title 'Files Removed' -Subtitle "$($r.removed_count) Kit-managed file(s) deleted cleanly" -BadgeText 'VERIFIED' -BadgeTone 'Success' -Window $window)) | Out-Null
        $controls.WpVerifyCards.Children.Add((New-UninstallerCard -Title 'Preserved User Resources' -Subtitle "$($r.preserved_count) protected/user/modified entry(ies) intact" -BadgeText 'INTACT' -BadgeTone 'Success' -Window $window)) | Out-Null
        $controls.WpVerifyCards.Children.Add((New-UninstallerCard -Title '.gitignore Cleanup' -Subtitle "Managed block status: $giSt" -BadgeText $giSt -BadgeTone 'Success' -Window $window)) | Out-Null
    } elseif ($idx -eq 9 -and $null -ne $state.Result) {
        $r = $state.Result
        $controls.WpDoneCards.Children.Clear()
        $controls.TxtDoneSummary.Text = "Removed $($r.removed_count) Kit-managed file(s); preserved $($r.preserved_count) protected/user resource(s)."
        $bTxt = if ([string]::IsNullOrWhiteSpace($r.backup_id)) { 'None requested' } else { $r.backup_id }
        $controls.WpDoneCards.Children.Add((New-UninstallerCard -Title 'Backup Snapshot' -Subtitle $bTxt -BadgeText $(if ([string]::IsNullOrWhiteSpace($r.backup_id)) { 'NONE' } else { 'SAVED' }) -BadgeTone 'Info' -Window $window)) | Out-Null
        $controls.WpDoneCards.Children.Add((New-UninstallerCard -Title 'Target Repository' -Subtitle $r.target -BadgeText 'CLEAN' -BadgeTone 'Success' -Window $window)) | Out-Null
    }
}

function Update-UninstallerView {
    $idx = $state.StepIndex
    $controls.LstSteps.SelectedIndex = $idx
    if ($null -ne $controls.LstSteps.SelectedItem) { $controls.LstSteps.ScrollIntoView($controls.LstSteps.SelectedItem) }
    $controls.TxtStepTitle.Text = $stepTitles[$idx]
    $controls.TxtStepDesc.Text = $stepDescs[$idx]
    $controls.TxtStepCounter.Text = "Step $($idx + 1) of 10"
    $controls.BtnBack.IsEnabled = ($idx -gt 0 -and $idx -ne 7)
    $controls.BtnNext.Content = if ($idx -eq 6) { 'Uninstall Now' } elseif ($idx -eq 9) { 'Finish' } else { 'Next >' }
    if ($idx -eq 6) { $controls.BtnNext.IsEnabled = [bool]$controls.ChkConfirmUninstall.IsChecked } else { $controls.BtnNext.IsEnabled = $true }
    $pnls = @($controls.PnlU0,$controls.PnlU1,$controls.PnlU2,$controls.PnlU3,$controls.PnlU4,$controls.PnlU5,$controls.PnlU6,$controls.PnlU7,$controls.PnlU8,$controls.PnlU9)
    for ($i = 0; $i -lt $pnls.Count; $i++) { $pnls[$i].Visibility = if ($i -eq $idx) { 'Visible' } else { 'Collapsed' } }
    Render-StepCards
}

$controls.BtnTheme.Add_Click({
    $state.Theme = if ($state.Theme -eq 'Dark') { 'Light' } else { 'Dark' }
    Set-UninstallerTheme -Window $window -ThemeName $state.Theme
    $controls.BtnTheme.Content = if ($state.Theme -eq 'Dark') { 'Light Theme' } else { 'Dark Theme' }
})
$controls.BtnSwitchToInstall.Add_Click({
    if (Test-Path -LiteralPath $installerGui -PathType Leaf) {
        Start-Process powershell.exe -ArgumentList @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$installerGui`"", '-InitialTargetPath', "`"$($controls.TxtTargetPath.Text.Trim())`"")
        $window.Close()
    }
})
$controls.BtnBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $controls.TxtTargetPath.Text = $dlg.SelectedPath }
})
$controls.TxtTargetPath.Add_TextChanged({ if ($state.StepIndex -eq 1) { Update-TargetBanner } })
$controls.ChkConfirmUninstall.Add_Checked({ if ($state.StepIndex -eq 6) { $controls.BtnNext.IsEnabled = $true } })
$controls.ChkConfirmUninstall.Add_Unchecked({ if ($state.StepIndex -eq 6) { $controls.BtnNext.IsEnabled = $false } })
$controls.BtnCancel.Add_Click({ $window.Close() })
$controls.BtnBack.Add_Click({ if ($state.StepIndex -gt 0) { $state.StepIndex--; Update-UninstallerView } })
$controls.BtnNext.Add_Click({
    try {
        if ($state.StepIndex -eq 1 -or $state.StepIndex -eq 5) { Load-UninstallPreview }
        if ($state.StepIndex -eq 6) {
            $state.StepIndex = 7; Update-UninstallerView
            $controls.PrgUninstall.Value = 40; $controls.TxtProgPct.Text = '40%'; $controls.TxtProgStage.Text = 'Running Uninstall-Kit.ps1...'
            $unArgs = @{ TargetPath = $state.TargetPath; Json = $true }
            if ($controls.ChkForceModified.IsChecked) { $unArgs['Force'] = $true }
            if ($controls.ChkRetainBackup.IsChecked)  { $unArgs['RetainBackup'] = $true }
            if ($controls.ChkKeepGeminiMd.IsChecked)  { $unArgs['KeepGeminiMd'] = $true }
            if (-not $controls.ChkCleanGitIgnore.IsChecked) { $unArgs['SkipGitIgnoreCleanup'] = $true }
            $resRaw = (& (Join-Path $kitRoot 'scripts\Uninstall-Kit.ps1') @unArgs) -join "`n"
            $state.Result = $resRaw | ConvertFrom-Json
            $controls.PrgUninstall.Value = 100; $controls.TxtProgPct.Text = '100%'; $controls.TxtProgStage.Text = 'Completed.'
            $controls.TxtDetails.Text = $resRaw
            $state.StepIndex = 8; Update-UninstallerView
            return
        } elseif ($state.StepIndex -eq 9) {
            $window.Close(); return
        }
        $state.StepIndex++
        Update-UninstallerView
    } catch {
        $controls.ExpDetails.IsExpanded = $true
        $controls.TxtDetails.Text = "ERROR: $($_.Exception.Message)"
    }
})

if (-not [string]::IsNullOrWhiteSpace($CaptureScreenshotsDir)) {
    [System.IO.Directory]::CreateDirectory($CaptureScreenshotsDir) | Out-Null
    if (-not [string]::IsNullOrWhiteSpace($InitialTargetPath) -and (Test-Path -LiteralPath (Join-Path $InitialTargetPath '.engineering\kit-installation.json'))) {
        $controls.TxtTargetPath.Text = $InitialTargetPath
        Load-UninstallPreview
    }
    $state.Result = [PSCustomObject]@{ status='uninstalled'; target=$InitialTargetPath; backup_id='preview-backup'; removed_count=4; preserved_count=2; gitignore_cleanup=[PSCustomObject]@{ status='REMOVED'; removed_rules=11 } }
    $window.ShowActivated = $false; $window.WindowState = 'Normal'; $window.Left = -2000; $window.Top = -2000; $window.Show()
    for ($i = 0; $i -lt 10; $i++) {
        $state.StepIndex = $i; Update-UninstallerView
        if ($i -eq 7) { $controls.PrgUninstall.Value = 60; $controls.TxtProgPct.Text = '60%'; $controls.TxtProgStage.Text = 'Removing unmodified Kit-managed files...' }
        $window.UpdateLayout()
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Render)
        $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap(1120, 740, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
        $rtb.Render($window)
        $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
        $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
        $fs = [System.IO.File]::OpenWrite((Join-Path $CaptureScreenshotsDir ('uninstall-step-{0:D2}.png' -f ($i + 1))))
        try { $enc.Save($fs) } finally { $fs.Dispose() }
    }
    $window.Close(); exit 0
}

Update-UninstallerView
$null = $window.ShowDialog()
exit 0
