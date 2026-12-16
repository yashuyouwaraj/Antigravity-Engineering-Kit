<#
.SYNOPSIS
    Official Windows 11 Native WPF Graphical Installer & Project Bootstrapper (v1.5.2).
.DESCRIPTION
    Orchestrates existing Antigravity-Engineering-Kit v1.5.1/v1.5.2 engines through a
    14-step Guided or Advanced WPF wizard with Back/Next/Cancel/Retry/Resume, live
    Runspace progress, reuse-first skill resolution, multi-agent activation, Win32
    Credential Manager + framework-aware .env/.env.local protection, and Project AI
    Readiness verification.
    Supports -ValidateXamlOnly for headless automated testing and -CaptureScreenshotsDir
    for automated visual verification of all 14 rendered screens.
#>

[CmdletBinding()]
param(
    [string]$InitialTargetPath = '',
    [switch]$ValidateXamlOnly,
    [string]$CaptureScreenshotsDir = '',
    [ValidateSet('Dark', 'Light')]
    [string]$Theme = 'Dark',
    [switch]$CaptureRuntimeVerified
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')
. (Join-Path $kitRoot 'scripts\gui\Kit-GuiState.ps1')
. (Join-Path $kitRoot 'scripts\gui\Kit-GuiViewModels.ps1')

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$themePath = Join-Path $kitRoot 'scripts\gui\Kit-GuiTheme.xaml'
$themeRaw = [System.IO.File]::ReadAllText($themePath)
$themeInner = ($themeRaw -replace '(?s)^.*?<ResourceDictionary[^>]*>', '') -replace '</ResourceDictionary>\s*$', ''

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Antigravity Engineering Kit v1.5.2 - Installer &amp; Environment Bootstrapper"
        Height="760" Width="1140" MinHeight="660" MinWidth="960"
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
            <ColumnDefinition Width="268"/>
            <ColumnDefinition Width="16"/>
            <ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Top Application Header -->
        <Border Grid.Row="0" Grid.ColumnSpan="3" Style="{DynamicResource SurfacePanelStyle}" Padding="16,12" Margin="0,0,0,14">
            <DockPanel>
                <StackPanel DockPanel.Dock="Left" Orientation="Horizontal" VerticalAlignment="Center">
                    <Border Width="36" Height="36" CornerRadius="9" Background="{DynamicResource AccentPrimary}" Margin="0,0,12,0">
                        <TextBlock Text="AG" FontSize="14" FontWeight="Bold" Foreground="{DynamicResource TextOnAccent}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    </Border>
                    <StackPanel VerticalAlignment="Center">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock Text="Antigravity Engineering Kit" FontSize="16" FontWeight="Bold" Foreground="{DynamicResource TextPrimary}"/>
                            <Border CornerRadius="5" Background="{DynamicResource AccentPrimarySoft}" BorderBrush="{DynamicResource AccentPrimary}" BorderThickness="1" Padding="7,1" Margin="10,0,0,0" VerticalAlignment="Center">
                                <TextBlock Text="v1.5.2" FontSize="11" FontWeight="SemiBold" Foreground="{DynamicResource AccentSecondary}"/>
                            </Border>
                        </StackPanel>
                        <TextBlock x:Name="TxtSubtitle" Text="Gemini-Only AI Development Environment Bootstrapper" FontSize="12" Foreground="{DynamicResource TextSecondary}" Margin="0,2,0,0"/>
                    </StackPanel>
                </StackPanel>

                <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock Text="Mode" FontSize="12" Foreground="{DynamicResource TextSecondary}" VerticalAlignment="Center" Margin="0,0,8,0"/>
                    <ComboBox x:Name="CmbMode" Width="116" SelectedIndex="0" Style="{DynamicResource ModernComboBoxStyle}" Margin="0,0,10,0" AutomationProperties.Name="Installer Mode">
                        <ComboBoxItem Content="Guided"/>
                        <ComboBoxItem Content="Advanced"/>
                    </ComboBox>
                    <Button x:Name="BtnLaunchUninstall" Content="Uninstall Kit..." Style="{DynamicResource GhostButtonStyle}" Padding="10,5" MinHeight="32" FontSize="12" Margin="0,0,8,0" AutomationProperties.Name="Open Visual Uninstaller"/>
                    <Button x:Name="BtnTheme" Content="Light Theme" Style="{DynamicResource SecondaryButtonStyle}" Padding="12,5" MinHeight="32" FontSize="12" Margin="0,0,8,0" AutomationProperties.Name="Toggle Light or Dark Theme"/>
                    <Button x:Name="BtnHelp" Content="Help" Style="{DynamicResource GhostButtonStyle}" Padding="10,5" MinHeight="32" FontSize="12" AutomationProperties.Name="Contextual Help"/>
                </StackPanel>
            </DockPanel>
        </Border>

        <!-- Left Sidebar Stepper -->
        <Border Grid.Row="1" Grid.Column="0" Style="{DynamicResource SurfacePanelStyle}" Padding="12">
            <DockPanel>
                <Border DockPanel.Dock="Bottom" Style="{DynamicResource CardStyle}" Padding="10" Margin="0,10,0,0">
                    <StackPanel>
                        <TextBlock Text="Environment" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}"/>
                        <TextBlock x:Name="TxtSidebarEnvStatus" Text="PENDING TARGET" FontSize="10.5" FontWeight="Bold" Foreground="{DynamicResource TextMuted}" TextWrapping="Wrap" Margin="0,3,0,0"/>
                        <TextBlock x:Name="TxtSidebarTarget" Text="Project: No target selected" FontSize="10.5" Foreground="{DynamicResource TextPrimary}" TextTrimming="CharacterEllipsis" Margin="0,4,0,0"/>
                        <TextBlock x:Name="TxtSidebarEnvMeta1" Text="Version: 1.5.2 | NOT INSTALLED" FontSize="10.5" Foreground="{DynamicResource TextSecondary}" TextTrimming="CharacterEllipsis" Margin="0,2,0,0"/>
                        <TextBlock x:Name="TxtSidebarEnvMeta2" Text="Skills: 0 | Agents: 0 | MCP: NOT CONFIGURED" FontSize="10.5" Foreground="{DynamicResource TextMuted}" TextWrapping="Wrap" Margin="0,2,0,0"/>
                    </StackPanel>
                </Border>

                <StackPanel DockPanel.Dock="Top" Margin="4,2,4,8">
                    <TextBlock Text="WORKFLOW STEPS" FontSize="10.5" FontWeight="Bold" Foreground="{DynamicResource TextMuted}"/>
                </StackPanel>

                <ListBox x:Name="LstSteps" Background="Transparent" BorderThickness="0" Foreground="{DynamicResource TextSecondary}"
                         ScrollViewer.HorizontalScrollBarVisibility="Disabled" IsHitTestVisible="False" Focusable="False">
                    <ListBox.ItemContainerStyle>
                        <Style TargetType="ListBoxItem">
                            <Setter Property="Padding" Value="8,6"/>
                            <Setter Property="Margin" Value="0,1"/>
                            <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
                            <Setter Property="Template">
                                <Setter.Value>
                                    <ControlTemplate TargetType="ListBoxItem">
                                        <Border x:Name="ItemBd" CornerRadius="7" Padding="{TemplateBinding Padding}" Background="Transparent">
                                            <ContentPresenter/>
                                        </Border>
                                        <ControlTemplate.Triggers>
                                            <Trigger Property="IsSelected" Value="True">
                                                <Setter TargetName="ItemBd" Property="Background" Value="{DynamicResource AccentPrimarySoft}"/>
                                                <Setter Property="Foreground" Value="{DynamicResource TextPrimary}"/>
                                                <Setter Property="FontWeight" Value="SemiBold"/>
                                            </Trigger>
                                        </ControlTemplate.Triggers>
                                    </ControlTemplate>
                                </Setter.Value>
                            </Setter>
                        </Style>
                    </ListBox.ItemContainerStyle>
                </ListBox>
            </DockPanel>
        </Border>

        <!-- Main Workspace -->
        <Border Grid.Row="1" Grid.Column="2" Style="{DynamicResource SurfacePanelStyle}" Padding="22">
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="PnlContent">
                    <!-- Step Header -->
                    <DockPanel Margin="0,0,0,6">
                        <Border x:Name="BdgStepPill" DockPanel.Dock="Right" CornerRadius="6" Background="{DynamicResource BgCard}" BorderBrush="{DynamicResource BorderSubtle}" BorderThickness="1" Padding="10,4" VerticalAlignment="Center">
                            <TextBlock x:Name="TxtStepCounter" Text="Step 1 of 14" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}"/>
                        </Border>
                        <TextBlock x:Name="TxtStepTitle" Text="1. Welcome" FontSize="22" FontWeight="Bold" Foreground="{DynamicResource TextPrimary}"/>
                    </DockPanel>
                    <TextBlock x:Name="TxtStepDesc" TextWrapping="Wrap" FontSize="13.5" Foreground="{DynamicResource TextSecondary}" Margin="0,0,0,18"
                               Text="Initialize a verified, Gemini-only AI engineering environment in your repository without overwriting existing work."/>

                    <!-- STEP 0: Welcome -->
                    <StackPanel x:Name="PnlStep0" Visibility="Visible">
                        <Border Style="{DynamicResource CardStyle}" Padding="18" Margin="0,0,0,14" Background="{DynamicResource AccentPrimarySoft}" BorderBrush="{DynamicResource AccentPrimary}">
                            <StackPanel>
                                <TextBlock Text="Production-Grade AI Engineering Workspace" FontSize="16" FontWeight="Bold" Foreground="{DynamicResource TextPrimary}"/>
                                <TextBlock TextWrapping="Wrap" FontSize="13" Foreground="{DynamicResource TextSecondary}" Margin="0,6,0,12"
                                           Text="Bootstrap curated engineering skills, Gravitas safety invariants, multi-agent role routing, and ACL-protected credentials in minutes - preserving every user-owned file."/>
                                <WrapPanel>
                                    <Border CornerRadius="6" Background="{DynamicResource SuccessBgBrush}" Padding="9,4" Margin="0,0,8,4">
                                        <TextBlock Text="139 Curated Skills" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource SuccessBrush}"/>
                                    </Border>
                                    <Border CornerRadius="6" Background="{DynamicResource InfoBgBrush}" Padding="9,4" Margin="0,0,8,4">
                                        <TextBlock Text="Win32 Vault + .env Protection" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource InfoBrush}"/>
                                    </Border>
                                    <Border CornerRadius="6" Background="{DynamicResource BgCard}" Padding="9,4" Margin="0,0,8,4">
                                        <TextBlock Text="Non-Destructive &amp; Rollback Safe" FontSize="11.5" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                    </Border>
                                </WrapPanel>
                            </StackPanel>
                        </Border>

                        <TextBlock Text="Choose Your Setup Experience" FontSize="13.5" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}" Margin="0,0,0,8"/>
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="12"/>
                                <ColumnDefinition Width="*"/>
                            </Grid.ColumnDefinitions>
                            <Border Grid.Column="0" Style="{DynamicResource CardStyle}">
                                <StackPanel>
                                    <TextBlock Text="Guided Mode (Default)" FontSize="13.5" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                    <TextBlock TextWrapping="Wrap" FontSize="12" Foreground="{DynamicResource TextSecondary}" Margin="0,4,0,0"
                                               Text="Smart stack-matched defaults, automatic dependency resolution, and clear safety checkpoints."/>
                                </StackPanel>
                            </Border>
                            <Border Grid.Column="2" Style="{DynamicResource CardStyle}">
                                <StackPanel>
                                    <TextBlock Text="Advanced Mode" FontSize="13.5" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                    <TextBlock TextWrapping="Wrap" FontSize="12" Foreground="{DynamicResource TextSecondary}" Margin="0,4,0,0"
                                               Text="Full control over profile selection, 139-skill filtering, custom MCP routing, and diagnostics."/>
                                </StackPanel>
                            </Border>
                        </Grid>
                    </StackPanel>

                    <!-- STEP 1: Project Directory (PnlTarget preserved) -->
                    <StackPanel x:Name="PnlTarget" Visibility="Collapsed" Margin="0,0,0,12">
                        <Border Style="{DynamicResource CardStyle}" Padding="16">
                            <StackPanel>
                                <TextBlock Text="Target Repository Path" FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}" Margin="0,0,0,8"/>
                                <DockPanel>
                                    <Button x:Name="BtnBrowse" DockPanel.Dock="Right" Content="Browse Folder..." Style="{DynamicResource SecondaryButtonStyle}" Width="128" Margin="10,0,0,0" AutomationProperties.Name="Browse Target Project Directory"/>
                                    <TextBox x:Name="TxtTargetPath" Style="{DynamicResource ModernTextBoxStyle}" FontFamily="{DynamicResource MonoFont}" AutomationProperties.Name="Target Project Directory Path"/>
                                </DockPanel>
                                <CheckBox x:Name="ChkCreateDir" Content="Create directory automatically if it does not exist" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,12,0,0"/>
                            </StackPanel>
                        </Border>
                        <Border x:Name="BdrTargetStatus" Style="{DynamicResource CardStyle}" Margin="0,10,0,0" Padding="14">
                            <StackPanel>
                                <TextBlock x:Name="TxtTargetValidationTitle" Text="Waiting for directory path" FontSize="13" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                <TextBlock x:Name="TxtTargetValidationDesc" Text="Select an existing repository or specify a new folder path to inspect." FontSize="12" Foreground="{DynamicResource TextSecondary}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                            </StackPanel>
                        </Border>
                    </StackPanel>

                    <!-- STEP 2: Environment Detection -->
                    <StackPanel x:Name="PnlStep2" Visibility="Collapsed">
                        <WrapPanel x:Name="WpEnvCards" Orientation="Horizontal"/>
                    </StackPanel>

                    <!-- STEP 3: Project Analysis -->
                    <StackPanel x:Name="PnlStep3" Visibility="Collapsed">
                        <WrapPanel x:Name="WpAnalysisCards" Orientation="Horizontal"/>
                    </StackPanel>

                    <!-- STEP 4: Profile Selection (PnlChoice preserved) -->
                    <StackPanel x:Name="PnlChoice" Visibility="Collapsed" Margin="0,0,0,12">
                        <RadioButton x:Name="RadRecommended" GroupName="Choice" IsChecked="True" Style="{DynamicResource RadioCardStyle}" Margin="0,0,0,10">
                            <StackPanel>
                                <StackPanel Orientation="Horizontal">
                                    <TextBlock Text="Recommended Installation" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                    <Border CornerRadius="5" Background="{DynamicResource SuccessBgBrush}" Padding="7,2" Margin="10,0,0,0">
                                        <TextBlock Text="Best Match" FontSize="10.5" FontWeight="SemiBold" Foreground="{DynamicResource SuccessBrush}"/>
                                    </Border>
                                </StackPanel>
                                <TextBlock Text="Installs minimal stack-matched profiles tailored to your detected frameworks and project tools." FontSize="12" Foreground="{DynamicResource TextSecondary}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                            </StackPanel>
                        </RadioButton>

                        <RadioButton x:Name="RadComplete" GroupName="Choice" Style="{DynamicResource RadioCardStyle}" Margin="0,0,0,10">
                            <StackPanel>
                                <StackPanel Orientation="Horizontal">
                                    <TextBlock Text="Complete Engineering Kit" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                    <Border CornerRadius="5" Background="{DynamicResource InfoBgBrush}" Padding="7,2" Margin="10,0,0,0">
                                        <TextBlock Text="All 139 Skills" FontSize="10.5" FontWeight="SemiBold" Foreground="{DynamicResource InfoBrush}"/>
                                    </Border>
                                </StackPanel>
                                <TextBlock Text="Installs all 139 original kit skills and profiles while reusing matching global skills from ~/.agents/skills." FontSize="12" Foreground="{DynamicResource TextSecondary}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                            </StackPanel>
                        </RadioButton>

                        <RadioButton x:Name="RadCustom" GroupName="Choice" Style="{DynamicResource RadioCardStyle}" Margin="0,0,0,8">
                            <StackPanel>
                                <TextBlock Text="Custom Installation" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                <TextBlock Text="Specify comma-separated profile names (e.g., core, frontend, backend, quality, ai)." FontSize="12" Foreground="{DynamicResource TextSecondary}" TextWrapping="Wrap" Margin="0,4,0,0"/>
                            </StackPanel>
                        </RadioButton>

                        <TextBox x:Name="TxtCustomProfiles" Text="core,frontend,backend,quality" Style="{DynamicResource ModernTextBoxStyle}" FontFamily="{DynamicResource MonoFont}" Margin="0,4,0,0" Visibility="Collapsed" AutomationProperties.Name="Custom Profiles"/>
                    </StackPanel>

                    <!-- STEP 5: Skills & Resources -->
                    <StackPanel x:Name="PnlStep5" Visibility="Collapsed">
                        <DockPanel Margin="0,0,0,10">
                            <ComboBox x:Name="CmbSkillFilter" DockPanel.Dock="Right" Width="150" SelectedIndex="0" Style="{DynamicResource ModernComboBoxStyle}" Margin="10,0,0,0">
                                <ComboBoxItem Content="All Actions"/>
                                <ComboBoxItem Content="INSTALL"/>
                                <ComboBoxItem Content="GLOBAL_REUSED"/>
                                <ComboBoxItem Content="BLOCKED"/>
                            </ComboBox>
                            <TextBox x:Name="TxtSkillSearch" Style="{DynamicResource ModernTextBoxStyle}" ToolTip="Filter skills by name or profile"/>
                        </DockPanel>
                        <TextBlock x:Name="TxtSkillsSummary" Text="0 skills resolved" FontSize="12" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}" Margin="0,0,0,8"/>
                        <Border Style="{DynamicResource CardStyle}" Padding="8" MaxHeight="340">
                            <ScrollViewer VerticalScrollBarVisibility="Auto">
                                <StackPanel x:Name="SpSkillCards"/>
                            </ScrollViewer>
                        </Border>
                    </StackPanel>

                    <!-- STEP 6: Dependency Resolution -->
                    <StackPanel x:Name="PnlStep6" Visibility="Collapsed">
                        <StackPanel x:Name="SpDependencyCards"/>
                    </StackPanel>

                    <!-- STEP 7: Credential Configuration (PnlCreds preserved) -->
                    <StackPanel x:Name="PnlCreds" Visibility="Collapsed" Margin="0,0,0,12">
                        <Border Style="{DynamicResource CardStyle}" Padding="16" Margin="0,0,0,12">
                            <StackPanel>
                                <DockPanel Margin="0,0,0,10">
                                    <Border DockPanel.Dock="Right" CornerRadius="5" Background="{DynamicResource SuccessBgBrush}" Padding="8,2">
                                        <TextBlock Text="Optional - Zero-Key Core" FontSize="10.5" FontWeight="SemiBold" Foreground="{DynamicResource SuccessBrush}"/>
                                    </Border>
                                    <TextBlock Text="Optional Integration Secret (Not Required for Core Kit)" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                </DockPanel>

                                <CheckBox x:Name="ChkSkipCreds" Content="Skip credential configuration (core kit works with zero API keys)" IsChecked="True" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,0,0,12"/>

                                <TextBlock Text="Variable Name" FontSize="12" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}" Margin="0,0,0,4"/>
                                <TextBox x:Name="TxtCredVar" Style="{DynamicResource ModernTextBoxStyle}" FontFamily="{DynamicResource MonoFont}" Text="OPENAI_API_KEY" Margin="0,0,0,12" AutomationProperties.Name="Credential Variable Name"/>

                                <TextBlock Text="Secret Value (masked by default; never persisted in resume state or logs)" FontSize="12" FontWeight="SemiBold" Foreground="{DynamicResource TextSecondary}" Margin="0,0,0,4"/>
                                <DockPanel Margin="0,0,0,12">
                                    <Button x:Name="BtnToggleSecret" DockPanel.Dock="Right" Content="Show" Style="{DynamicResource SecondaryButtonStyle}" Width="74" Margin="8,0,0,0" AutomationProperties.Name="Show or Hide Secret"/>
                                    <Grid>
                                        <PasswordBox x:Name="PwdCredVal" Style="{DynamicResource ModernPasswordBoxStyle}" AutomationProperties.Name="Secret Value"/>
                                        <TextBox x:Name="TxtCredPlain" Style="{DynamicResource ModernTextBoxStyle}" FontFamily="{DynamicResource MonoFont}" Visibility="Collapsed" AutomationProperties.Name="Secret Value Visible"/>
                                    </Grid>
                                </DockPanel>

                                <StackPanel Orientation="Horizontal" Margin="0,2,0,0">
                                    <CheckBox x:Name="ChkStoreVault" Content="Store in Windows Credential Manager (Win32 API)" IsChecked="True" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,0,18,0"/>
                                    <CheckBox x:Name="ChkWriteEnv" Content="Write framework .env/.env.local + .env.example" IsChecked="True" Style="{DynamicResource ModernCheckBoxStyle}"/>
                                </StackPanel>
                            </StackPanel>
                        </Border>
                        <Border Style="{DynamicResource CardStyle}" Padding="12" Background="{DynamicResource InfoBgBrush}">
                            <TextBlock TextWrapping="Wrap" FontSize="12" Foreground="{DynamicResource TextPrimary}"
                                       Text="Security Boundary: Core skills, rules, and agents require zero API keys. Frontend-exposed names (NEXT_PUBLIC_*, VITE_*) are rejected for secrets."/>
                        </Border>
                    </StackPanel>

                    <!-- STEP 8: MCP & Integrations -->
                    <StackPanel x:Name="PnlStep8" Visibility="Collapsed">
                        <CheckBox x:Name="ChkSkipAllMcp" Content="Skip all optional MCP integrations (core kit succeeds without MCP)" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,0,0,10"/>
                        <StackPanel x:Name="SpMcpCards"/>
                    </StackPanel>

                    <!-- STEP 9: Multi-Agent Activation -->
                    <StackPanel x:Name="PnlStep9" Visibility="Collapsed">
                        <CheckBox x:Name="ChkSkipAgents" Content="Skip multi-agent activation (preserve existing setup; do not generate AGENT-ACTIVATION.md)" Style="{DynamicResource ModernCheckBoxStyle}" Margin="0,0,0,10"/>
                        <WrapPanel x:Name="WpAgentCards" Orientation="Horizontal"/>
                        <Border Style="{DynamicResource CardStyle}" Padding="12" Margin="0,6,0,0">
                            <TextBlock TextWrapping="Wrap" FontSize="12" Foreground="{DynamicResource TextSecondary}"
                                       Text="Note: Existing .agents/agents/*.md files are discovered and reused without overwriting. Live runtime delegation requires an active Antigravity Desktop session (NEEDS_RUNTIME_VERIFICATION)."/>
                        </Border>
                    </StackPanel>

                    <!-- STEP 10: Installation Review -->
                    <StackPanel x:Name="PnlStep10" Visibility="Collapsed">
                        <WrapPanel x:Name="WpReviewCards" Orientation="Horizontal"/>
                    </StackPanel>

                    <!-- STEP 11: Live Progress (PrgMain + TxtDetails preserved) -->
                    <StackPanel x:Name="PnlStep11" Visibility="Collapsed">
                        <Border Style="{DynamicResource CardStyle}" Padding="16" Margin="0,0,0,12">
                            <StackPanel>
                                <DockPanel Margin="0,0,0,8">
                                    <TextBlock x:Name="TxtProgressPct" DockPanel.Dock="Right" Text="0%" FontSize="15" FontWeight="Bold" Foreground="{DynamicResource AccentSecondary}"/>
                                    <TextBlock x:Name="TxtProgressStage" Text="Ready to start installation..." FontSize="13.5" FontWeight="SemiBold" Foreground="{DynamicResource TextPrimary}"/>
                                </DockPanel>
                                <ProgressBar x:Name="PrgMain" Style="{DynamicResource ModernProgressBarStyle}" Minimum="0" Maximum="100" Value="0" Visibility="Collapsed"/>
                            </StackPanel>
                        </Border>
                        <StackPanel x:Name="SpProgressTasks" Margin="0,0,0,10"/>
                    </StackPanel>

                    <!-- STEP 12: Verification & Readiness -->
                    <StackPanel x:Name="PnlStep12" Visibility="Collapsed">
                        <WrapPanel x:Name="WpReadinessCards" Orientation="Horizontal"/>
                    </StackPanel>

                    <!-- STEP 13: Completion Report -->
                    <StackPanel x:Name="PnlStep13" Visibility="Collapsed">
                        <Border Style="{DynamicResource CardStyle}" Padding="18" Background="{DynamicResource SuccessBgBrush}" BorderBrush="{DynamicResource SuccessBrush}" Margin="0,0,0,12">
                            <StackPanel>
                                <TextBlock Text="Environment Ready" FontSize="18" FontWeight="Bold" Foreground="{DynamicResource SuccessBrush}"/>
                                <TextBlock x:Name="TxtCompletionSummary" TextWrapping="Wrap" FontSize="13" Foreground="{DynamicResource TextPrimary}" Margin="0,6,0,12"
                                           Text="Antigravity Engineering Kit v1.5.2 has been installed and verified offline."/>
                                <StackPanel Orientation="Horizontal">
                                    <Button x:Name="BtnOpenProject" Content="Open Project Folder" Style="{DynamicResource PrimaryButtonStyle}" Margin="0,0,10,0"/>
                                    <Button x:Name="BtnOpenActivation" Content="Open AGENT-ACTIVATION.md" Style="{DynamicResource SecondaryButtonStyle}"/>
                                </StackPanel>
                            </StackPanel>
                        </Border>
                        <WrapPanel x:Name="WpCompletionStats" Orientation="Horizontal"/>
                    </StackPanel>

                    <!-- Expandable Technical Details / Diagnostic Output (TxtDetails preserved) -->
                    <Expander x:Name="ExpDetails" Header="Technical Details &amp; Diagnostic Output" Foreground="{DynamicResource TextSecondary}" Margin="0,12,0,0" IsExpanded="False">
                        <TextBox x:Name="TxtDetails" Height="180" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
                                 Style="{DynamicResource ModernTextBoxStyle}" VerticalContentAlignment="Top"
                                 FontFamily="{DynamicResource MonoFont}" FontSize="11.5" Padding="10" Margin="0,8,0,0"
                                 AutomationProperties.Name="Diagnostic Output"/>
                    </Expander>
                </StackPanel>
            </ScrollViewer>
        </Border>

        <!-- Footer Controls -->
        <Border Grid.Row="2" Grid.ColumnSpan="3" Margin="0,14,0,0">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" Orientation="Horizontal" HorizontalAlignment="Left">
                    <Button x:Name="BtnCancel" Content="Cancel" Style="{DynamicResource GhostButtonStyle}" Width="90" Margin="0,0,8,0"/>
                    <Button x:Name="BtnRetry" Content="Retry" Style="{DynamicResource DangerButtonStyle}" Width="90" Margin="0,0,8,0" Visibility="Collapsed"/>
                    <Button x:Name="BtnResume" Content="Resume Saved" Style="{DynamicResource SecondaryButtonStyle}" Width="120" Visibility="Collapsed"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Orientation="Horizontal" HorizontalAlignment="Right">
                    <Button x:Name="BtnBack" Content="&lt; Back" Style="{DynamicResource SecondaryButtonStyle}" Width="100" Margin="0,0,10,0" IsEnabled="False"/>
                    <Button x:Name="BtnNext" Content="Next &gt;" Style="{DynamicResource PrimaryButtonStyle}" Width="130"/>
                </StackPanel>
            </Grid>
        </Border>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

$controls = @{
    CmbMode                  = $window.FindName('CmbMode')
    BtnLaunchUninstall       = $window.FindName('BtnLaunchUninstall')
    BtnTheme                 = $window.FindName('BtnTheme')
    BtnHelp                  = $window.FindName('BtnHelp')
    LstSteps                 = $window.FindName('LstSteps')
    TxtSidebarEnvStatus      = $window.FindName('TxtSidebarEnvStatus')
    TxtSidebarTarget         = $window.FindName('TxtSidebarTarget')
    TxtSidebarEnvMeta1       = $window.FindName('TxtSidebarEnvMeta1')
    TxtSidebarEnvMeta2       = $window.FindName('TxtSidebarEnvMeta2')
    TxtStepTitle             = $window.FindName('TxtStepTitle')
    TxtStepDesc              = $window.FindName('TxtStepDesc')
    TxtStepCounter           = $window.FindName('TxtStepCounter')
    PnlContent               = $window.FindName('PnlContent')
    PnlStep0                 = $window.FindName('PnlStep0')
    PnlTarget                = $window.FindName('PnlTarget')
    TxtTargetPath            = $window.FindName('TxtTargetPath')
    BtnBrowse                = $window.FindName('BtnBrowse')
    ChkCreateDir             = $window.FindName('ChkCreateDir')
    TxtTargetValidationTitle = $window.FindName('TxtTargetValidationTitle')
    TxtTargetValidationDesc  = $window.FindName('TxtTargetValidationDesc')
    PnlStep2                 = $window.FindName('PnlStep2')
    WpEnvCards               = $window.FindName('WpEnvCards')
    PnlStep3                 = $window.FindName('PnlStep3')
    WpAnalysisCards          = $window.FindName('WpAnalysisCards')
    PnlChoice                = $window.FindName('PnlChoice')
    RadRecommended           = $window.FindName('RadRecommended')
    RadComplete              = $window.FindName('RadComplete')
    RadCustom                = $window.FindName('RadCustom')
    TxtCustomProfiles        = $window.FindName('TxtCustomProfiles')
    PnlStep5                 = $window.FindName('PnlStep5')
    TxtSkillSearch           = $window.FindName('TxtSkillSearch')
    CmbSkillFilter           = $window.FindName('CmbSkillFilter')
    TxtSkillsSummary         = $window.FindName('TxtSkillsSummary')
    SpSkillCards             = $window.FindName('SpSkillCards')
    PnlStep6                 = $window.FindName('PnlStep6')
    SpDependencyCards        = $window.FindName('SpDependencyCards')
    PnlCreds                 = $window.FindName('PnlCreds')
    ChkSkipCreds             = $window.FindName('ChkSkipCreds')
    TxtCredVar               = $window.FindName('TxtCredVar')
    PwdCredVal               = $window.FindName('PwdCredVal')
    TxtCredPlain             = $window.FindName('TxtCredPlain')
    BtnToggleSecret          = $window.FindName('BtnToggleSecret')
    ChkStoreVault            = $window.FindName('ChkStoreVault')
    ChkWriteEnv              = $window.FindName('ChkWriteEnv')
    PnlStep8                 = $window.FindName('PnlStep8')
    ChkSkipAllMcp            = $window.FindName('ChkSkipAllMcp')
    SpMcpCards               = $window.FindName('SpMcpCards')
    PnlStep9                 = $window.FindName('PnlStep9')
    ChkSkipAgents            = $window.FindName('ChkSkipAgents')
    WpAgentCards             = $window.FindName('WpAgentCards')
    PnlStep10                = $window.FindName('PnlStep10')
    WpReviewCards            = $window.FindName('WpReviewCards')
    PnlStep11                = $window.FindName('PnlStep11')
    TxtProgressPct           = $window.FindName('TxtProgressPct')
    TxtProgressStage         = $window.FindName('TxtProgressStage')
    PrgMain                  = $window.FindName('PrgMain')
    SpProgressTasks          = $window.FindName('SpProgressTasks')
    PnlStep12                = $window.FindName('PnlStep12')
    WpReadinessCards         = $window.FindName('WpReadinessCards')
    PnlStep13                = $window.FindName('PnlStep13')
    TxtCompletionSummary     = $window.FindName('TxtCompletionSummary')
    BtnOpenProject           = $window.FindName('BtnOpenProject')
    BtnOpenActivation        = $window.FindName('BtnOpenActivation')
    WpCompletionStats        = $window.FindName('WpCompletionStats')
    ExpDetails               = $window.FindName('ExpDetails')
    TxtDetails               = $window.FindName('TxtDetails')
    BtnBack                  = $window.FindName('BtnBack')
    BtnNext                  = $window.FindName('BtnNext')
    BtnCancel                = $window.FindName('BtnCancel')
    BtnRetry                 = $window.FindName('BtnRetry')
    BtnResume                = $window.FindName('BtnResume')
}

$state = New-KitGuiState -KitRoot $kitRoot -InitialTargetPath $InitialTargetPath
$state.Theme = $Theme
if ($Theme -ne 'Dark') {
    Set-KitGuiThemeResources -Window $window -Theme $Theme
    $controls.BtnTheme.Content = 'Dark Theme'
}
$stepTitles = Get-KitGuiStepTitles
$stepDescs = Get-KitGuiStepDescriptions
$stepHelps = Get-KitGuiStepHelpText

foreach ($st in $stepTitles) { $controls.LstSteps.Items.Add($st) | Out-Null }
$controls.LstSteps.SelectedIndex = 0
if (-not [string]::IsNullOrWhiteSpace($InitialTargetPath)) {
    $controls.TxtTargetPath.Text = $InitialTargetPath
    $controls.TxtSidebarTarget.Text = $InitialTargetPath
}

if ($ValidateXamlOnly) {
    $outCheck = [PSCustomObject]@{
        schema_version = '1.0'
        xaml_loaded    = ($null -ne $window)
        step_count     = $controls.LstSteps.Items.Count
        controls_bound = @($controls.Keys | Where-Object { $null -ne $controls[$_] }).Count
        total_controls = $controls.Count
        status         = 'PASS'
    }
    $window.Close()
    $outCheck | ConvertTo-Json -Depth 4
    exit 0
}

function Update-SidebarEnvironmentCard {
    param([string]$OverrideTargetPath = '')
    $tp = if (-not [string]::IsNullOrWhiteSpace($OverrideTargetPath)) { $OverrideTargetPath } else { $state.TargetPath }
    $summary = Get-KitGuiEnvironmentSummary -KitRoot $kitRoot -TargetPath $tp -EnvironmentReport $state.EnvironmentReport -ReadinessReport $state.ReadinessReport -McpIntegrations $state.McpIntegrations -SkipAllMcp $state.SkipAllMcp
    $controls.TxtSidebarEnvStatus.Text = $summary.OverallStatus
    $fgKey = switch ($summary.Tone) {
        'Success' { 'SuccessBrush' }
        'Warning' { 'WarningBrush' }
        'Error'   { 'ErrorBrush' }
        'Info'    { 'InfoBrush' }
        default   { 'TextMuted' }
    }
    $controls.TxtSidebarEnvStatus.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, $fgKey)
    $controls.TxtSidebarTarget.Text = "Project: $($summary.ProjectName)"
    $controls.TxtSidebarTarget.ToolTip = if ([string]::IsNullOrWhiteSpace($summary.TargetPath)) { 'No target selected' } else { $summary.TargetPath }
    $controls.TxtSidebarEnvMeta1.Text = "Version: $($summary.KitVersion) | $($summary.InstallStatus)"
    $controls.TxtSidebarEnvMeta2.Text = "Skills: $($summary.SkillCount) | Agents: $($summary.AgentCount) | MCP: $($summary.McpStatus)"
}

function Update-TargetStatusBanner {
    $tp = $controls.TxtTargetPath.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($tp)) {
        $controls.TxtTargetValidationTitle.Text = 'Waiting for directory path'
        $controls.TxtTargetValidationDesc.Text = 'Select an existing repository or specify a new folder path.'
        $controls.BtnResume.Visibility = 'Collapsed'
        Update-SidebarEnvironmentCard -OverrideTargetPath ''
        return
    }
    if (Test-KitUnsafePathInput -Path $tp) {
        $controls.TxtTargetValidationTitle.Text = 'Unsafe path rejected'
        $controls.TxtTargetValidationDesc.Text = 'Path traversal or unsafe characters are not permitted.'
        $controls.BtnResume.Visibility = 'Collapsed'
        return
    }
    if (Test-Path -LiteralPath $tp -PathType Container) {
        Update-SidebarEnvironmentCard -OverrideTargetPath $tp
        $hasResume = Test-Path -LiteralPath (Join-Path $tp '.engineering\.kit-gui-resume.json') -PathType Leaf
        $hasKit = Test-Path -LiteralPath (Join-Path $tp '.engineering\kit-installation.json') -PathType Leaf
        if ($hasResume) {
            $controls.TxtTargetValidationTitle.Text = 'Existing project + saved resume state detected'
            $controls.TxtTargetValidationDesc.Text = 'You can click "Resume Saved" in the footer or continue forward.'
            $controls.BtnResume.Visibility = 'Visible'
        } elseif ($hasKit) {
            $controls.TxtTargetValidationTitle.Text = 'Existing Antigravity Engineering Kit detected'
            $controls.TxtTargetValidationDesc.Text = 'Non-destructive upgrade/verification mode will preserve user-owned files.'
            $controls.BtnResume.Visibility = 'Collapsed'
        } else {
            $controls.TxtTargetValidationTitle.Text = 'Valid directory ready for analysis'
            $controls.TxtTargetValidationDesc.Text = "Target: $tp"
            $controls.BtnResume.Visibility = 'Collapsed'
        }
    } else {
        $controls.TxtTargetValidationTitle.Text = 'Directory does not exist yet'
        $controls.TxtTargetValidationDesc.Text = 'Check "Create directory automatically" to initialize a new folder.'
        $controls.BtnResume.Visibility = 'Collapsed'
    }
}

function Render-EnvironmentCards {
    $controls.WpEnvCards.Children.Clear()
    $rep = $state.EnvironmentReport
    if ($null -eq $rep) { return }
    Update-SidebarEnvironmentCard
    if ($null -ne $rep.tools) {
        foreach ($prop in $rep.tools.PSObject.Properties) {
            $name = $prop.Name
            $avail = [bool]$prop.Value.available
            $src = if ($avail) { [string]$prop.Value.source } else { 'Not found on PATH' }
            $badge = if ($avail) { 'Installed' } elseif ($name -in @('git', 'node', 'python')) { 'Missing' } else { 'Optional' }
            $tone = if ($avail) { 'Success' } elseif ($name -in @('git', 'node', 'python')) { 'Warning' } else { 'Neutral' }
            $card = New-KitGuiKeyValueCard -Title $name.ToUpperInvariant() -Subtitle $src -BadgeText $badge -BadgeTone $tone -Window $window
            $card.Width = 248
            $controls.WpEnvCards.Children.Add($card) | Out-Null
        }
    }
}

function Render-AnalysisCards {
    $controls.WpAnalysisCards.Children.Clear()
    $p = $state.ProjectProfile
    if ($null -eq $p) { return }
    $fws = @((Get-KitJsonProperty -Object $p -Name 'frameworks' -DefaultValue @()) | ForEach-Object { Get-KitJsonProperty -Object $_ -Name 'name' -DefaultValue '' } | Where-Object { $_ })
    $langs = @((Get-KitJsonProperty -Object $p -Name 'languages' -DefaultValue @()) | ForEach-Object { Get-KitJsonProperty -Object $_ -Name 'name' -DefaultValue '' } | Where-Object { $_ })
    $pms = @((Get-KitJsonProperty -Object $p -Name 'package_managers' -DefaultValue @()) | ForEach-Object { Get-KitJsonProperty -Object $_ -Name 'name' -DefaultValue '' } | Where-Object { $_ })
    $tests = @((Get-KitJsonProperty -Object $p -Name 'testing' -DefaultValue @()) | ForEach-Object { Get-KitJsonProperty -Object $_ -Name 'name' -DefaultValue '' } | Where-Object { $_ })
    $aiState = Get-KitJsonProperty -Object $p -Name 'antigravity_state' -DefaultValue $null
    $kitInstalled = if ($null -ne $aiState) { [bool](Get-KitJsonProperty -Object $aiState -Name 'kit_installed' -DefaultValue $false) } else { $false }
    $localSkCount = if ($null -ne $aiState) { @(Get-KitJsonProperty -Object $aiState -Name 'local_skills' -DefaultValue @()).Count } else { 0 }
    $stackStr = (@($fws) + @($langs) | Where-Object { $_ }) -join ', '
    $instRes = Get-KitInstructionResolution -KitRoot $kitRoot -TargetPath $state.TargetPath
    $instTone = switch ($instRes.status) {
        'VERIFIED'          { 'Success' }
        'INSTALLED'         { 'Info' }
        'PRESERVED'         { 'Info' }
        'USER_MODIFIED'     { 'Info' }
        'MERGE_RECOMMENDED' { 'Warning' }
        'CONFLICT'          { 'Warning' }
        'BLOCKED'           { 'Error' }
        default             { 'Warning' }
    }
    $pairs = @(
        @{ T = 'Detected Stack'; S = $stackStr; B = 'Analyzed'; Tone = 'Info' },
        @{ T = 'Package Managers & Testing'; S = ((@($pms) + @($tests) | Where-Object { $_ }) -join ', '); B = 'Detected'; Tone = 'Success' },
        @{ T = 'Scan Performance'; S = "Scanned $($p.scan_stats.files_scanned) files in $($p.scan_stats.duration_ms) ms"; B = 'Read-Only'; Tone = 'Info' },
        @{ T = 'Existing AI Infrastructure'; S = $(if ($kitInstalled) { "Kit installed ($localSkCount local skills)" } else { 'Fresh repository (no prior kit)' }); B = $(if ($kitInstalled) { 'Installed' } else { 'Fresh' }); Tone = $(if ($kitInstalled) { 'Success' } else { 'Neutral' }) },
        @{ T = 'Central Instruction (GEMINI.md)'; S = $instRes.recommendation; B = $instRes.status; Tone = $instTone }
    )
    foreach ($item in $pairs) {
        $sub = if ([string]::IsNullOrWhiteSpace($item.S)) { 'None detected' } else { $item.S }
        $card = New-KitGuiKeyValueCard -Title $item.T -Subtitle $sub -BadgeText $item.B -BadgeTone $item.Tone -Window $window
        $card.Width = 370
        $controls.WpAnalysisCards.Children.Add($card) | Out-Null
    }
}

function Render-SkillsList {
    $controls.SpSkillCards.Children.Clear()
    $res = $state.SkillResolution
    if ($null -eq $res) { return }
    $query = $controls.TxtSkillSearch.Text.Trim().ToLowerInvariant()
    $filterItem = $controls.CmbSkillFilter.SelectedItem
    $actionFilter = if ($null -ne $filterItem) { [string]$filterItem.Content } else { 'All Actions' }

    $all = @($res.selected_skills)
    $shown = 0
    foreach ($sk in $all) {
        $name = [string](Get-KitJsonProperty -Object $sk -Name 'name' -DefaultValue '')
        $act = [string](Get-KitJsonProperty -Object $sk -Name 'action' -DefaultValue 'INSTALL')
        $prof = [string](Get-KitJsonProperty -Object $sk -Name 'profile' -DefaultValue 'kit')
        $src = [string](Get-KitJsonProperty -Object $sk -Name 'source' -DefaultValue 'kit')
        if ($actionFilter -ne 'All Actions' -and $act -ne $actionFilter) { continue }
        if (-not [string]::IsNullOrWhiteSpace($query) -and ($name.ToLowerInvariant() -notlike "*$query*") -and ($prof.ToLowerInvariant() -notlike "*$query*")) { continue }
        $tone = switch ($act) {
            'GLOBAL_REUSED' { 'Info' }
            'BLOCKED'       { 'Warning' }
            default         { 'Success' }
        }
        $card = New-KitGuiKeyValueCard -Title $name -Subtitle "Profile: $prof | Source: $src" -BadgeText $act -BadgeTone $tone -Window $window
        $card.Margin = New-Object System.Windows.Thickness(0, 0, 0, 6)
        $controls.SpSkillCards.Children.Add($card) | Out-Null
        $shown++
        if ($shown -ge 80) { break }
    }
    $controls.TxtSkillsSummary.Text = "Showing $shown of $($all.Count) resolved skills (Total kit skills: $($res.total_kit_skills))"
}

function Render-DependencyCards {
    $controls.SpDependencyCards.Children.Clear()
    $rows = Get-KitGuiDependencyRows -KitRoot $kitRoot -SelectedProfiles $state.SelectedProfiles
    foreach ($r in $rows) {
        $depsText = if ($r.DependsOn.Count -gt 0) { "Depends on: $($r.DependsOn -join ', ')" } else { 'No dependencies (root)' }
        $tone = if ($r.Status -eq 'READY') { 'Success' } else { 'Error' }
        $card = New-KitGuiKeyValueCard -Title "$($r.Profile) ($($r.Role))" -Subtitle "$($r.Description)`n$depsText" -BadgeText $r.Status -BadgeTone $tone -Window $window
        $card.Margin = New-Object System.Windows.Thickness(0, 0, 0, 8)
        $controls.SpDependencyCards.Children.Add($card) | Out-Null
    }
}

function Render-McpCards {
    $controls.SpMcpCards.Children.Clear()
    $skipAll = [bool]$controls.ChkSkipAllMcp.IsChecked
    $state.SkipAllMcp = $skipAll
    $items = Get-KitGuiMcpIntegrations -KitRoot $kitRoot -TargetPath $state.TargetPath -EnvironmentReport $state.EnvironmentReport -McpSelections $state.McpSelections -SkipAllMcp $skipAll
    $state.McpIntegrations = $items
    foreach ($m in $items) {
        $tone = switch ($m.ConfigState) {
            'CONFIGURED'     { 'Success' }
            'CONNECTED'      { 'Success' }
            'VERIFIED'       { 'Success' }
            'SKIPPED'        { 'Neutral' }
            'NOT_CONFIGURED' { 'Warning' }
            'NEEDS_AUTH'     { 'Warning' }
            'ERROR'          { 'Error' }
            default          { 'Neutral' }
        }
        $card = New-KitGuiKeyValueCard -Title $m.Name -Subtitle "$($m.Description)`nAuth: $($m.AuthState) - $($m.Guidance)" -BadgeText $m.ConfigState -BadgeTone $tone -Window $window
        $card.Margin = New-Object System.Windows.Thickness(0, 0, 0, 8)
        $controls.SpMcpCards.Children.Add($card) | Out-Null
    }
}

function Render-AgentCards {
    $controls.WpAgentCards.Children.Clear()
    $skipAgents = [bool]$controls.ChkSkipAgents.IsChecked
    $state.SkipAgentActivation = $skipAgents
    $agents = Get-KitGuiDiscoveredAgents -KitRoot $kitRoot -TargetPath $state.TargetPath
    $state.DiscoveredAgents = $agents
    foreach ($a in $agents) {
        $badge = if ($skipAgents -and $a.Activation -ne 'ACTIVE_IN_RUNTIME') { 'SKIPPED' } else { [string]$a.Activation }
        $tone = switch ($badge) {
            'ACTIVE_IN_RUNTIME'      { 'Success' }
            'INSTALLED'              { 'Info' }
            'PENDING_INSTALL'        { 'Info' }
            'NATIVE_PLUGIN_DETECTED' { 'Warning' }
            'SKIPPED'                { 'Neutral' }
            default                  { 'Warning' }
        }
        $card = New-KitGuiKeyValueCard -Title $a.Name -Subtitle "$($a.Source) - $($a.Description) [Runtime: $($a.RuntimeStatus)]" -BadgeText $badge -BadgeTone $tone -Window $window
        $card.Width = 370
        $controls.WpAgentCards.Children.Add($card) | Out-Null
    }
}

function Render-ReviewCards {
    $controls.WpReviewCards.Children.Clear()
    $skillCnt = if ($null -ne $state.SkillResolution) { $state.SkillResolution.selected_skills.Count } else { 0 }
    $secVal = if ($controls.TxtCredPlain.Visibility -eq 'Visible') { $controls.TxtCredPlain.Text } else { $controls.PwdCredVal.Password }
    $skipCreds = [bool]$controls.ChkSkipCreds.IsChecked -or [string]::IsNullOrWhiteSpace($secVal)
    $state.SkipCredentials = $skipCreds
    $credSub = if ($skipCreds) { 'Skipped (zero API keys required for core kit)' } else { "$($controls.TxtCredVar.Text.Trim()) (masked in memory)" }
    $credBadge = if ($skipCreds) { 'SKIPPED' } else { 'CONFIGURED' }
    $mcpSub = if ($state.SkipAllMcp) { 'All optional MCPs skipped' } else { "$(@($state.McpIntegrations).Count) MCP entries discovered (optional)" }
    $agentSub = if ($state.SkipAgentActivation) { 'Skipped by user' } else { "$(@($state.DiscoveredAgents).Count) existing agents discovered & reused" }
    $instRev = Get-KitInstructionResolution -KitRoot $kitRoot -TargetPath $state.TargetPath
    $instRevBadge = if ($instRev.status -in @('PRESERVED', 'USER_MODIFIED', 'CONFLICT', 'MERGE_RECOMMENDED')) { 'PRESERVE_EXISTING' } else { 'INSTALL_GEMINI_MD' }
    $instRevTone = if ($instRev.status -eq 'CONFLICT') { 'Warning' } else { 'Info' }
    $cards = @(
        @{ T = 'Core: Target & Profiles'; S = "$($state.TargetPath)`n$($state.Mode) | $($state.InstallChoice) ($($state.SelectedProfiles -join ', '))"; B = "$skillCnt Skills"; Tone = 'Success' },
        @{ T = 'Central Instruction (GEMINI.md)'; S = $instRev.recommendation; B = $instRevBadge; Tone = $instRevTone },
        @{ T = 'Optional: Credentials'; S = $credSub; B = $credBadge; Tone = $(if ($skipCreds) { 'Neutral' } else { 'Info' }) },
        @{ T = 'Optional: MCP Integrations'; S = $mcpSub; B = $(if ($state.SkipAllMcp) { 'SKIPPED' } else { 'OPTIONAL' }); Tone = 'Neutral' },
        @{ T = 'Agent Availability'; S = $agentSub; B = $(if ($state.SkipAgentActivation) { 'SKIPPED' } else { 'REUSE_READY' }); Tone = $(if ($state.SkipAgentActivation) { 'Neutral' } else { 'Info' }) }
    )
    foreach ($c in $cards) {
        $card = New-KitGuiKeyValueCard -Title $c.T -Subtitle $c.S -BadgeText $c.B -BadgeTone $c.Tone -Window $window
        $card.Width = 370
        $controls.WpReviewCards.Children.Add($card) | Out-Null
    }
}

function Render-ProgressTasks {
    param($Tasks)
    $controls.SpProgressTasks.Children.Clear()
    foreach ($t in $Tasks) {
        $tone = switch ($t.Status) {
            'Completed' { 'Success' }
            'Running'   { 'Info' }
            'Failed'    { 'Error' }
            default     { 'Neutral' }
        }
        $card = New-KitGuiKeyValueCard -Title $t.Label -Subtitle $t.Detail -BadgeText $t.Status -BadgeTone $tone -Window $window
        $card.Margin = New-Object System.Windows.Thickness(0, 0, 0, 6)
        $controls.SpProgressTasks.Children.Add($card) | Out-Null
    }
}

function Render-ReadinessAndCompletion {
    $controls.WpReadinessCards.Children.Clear()
    $controls.WpCompletionStats.Children.Clear()
    $r = $state.ReadinessReport
    if ($null -eq $r) {
        Update-SidebarEnvironmentCard
        return
    }
    $stageVms = Get-KitGuiReadinessStageViewModels -ReadinessReport $r -McpIntegrations $state.McpIntegrations -OptionalCredentialStatus $state.OptionalCredentialStatus -SkipAllMcp $state.SkipAllMcp -SkipAgentActivation $state.SkipAgentActivation
    foreach ($st in $stageVms) {
        $card = New-KitGuiKeyValueCard -Title $st.Stage -Subtitle $st.Subtitle -BadgeText $st.DisplayLabel -BadgeTone $st.Tone -Window $window
        $card.Width = 370
        $controls.WpReadinessCards.Children.Add($card) | Out-Null
    }
    if ($state.StepIndex -eq 12) {
        $controls.TxtDetails.Text = Format-KitGuiReadinessDiagnostics -StageViewModels $stageVms -ReadinessReport $r -McpIntegrations $state.McpIntegrations
    }
    Update-SidebarEnvironmentCard

    $isRuntimeVerified = ([string]$r.runtime_status -eq 'RUNTIME_VERIFIED')
    $runtimeBadge = if ($isRuntimeVerified) { 'RUNTIME VERIFIED' } else { 'RUNTIME TEST PENDING' }
    $runtimeTone = if ($isRuntimeVerified) { 'Success' } else { 'Info' }
    $runtimeSub = if ($isRuntimeVerified) { 'Live skills & agents verified in Antigravity Desktop' } else { 'Next: verify live skills & agents inside Antigravity Desktop' }

    $stats = @(
        @{ T = 'Local Skills Installed'; S = "$($r.local_skills_count) skills in .agents/skills/"; B = $(if ($r.local_skills_count -gt 0) { 'INSTALLED' } else { 'NONE' }); Tone = $(if ($r.local_skills_count -gt 0) { 'Success' } else { 'Neutral' }) },
        @{ T = 'Project Rules'; S = "$($r.rules_count) governance rules active"; B = $(if ($r.rules_count -gt 0) { 'ACTIVE' } else { 'MISSING' }); Tone = $(if ($r.rules_count -gt 0) { 'Success' } else { 'Warning' }) },
        @{ T = 'Security Issues'; S = "$(@($r.security_issues).Count) issues detected"; B = $(if (@($r.security_issues).Count -eq 0) { 'CLEAN' } else { 'ALERT' }); Tone = $(if (@($r.security_issues).Count -eq 0) { 'Success' } else { 'Error' }) },
        @{ T = 'Runtime Status'; S = $runtimeSub; B = $runtimeBadge; Tone = $runtimeTone }
    )
    foreach ($s in $stats) {
        $card = New-KitGuiKeyValueCard -Title $s.T -Subtitle $s.S -BadgeText $s.B -BadgeTone $s.Tone -Window $window
        $card.Width = 370
        $controls.WpCompletionStats.Children.Add($card) | Out-Null
    }
}

function Update-GuiStepView {
    $idx = $state.StepIndex
    $controls.LstSteps.SelectedIndex = $idx
    if ($null -ne $controls.LstSteps.SelectedItem) {
        $controls.LstSteps.ScrollIntoView($controls.LstSteps.SelectedItem)
    }
    $controls.TxtStepTitle.Text = $stepTitles[$idx]
    $controls.TxtStepDesc.Text = $stepDescs[$idx]
    $controls.TxtStepCounter.Text = "Step $($idx + 1) of 14"

    $controls.BtnBack.IsEnabled = ($idx -gt 0 -and -not $state.IsInstalling -and $idx -ne 11)
    $controls.BtnNext.IsEnabled = (-not $state.IsInstalling)
    $controls.BtnNext.Content = if ($idx -eq 10) { 'Install Now' } elseif ($idx -eq 13) { 'Finish' } else { 'Next >' }

    $panels = @(
        $controls.PnlStep0, $controls.PnlTarget, $controls.PnlStep2, $controls.PnlStep3,
        $controls.PnlChoice, $controls.PnlStep5, $controls.PnlStep6, $controls.PnlCreds,
        $controls.PnlStep8, $controls.PnlStep9, $controls.PnlStep10, $controls.PnlStep11,
        $controls.PnlStep12, $controls.PnlStep13
    )
    for ($i = 0; $i -lt $panels.Count; $i++) {
        $panels[$i].Visibility = if ($i -eq $idx) { 'Visible' } else { 'Collapsed' }
    }
    $controls.PrgMain.Visibility = if ($idx -eq 11) { 'Visible' } else { 'Collapsed' }

    # Populate view-specific cards on entry
    if ($idx -eq 1) { Update-TargetStatusBanner }
    elseif ($idx -eq 2) { Render-EnvironmentCards }
    elseif ($idx -eq 3) { Render-AnalysisCards }
    elseif ($idx -eq 5) { Render-SkillsList }
    elseif ($idx -eq 6) { Render-DependencyCards }
    elseif ($idx -eq 8) { Render-McpCards }
    elseif ($idx -eq 9) { Render-AgentCards }
    elseif ($idx -eq 10) { Render-ReviewCards }
    elseif ($idx -in @(12, 13)) { Render-ReadinessAndCompletion }

    if ([System.Windows.SystemParameters]::ClientAreaAnimation) {
        $anim = New-Object System.Windows.Media.Animation.DoubleAnimation(0.82, 1.0, (New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(140))))
        $controls.PnlContent.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $anim)
    }
}

$script:activeJob = $null
$script:pollTimer = New-Object System.Windows.Threading.DispatcherTimer
$script:pollTimer.Interval = [TimeSpan]::FromMilliseconds(150)
$script:pollTimer.Add_Tick({
    if ($null -eq $script:activeJob) { $script:pollTimer.Stop(); return }
    $sync = $script:activeJob.Sync
    $controls.PrgMain.Value = [double]$sync.Percent
    $controls.TxtProgressPct.Text = "$($sync.Percent)%"
    $controls.TxtProgressStage.Text = [string]$sync.CurrentStage
    Render-ProgressTasks -Tasks $sync.Tasks
    $controls.TxtDetails.Text = ($sync.Logs -join "`n")

    if ($sync.Completed -or $sync.Failed) {
        $script:pollTimer.Stop()
        $state.IsInstalling = $false
        $script:activeJob.PowerShell.EndInvoke($script:activeJob.Handle) | Out-Null
        $script:activeJob.PowerShell.Dispose()
        $script:activeJob.Runspace.Close()
        $script:activeJob.Runspace.Dispose()
        $script:activeJob = $null
        $controls.PwdCredVal.Clear()
        $controls.TxtCredPlain.Text = ''

        if ($sync.Completed) {
            $state.OptionalCredentialStatus = [string]$sync.CredentialStatus
            if (-not [string]::IsNullOrWhiteSpace($sync.ReadinessJson)) {
                $state.ReadinessReport = $sync.ReadinessJson | ConvertFrom-Json
            }
            $state.LastCompletedStage = 12
            Save-KitGuiResumeState -State $state
            $state.StepIndex = 12
            Update-GuiStepView
        } else {
            $controls.BtnRetry.Visibility = 'Visible'
            $controls.BtnBack.IsEnabled = $true
            $controls.BtnNext.IsEnabled = $false
        }
    }
})

$controls.BtnLaunchUninstall.Add_Click({
    $unGui = Join-Path $kitRoot 'scripts\Start-KitUninstallerGui.ps1'
    if (Test-Path -LiteralPath $unGui -PathType Leaf) {
        $tpArg = $controls.TxtTargetPath.Text.Trim()
        $argList = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$unGui`"", '-Theme', $state.Theme)
        if (-not [string]::IsNullOrWhiteSpace($tpArg)) { $argList += @('-InitialTargetPath', "`"$tpArg`"") }
        Start-Process powershell.exe -ArgumentList $argList
        $window.Close()
    }
})

$controls.BtnTheme.Add_Click({
    $state.Theme = if ($state.Theme -eq 'Dark') { 'Light' } else { 'Dark' }
    Set-KitGuiThemeResources -Window $window -Theme $state.Theme
    $controls.BtnTheme.Content = if ($state.Theme -eq 'Dark') { 'Light Theme' } else { 'Dark Theme' }
})

$controls.BtnHelp.Add_Click({
    $helpMsg = $stepHelps[$state.StepIndex]
    [System.Windows.MessageBox]::Show($helpMsg, "Help - $($stepTitles[$state.StepIndex])", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Information) | Out-Null
})

$controls.BtnToggleSecret.Add_Click({
    if ($controls.TxtCredPlain.Visibility -eq 'Collapsed') {
        $controls.TxtCredPlain.Text = $controls.PwdCredVal.Password
        $controls.PwdCredVal.Visibility = 'Collapsed'
        $controls.TxtCredPlain.Visibility = 'Visible'
        $controls.BtnToggleSecret.Content = 'Hide'
    } else {
        $controls.PwdCredVal.Password = $controls.TxtCredPlain.Text
        $controls.TxtCredPlain.Visibility = 'Collapsed'
        $controls.PwdCredVal.Visibility = 'Visible'
        $controls.BtnToggleSecret.Content = 'Show'
    }
})

$controls.ChkSkipAllMcp.Add_Click({ if ($state.StepIndex -eq 8) { Render-McpCards } })
$controls.ChkSkipAgents.Add_Click({ if ($state.StepIndex -eq 9) { Render-AgentCards } })
$controls.PwdCredVal.Add_PasswordChanged({
    if (-not [string]::IsNullOrWhiteSpace($controls.PwdCredVal.Password)) {
        $controls.ChkSkipCreds.IsChecked = $false
        $state.SkipCredentials = $false
    }
})
$controls.TxtCredPlain.Add_TextChanged({
    if ($controls.TxtCredPlain.Visibility -eq 'Visible' -and -not [string]::IsNullOrWhiteSpace($controls.TxtCredPlain.Text)) {
        $controls.ChkSkipCreds.IsChecked = $false
        $state.SkipCredentials = $false
    }
})
$controls.ChkSkipCreds.Add_Checked({
    $state.SkipCredentials = $true
    $state.OptionalCredentialStatus = 'SKIPPED'
})
$controls.ChkSkipCreds.Add_Unchecked({
    $state.SkipCredentials = $false
})

$controls.TxtTargetPath.Add_TextChanged({ Update-TargetStatusBanner })
$controls.TxtSkillSearch.Add_TextChanged({ if ($state.StepIndex -eq 5) { Render-SkillsList } })
$controls.CmbSkillFilter.Add_SelectionChanged({ if ($state.StepIndex -eq 5) { Render-SkillsList } })

$controls.BtnBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $controls.TxtTargetPath.Text = $dlg.SelectedPath
    }
})

$controls.BtnOpenProject.Add_Click({
    if (-not [string]::IsNullOrWhiteSpace($state.TargetPath) -and (Test-Path -LiteralPath $state.TargetPath)) {
        Start-Process explorer.exe -ArgumentList $state.TargetPath
    }
})

$controls.BtnOpenActivation.Add_Click({
    $actPath = Join-Path $state.TargetPath '.agents\AGENT-ACTIVATION.md'
    if (Test-Path -LiteralPath $actPath -PathType Leaf) {
        Start-Process notepad.exe -ArgumentList $actPath
    }
})

$controls.RadCustom.Add_Checked({ $controls.TxtCustomProfiles.Visibility = 'Visible' })
$controls.RadRecommended.Add_Checked({ $controls.TxtCustomProfiles.Visibility = 'Collapsed' })
$controls.RadComplete.Add_Checked({ $controls.TxtCustomProfiles.Visibility = 'Collapsed' })

$controls.CmbMode.Add_SelectionChanged({
    $sel = $controls.CmbMode.SelectedItem
    if ($null -ne $sel) { $state.Mode = [string]$sel.Content }
})

$controls.BtnResume.Add_Click({
    $tp = $controls.TxtTargetPath.Text.Trim()
    if (Import-KitGuiResumeState -State $state -TargetPath $tp) {
        $state.TargetPath = Get-KitCanonicalPath -Path $tp
        $controls.TxtDetails.Text = "Resumed saved state for $($state.TargetPath) (Mode: $($state.Mode), Choice: $($state.InstallChoice))."
        $state.StepIndex = 2
        Update-GuiStepView
    }
})

$controls.BtnCancel.Add_Click({
    $state.Cancelled = $true
    if ($null -ne $script:activeJob) {
        $script:activeJob.Sync.CancelRequested = $true
    }
    $window.Close()
})

$controls.BtnBack.Add_Click({
    if ($state.StepIndex -gt 0 -and -not $state.IsInstalling) {
        $controls.BtnRetry.Visibility = 'Collapsed'
        $state.StepIndex--
        Update-GuiStepView
    }
})

$controls.BtnRetry.Add_Click({
    $controls.BtnRetry.Visibility = 'Collapsed'
    $state.StepIndex = 10
    Update-GuiStepView
})

$controls.BtnNext.Add_Click({
    try {
        $idx = $state.StepIndex
        if ($idx -eq 1) {
            $tp = $controls.TxtTargetPath.Text.Trim()
            if (Test-KitUnsafePathInput -Path $tp) { throw "Unsafe path rejected: '$tp'" }
            if (-not (Test-Path -LiteralPath $tp -PathType Container)) {
                if ($controls.ChkCreateDir.IsChecked) {
                    [System.IO.Directory]::CreateDirectory($tp) | Out-Null
                } else {
                    throw "Directory does not exist: '$tp'"
                }
            }
            $state.TargetPath = Get-KitCanonicalPath -Path $tp
            $controls.TxtSidebarTarget.Text = $state.TargetPath
            $controls.TxtDetails.Text = "Selected target: $($state.TargetPath)"
            $envOut = (& (Join-Path $kitRoot 'scripts\setup\Show-KitSetup.ps1') -TargetPath $state.TargetPath -Json) -join "`n"
            $state.EnvironmentReport = $envOut | ConvertFrom-Json
            $controls.TxtDetails.Text = $envOut
        } elseif ($idx -eq 2) {
            $profOut = (& (Join-Path $kitRoot 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $state.TargetPath -Json) -join "`n"
            $state.ProjectProfile = $profOut | ConvertFrom-Json
            $controls.TxtDetails.Text = $profOut
        } elseif ($idx -eq 4) {
            $state.InstallChoice = if ($controls.RadComplete.IsChecked) { 'Complete' } elseif ($controls.RadCustom.IsChecked) { 'Custom' } else { 'Recommended' }
            $customP = @($controls.TxtCustomProfiles.Text -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
            $resOut = (& (Join-Path $kitRoot 'scripts\activation\Resolve-KitSkillReuse.ps1') -TargetPath $state.TargetPath -Mode $state.InstallChoice -Profiles $customP -Json) -join "`n"
            $state.SkillResolution = $resOut | ConvertFrom-Json
            $state.SelectedProfiles = @($state.SkillResolution.selected_profiles)
            $controls.TxtDetails.Text = "Choice: $($state.InstallChoice) | Profiles: $($state.SelectedProfiles -join ', ') | Skills resolved: $($state.SkillResolution.selected_skills.Count)/$($state.SkillResolution.total_kit_skills)"
        } elseif ($idx -eq 10) {
            $state.StepIndex = 11
            $state.IsInstalling = $true
            Update-GuiStepView
            $secVal = if ($controls.TxtCredPlain.Visibility -eq 'Visible') { $controls.TxtCredPlain.Text } else { $controls.PwdCredVal.Password }
            $skipCreds = [bool]$controls.ChkSkipCreds.IsChecked -or [string]::IsNullOrWhiteSpace($secVal)
            $state.SkipCredentials = $skipCreds
            $state.SkipAgentActivation = [bool]$controls.ChkSkipAgents.IsChecked
            $script:activeJob = Start-KitGuiAsyncInstall -State $state -CredVar $controls.TxtCredVar.Text -CredVal $secVal -StoreVault ([bool]$controls.ChkStoreVault.IsChecked) -WriteEnv ([bool]$controls.ChkWriteEnv.IsChecked) -SkipCredentials $skipCreds -SkipAgentActivation $state.SkipAgentActivation
            $script:pollTimer.Start()
            return
        } elseif ($idx -eq 13) {
            $window.Close()
            return
        }

        if ($state.StepIndex -lt 13) {
            $state.StepIndex++
            Update-GuiStepView
        }
    } catch {
        $controls.BtnRetry.Visibility = 'Visible'
        $controls.ExpDetails.IsExpanded = $true
        $controls.TxtDetails.Text = "ERROR: $($_.Exception.Message)"
    }
})

# Automated Screenshot Capture Mode (for visual QA of all 14 rendered WPF screens)
if (-not [string]::IsNullOrWhiteSpace($CaptureScreenshotsDir)) {
    [System.IO.Directory]::CreateDirectory($CaptureScreenshotsDir) | Out-Null
    $sampleTarget = if (-not [string]::IsNullOrWhiteSpace($InitialTargetPath) -and (Test-Path -LiteralPath $InitialTargetPath)) { $InitialTargetPath } else { $kitRoot }
    $state.TargetPath = $sampleTarget
    $controls.TxtTargetPath.Text = $sampleTarget
    $controls.TxtSidebarTarget.Text = $sampleTarget
    $state.EnvironmentReport = ((& (Join-Path $kitRoot 'scripts\setup\Show-KitSetup.ps1') -TargetPath $sampleTarget -Json) -join "`n") | ConvertFrom-Json
    $state.ProjectProfile = ((& (Join-Path $kitRoot 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $sampleTarget -Json) -join "`n") | ConvertFrom-Json
    $state.SkillResolution = ((& (Join-Path $kitRoot 'scripts\activation\Resolve-KitSkillReuse.ps1') -TargetPath $sampleTarget -Mode 'Recommended' -Json) -join "`n") | ConvertFrom-Json
    $state.SelectedProfiles = @($state.SkillResolution.selected_profiles)
    $state.McpIntegrations = @(Get-KitGuiMcpIntegrations -KitRoot $kitRoot -TargetPath $sampleTarget -EnvironmentReport $state.EnvironmentReport)
    if ((Test-Path -LiteralPath (Join-Path $sampleTarget '.agents\AGENT-ACTIVATION.md')) -or (Test-Path -LiteralPath (Join-Path $sampleTarget '.engineering\kit-installation.json'))) {
        $rdArgs = @{ TargetPath = $sampleTarget; Json = $true }
        if ($CaptureRuntimeVerified) {
            $rdArgs['RuntimeVerified'] = $true
            $rdArgs['VerifiedMcpTools'] = @('context7', 'exa')
        }
        $state.ReadinessReport = ((& (Join-Path $kitRoot 'scripts\activation\Test-KitAiReadiness.ps1') @rdArgs) -join "`n") | ConvertFrom-Json
    }
    Update-SidebarEnvironmentCard

    $window.ShowActivated = $false
    $window.WindowState = 'Normal'
    $window.Left = -2000
    $window.Top = -2000
    $window.Show()

    for ($i = 0; $i -lt 14; $i++) {
        $state.StepIndex = $i
        Update-GuiStepView
        if ($i -eq 11) {
            $controls.PrgMain.Value = 65
            $controls.TxtProgressPct.Text = '65%'
            $controls.TxtProgressStage.Text = 'Activating multi-agent routing...'
            Render-ProgressTasks -Tasks @(
                @{ Label = 'Install Kit Files & Profiles'; Status = 'Completed'; Detail = 'Files installed cleanly' },
                @{ Label = 'Activate Multi-Agent Routing'; Status = 'Running'; Detail = 'Writing .agents/AGENT-ACTIVATION.md...' },
                @{ Label = 'Configure Protected Credentials'; Status = 'Pending'; Detail = 'Waiting...' },
                @{ Label = 'Verify Installation & AI Readiness'; Status = 'Pending'; Detail = 'Waiting...' }
            )
        }
        $window.UpdateLayout()
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Render)
        $w = [int]$window.ActualWidth
        $h = [int]$window.ActualHeight
        if ($w -le 0) { $w = 1140 }
        if ($h -le 0) { $h = 760 }
        $rtb = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($w, $h, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
        $rtb.Render($window)
        $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
        $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($rtb))
        $fileName = ('step-{0:D2}.png' -f ($i + 1))
        $outPng = Join-Path $CaptureScreenshotsDir $fileName
        $fs = [System.IO.File]::OpenWrite($outPng)
        try { $enc.Save($fs) } finally { $fs.Dispose() }
    }
    $window.Close()
    Write-Output "Captured 14 WPF screenshots to $CaptureScreenshotsDir"
    exit 0
}

Update-GuiStepView
$null = $window.ShowDialog()
exit 0
