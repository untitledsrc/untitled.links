$env:self = $PSCommandPath
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$log = Join-Path $env:TEMP 'apps-install.log'
Set-Content -Path $log -Value ('untitled.links  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

$officeProduct = 'O365HomePremRetail'
$office = @('Word', 'Excel', 'PowerPoint', 'Access')

$groups = @(
    @{ Title = 'Базовое ПО'; Items = @(
        'app|Valve.Steam|Steam'
        'app|Discord.Discord|Discord|https://discord.com/download'
        'app|Telegram.TelegramDesktop|Telegram'
        'app|9NCBCSZSJRSB|Spotify'
        'app|OBSProject.OBSStudio|OBS Studio'
        'app|RARLab.WinRAR|WinRAR'
        'app|7zip.7zip|7-Zip'
        'app|AmneziaVPN.AmneziaVPN|Amnezia VPN'
        'app|Happ.Happ|Happ'
        'page|Zapret|https://github.com/Flowseal/zapret-discord-youtube/releases'
        'page|NVIDIA App|https://www.nvidia.com/en-eu/software/nvidia-app/'
        'page|AMD Software|https://www.amd.com/en/products/software/adrenalin.html'
        'page|Intel Graphics|https://www.intel.com/content/www/us/en/download/785597/intel-arc-iris-xe-graphics-windows.html'
    ) }
    @{ Title = 'Office'; Type = 'office' }
    @{ Title = 'ИИ'; Items = @(
        'app|Anthropic.Claude|Claude|https://claude.ai/download'
        'app|9NT1R1C2HH7J|ChatGPT|https://openai.com/chatgpt/download/'
        'app|Anysphere.Cursor|Cursor|https://cursor.com/download'
        'app|Ollama.Ollama|Ollama|https://ollama.com/download'
        'app|ElementLabs.LMStudio|LM Studio|https://lmstudio.ai/download'
    ) }
    @{ Title = 'Диагностика'; Items = @(
        'app|REALiX.HWiNFO|HWiNFO'
        'app|MSI.Kombustor.4|MSI Kombustor'
        'app|FinalWire.AIDA64.Extreme|AIDA64'
        'app|JanosMathe.HardDiskSentinel.Standard|Hard Disk Sentinel|https://www.hdsentinel.com/download.php'
        'app|CrystalDewWorld.CrystalDiskInfo|CrystalDiskInfo'
        'page|MSI Afterburner|https://www.msi.com/Landing/afterburner/graphics-cards'
    ) }
    @{ Title = 'ПО для кода'; Items = @(
        'page|VS Code|https://code.visualstudio.com/'
        'page|Python|https://www.python.org/downloads/'
        'page|PyCharm|https://www.jetbrains.com/pycharm/download/'
        'page|Android Studio|https://developer.android.com/studio'
        'page|Git|https://git-scm.com/install/windows'
        'app|GitHub.GitHubDesktop|GitHub Desktop|https://desktop.github.com/download/'
        'page|Node.js|https://nodejs.org/en/download'
    ) }
)

$odtId = 'Microsoft.OfficeDeploymentTool'

$model = @()
foreach ($g in $groups) {
    $its = @()
    if ($g.Type -eq 'office') {
        foreach ($o in $office) {
            $its += [pscustomobject]@{ Kind = 'office'; Name = [string]$o; Id = ''; Url = ''; On = $false; Row = 0; Col = 0 }
        }
    } else {
        foreach ($entry in $g.Items) {
            $p = $entry -split '\|', 4
            if ($p[0] -eq 'page') {
                $its += [pscustomobject]@{ Kind = 'page'; Name = $p[1]; Id = ''; Url = $p[2]; On = $false; Row = 0; Col = 0 }
            } else {
                $nm = $p[1]
                if ($p.Count -gt 2 -and $p[2]) { $nm = $p[2] }
                $u = ''
                if ($p.Count -gt 3) { $u = $p[3] }
                $its += [pscustomobject]@{ Kind = 'app'; Name = $nm; Id = $p[1]; Url = $u; On = $false; Row = 0; Col = 0 }
            }
        }
    }
    if ($its.Count -eq 0) { continue }
    $hint = $g.Hint
    $model += [pscustomobject]@{ Title = $g.Title; Hint = $hint; Type = $g.Type; Items = $its }
}

try {
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$light = $false
try { $light = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction Stop).AppsUseLightTheme -eq 1 } catch { }
if ($light) {
    $pal = @{
        bg = '#BEB2A0'; text = '#1E1E1E'; dim = '#3E3C38'; faint = '#7E766B'
        card = '#BAAE9E'; cardHover = '#B7AC9C'; cardOn = '#B0A593'
        line = '#33808080'; lineHover = '#80808080'; pill = '#591E1E1E'; hover = '#0F1E1E1E'; dot = '#29000000'; shade = '#E6BEB2A0'
        ok = '#14532D'; info = '#3730A3'; warn = '#713F12'; err = '#991B1B'
    }
} else {
    $pal = @{
        bg = '#09090B'; text = '#F0F0F0'; dim = '#A6A6A8'; faint = '#656566'
        card = '#111113'; cardHover = '#171719'; cardOn = '#1D1D20'
        line = '#1A808080'; lineHover = '#59808080'; pill = '#80FFFFFF'; hover = '#1AFFFFFF'; dot = '#33FFFFFF'; shade = '#E609090B'
        ok = '#4ADE80'; info = '#A5B4FC'; warn = '#E5C07B'; err = '#F87171'
    }
}

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;

public static class Dwm {
    [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hwnd, int cmd);
}

public static class Art {
    const string Ramp = " .:i1tfLCO08%&@";
    const string Pool = "abcdefghijklmnopqrstuvwxyz0123456789#@%&";

    static double Hash(int a, int b, int c) {
        unchecked {
            int h = a * 374761393 + b * 668265263 + c * 2147483647;
            h = (h ^ (int)((uint)h >> 13)) * 1274126177;
            return (uint)(h ^ (int)((uint)h >> 16)) / 4294967295.0;
        }
    }

    static double Clamp(double v) { return v < 0 ? 0 : v > 1 ? 1 : v; }

    public static double[] Sample(byte[] px, int w, int h, int cols, int rows) {
        double[] outv = new double[cols * rows];
        double[] ox = { 0.5, 0.25, 0.75, 0.25, 0.75 };
        double[] oy = { 0.5, 0.25, 0.25, 0.75, 0.75 };
        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                double sum = 0;
                for (int k = 0; k < 5; k++) {
                    int x = Math.Min(w - 1, (int)((c + ox[k]) * w / cols));
                    int y = Math.Min(h - 1, (int)((r + oy[k]) * h / rows));
                    sum += px[(y * w + x) * 4 + 3];
                }
                outv[r * cols + c] = sum / (5 * 255);
            }
        }
        return outv;
    }

    public static string Logo(double[] v, int cols, int rows, double t) {
        StringBuilder sb = new StringBuilder((cols + 1) * rows);
        int step = (int)(t * 9);
        for (int r = 0; r < rows; r++) {
            if (r > 0) sb.Append('\n');
            for (int c = 0; c < cols; c++) {
                double a = v[r * cols + c];
                double land = 0.4 + Hash(c, r, 31) * 1.1;
                char ch = ' ';
                if (a >= 0.06) {
                    if (t >= land) {
                        a *= 0.62 + 0.38 * (0.5 + 0.5 * Math.Sin(c * 0.33 + r * 0.55 + t * 0.9));
                        ch = Ramp[Math.Min(Ramp.Length - 1, (int)(a * Ramp.Length))];
                    } else if (t >= land - 0.4) {
                        ch = Pool[(int)(Hash(c, r, step + 40) * (Pool.Length - 1))];
                    }
                }
                sb.Append(ch == ' ' ? '\u00A0' : ch);
            }
        }
        return sb.ToString();
    }

    static int Bayer(int x, int y) {
        int v = 0;
        for (int bit = 0; bit < 3; bit++) {
            int xb = (x >> bit) & 1, yb = (y >> bit) & 1;
            v = v * 4 + (yb == 0 ? xb * 2 : 3 - xb * 2);
        }
        return v;
    }

    public static int[] Dither(int w, int h, double t, int color) {
        int[] px = new int[w * h];
        for (int y = 0; y < h; y++) {
            double ky = (y - h / 2.0) / (h / 2.0);
            double wy = Math.Sin(y * 0.06 - t * 0.2);
            for (int x = 0; x < w; x++) {
                double kx = (x - w / 2.0) / (w / 2.0);
                double e = Clamp(kx * kx + ky * ky + 0.05 * Math.Sin(x * 0.08 + t * 0.3) * wy - 0.9);
                double f = e * e * (3 - 2 * e);
                if (f * 0.55 > (Bayer(x & 7, y & 7) + 0.5) / 64) px[y * w + x] = color;
            }
        }
        return px;
    }
}
'@

$markup = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="untitled.links · установка программ" Width="1200" Height="820" MinWidth="640" MinHeight="480"
        WindowStartupLocation="CenterScreen" Background="@bg@" Foreground="@text@" FontFamily="JetBrains Mono, Cascadia Code, Cascadia Mono, Consolas" FontSize="14">
  <Window.Resources>
    <Geometry x:Key="PixelDisc">M8,0 V1 H10 V2 H11 V4 H12 V8 H11 V10 H10 V11 H8 V12 H4 V11 H2 V10 H1 V8 H0 V4 H1 V2 H2 V1 H4 V0 Z</Geometry>
    <Geometry x:Key="PixelTick">F1 M3,5 H4 V6 H5 V7 H6 V6 H7 V5 H8 V4 H9 V6 H8 V7 H7 V8 H6 V9 H5 V8 H4 V7 H3 Z</Geometry>
    <DrawingBrush x:Key="Dots" TileMode="Tile" Viewport="0,0,4,4" ViewportUnits="Absolute" Viewbox="0,0,4,4" ViewboxUnits="Absolute">
      <DrawingBrush.Drawing>
        <GeometryDrawing Brush="@dot@"><GeometryDrawing.Geometry><EllipseGeometry Center="1,1" RadiusX="0.9" RadiusY="0.9"/></GeometryDrawing.Geometry></GeometryDrawing>
      </DrawingBrush.Drawing>
    </DrawingBrush>
    <DrawingBrush x:Key="Blocks" TileMode="Tile" Viewport="0,0,8,8" ViewportUnits="Absolute" Viewbox="0,0,8,8" ViewboxUnits="Absolute">
      <DrawingBrush.Drawing>
        <GeometryDrawing Brush="@text@"><GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,4,8"/></GeometryDrawing.Geometry></GeometryDrawing>
      </DrawingBrush.Drawing>
    </DrawingBrush>
    <DrawingBrush x:Key="Rungs" TileMode="Tile" Viewport="0,0,6,6" ViewportUnits="Absolute" Viewbox="0,0,6,6" ViewboxUnits="Absolute">
      <DrawingBrush.Drawing>
        <GeometryDrawing Brush="@text@"><GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,6,4"/></GeometryDrawing.Geometry></GeometryDrawing>
      </DrawingBrush.Drawing>
    </DrawingBrush>

    <Style x:Key="KeyFocus">
      <Setter Property="Control.Template">
        <Setter.Value>
          <ControlTemplate><Rectangle Stroke="@text@" StrokeThickness="1" StrokeDashArray="4 3" RadiusX="11" RadiusY="11" Margin="-4"/></ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="CheckBox">
      <Setter Property="Foreground" Value="@text@"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KeyFocus}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Grid Width="24" Height="24" VerticalAlignment="Center">
                <Path x:Name="ring" Data="{StaticResource PixelDisc}" Stretch="Fill" Fill="@text@" Opacity="0.45"/>
                <Path x:Name="hole" Data="{StaticResource PixelDisc}" Stretch="Fill" Fill="@bg@" Margin="2"/>
                <Path x:Name="tick" Data="{StaticResource PixelTick}" Stretch="Fill" Fill="@bg@" Width="12" Height="10" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
              </Grid>
              <ContentPresenter Margin="12,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="ring" Property="Opacity" Value="1"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="ring" Property="Opacity" Value="1"/>
                <Setter TargetName="hole" Property="Visibility" Value="Collapsed"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.6"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="IconTile" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KeyFocus}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Width="60" Height="60" Background="Transparent">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
              <Grid x:Name="box" Width="24" Height="24" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,-2,-2,0" Visibility="Hidden">
                <Path Data="{StaticResource PixelDisc}" Stretch="Fill" Fill="@text@"/>
                <Path Data="{StaticResource PixelTick}" Stretch="Fill" Fill="@bg@" Width="12" Height="10" HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Grid>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="box" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.75"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Tile" TargetType="CheckBox">
      <Setter Property="Foreground" Value="@text@"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KeyFocus}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="tile" Background="@card@" BorderBrush="@line@" BorderThickness="1" CornerRadius="8">
              <Grid>
                <Border x:Name="dots" Background="{StaticResource Dots}" CornerRadius="7" Opacity="0">
                  <Border.OpacityMask>
                    <RadialGradientBrush RadiusX="0.7" RadiusY="1.2">
                      <GradientStop Color="#FF000000" Offset="0"/>
                      <GradientStop Color="#00000000" Offset="1"/>
                    </RadialGradientBrush>
                  </Border.OpacityMask>
                </Border>
                <DockPanel Margin="17,13">
                  <Grid DockPanel.Dock="Right" Width="24" Height="24" VerticalAlignment="Center" Margin="6,0,0,0">
                    <Path x:Name="ring" Data="{StaticResource PixelDisc}" Stretch="Fill" Fill="@text@" Visibility="Hidden"/>
                    <Path x:Name="tick" Data="{StaticResource PixelTick}" Stretch="Fill" Fill="@bg@" Width="12" Height="10" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
                  </Grid>
                  <ContentPresenter VerticalAlignment="Center"/>
                </DockPanel>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="tile" Property="Background" Value="@cardHover@"/>
                <Setter TargetName="tile" Property="BorderBrush" Value="@lineHover@"/>
                <Setter TargetName="dots" Property="Opacity" Value="1"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="tile" Property="Background" Value="@cardOn@"/>
                <Setter TargetName="tile" Property="BorderBrush" Value="@pill@"/>
                <Setter TargetName="ring" Property="Visibility" Value="Visible"/>
                <Setter TargetName="tick" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.75"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="12"/>
      <Setter Property="MinWidth" Value="12"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Rectangle Width="2" Fill="{StaticResource Rungs}" Opacity="0.16"/>
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/>
                </Track.DecreaseRepeatButton>
                <Track.Thumb>
                  <Thumb>
                    <Thumb.Template>
                      <ControlTemplate TargetType="Thumb">
                        <Grid Background="Transparent">
                          <Rectangle x:Name="bar" Width="4" Fill="{StaticResource Rungs}" Opacity="0.78"/>
                        </Grid>
                        <ControlTemplate.Triggers>
                          <Trigger Property="IsMouseOver" Value="True">
                            <Setter TargetName="bar" Property="Width" Value="8"/>
                            <Setter TargetName="bar" Property="Opacity" Value="1"/>
                          </Trigger>
                        </ControlTemplate.Triggers>
                      </ControlTemplate>
                    </Thumb.Template>
                  </Thumb>
                </Track.Thumb>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/>
                </Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style TargetType="ProgressBar">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Grid>
              <Rectangle x:Name="PART_Track" Fill="{StaticResource Blocks}" Opacity="0.25"/>
              <Rectangle x:Name="PART_Indicator" Fill="{StaticResource Blocks}" HorizontalAlignment="Left"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <ControlTemplate x:Key="ButtonBody" TargetType="Button">
      <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8">
        <Grid>
          <TextBlock x:Name="caret" Text="&gt;" Foreground="{TemplateBinding Foreground}" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="11,0,0,0" Visibility="Hidden"/>
          <ContentPresenter Margin="{TemplateBinding Padding}" TextElement.Foreground="{TemplateBinding Foreground}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Grid>
      </Border>
      <ControlTemplate.Triggers>
        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="caret" Property="Visibility" Value="Visible"/></Trigger>
        <Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="RenderTransform"><Setter.Value><TranslateTransform X="1" Y="1"/></Setter.Value></Setter></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.35"/></Trigger>
      </ControlTemplate.Triggers>
    </ControlTemplate>

    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="@text@"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="@lineHover@"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="26,11"/>
      <Setter Property="Margin" Value="10,0,0,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KeyFocus}"/>
      <Setter Property="Template" Value="{StaticResource ButtonBody}"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="@text@"/>
          <Setter Property="Foreground" Value="@bg@"/>
          <Setter Property="BorderBrush" Value="@text@"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style TargetType="Button" BasedOn="{StaticResource Ghost}"/>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource Ghost}">
      <Setter Property="Foreground" Value="@bg@"/>
      <Setter Property="Background" Value="@text@"/>
      <Setter Property="BorderBrush" Value="@text@"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="Transparent"/>
          <Setter Property="Foreground" Value="@text@"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource Ghost}">
      <Setter Property="Foreground" Value="@err@"/>
      <Setter Property="BorderBrush" Value="@err@"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="@err@"/>
          <Setter Property="BorderBrush" Value="@err@"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="Link" TargetType="Button" BasedOn="{StaticResource Ghost}">
      <Setter Property="Foreground" Value="@dim@"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="Transparent"/>
          <Setter Property="Foreground" Value="@text@"/>
          <Setter Property="BorderBrush" Value="Transparent"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="Step" TargetType="Button">
      <Setter Property="Foreground" Value="@dim@"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Width" Value="144"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KeyFocus}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <StackPanel Background="Transparent">
              <Grid Height="36">
                <Rectangle x:Name="before" Width="44" Height="4" Margin="2,0,0,0" HorizontalAlignment="Left" Fill="{StaticResource Blocks}" Opacity="0.3"/>
                <Rectangle x:Name="after" Width="44" Height="4" Margin="0,0,2,0" HorizontalAlignment="Right" Fill="{StaticResource Blocks}" Opacity="0.3"/>
                <Grid Width="36" Height="36">
                  <Path x:Name="ring" Data="{StaticResource PixelDisc}" Stretch="Fill" Fill="@text@" Opacity="0.45"/>
                  <Path x:Name="hole" Data="{StaticResource PixelDisc}" Stretch="Fill" Fill="@bg@" Margin="3"/>
                  <TextBlock x:Name="num" Text="{Binding CommandParameter, RelativeSource={RelativeSource TemplatedParent}}" Foreground="@dim@" FontSize="15" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Grid>
              </Grid>
              <ContentPresenter x:Name="label" TextElement.Foreground="{TemplateBinding Foreground}" HorizontalAlignment="Center" Margin="0,8,0,0"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="Uid" Value="first"><Setter TargetName="before" Property="Visibility" Value="Hidden"/></Trigger>
              <Trigger Property="Uid" Value="last"><Setter TargetName="after" Property="Visibility" Value="Hidden"/></Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="@text@"/>
                <Setter TargetName="ring" Property="Opacity" Value="1"/>
                <Setter TargetName="num" Property="Foreground" Value="@text@"/>
              </Trigger>
              <DataTrigger Binding="{Binding}" Value="done">
                <Setter TargetName="before" Property="Opacity" Value="1"/>
                <Setter TargetName="after" Property="Opacity" Value="1"/>
                <Setter TargetName="ring" Property="Opacity" Value="1"/>
                <Setter TargetName="num" Property="Foreground" Value="@text@"/>
              </DataTrigger>
              <DataTrigger Binding="{Binding}" Value="now">
                <Setter Property="Foreground" Value="@text@"/>
                <Setter TargetName="label" Property="TextElement.FontWeight" Value="Bold"/>
                <Setter TargetName="before" Property="Opacity" Value="1"/>
                <Setter TargetName="ring" Property="Opacity" Value="1"/>
                <Setter TargetName="hole" Property="Visibility" Value="Hidden"/>
                <Setter TargetName="num" Property="Foreground" Value="@bg@"/>
              </DataTrigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid>
  <DockPanel Margin="20">
    <StackPanel DockPanel.Dock="Top" Margin="6,0,6,6">
      <WrapPanel x:Name="Steps" UseLayoutRounding="True" HorizontalAlignment="Center" Margin="0,0,0,14"/>
    </StackPanel>
    <StackPanel DockPanel.Dock="Bottom" Margin="6,14,6,0">
      <ProgressBar x:Name="Bar" Height="8" Margin="0,0,0,12" Visibility="Collapsed"/>
      <TextBlock x:Name="State" Visibility="Collapsed" Foreground="@text@" TextWrapping="Wrap" Margin="0,0,0,12"/>
      <DockPanel LastChildFill="False">
        <Button x:Name="Back" DockPanel.Dock="Left" Content="Назад" Margin="0" MinWidth="110"/>
        <TextBlock x:Name="Counter" DockPanel.Dock="Left" Foreground="@dim@" FontSize="13" VerticalAlignment="Center" Margin="18,0,0,0"/>
        <TextBlock x:Name="PageHint" DockPanel.Dock="Left" Foreground="@dim@" FontSize="13" VerticalAlignment="Center" Margin="28,0,0,0"/>
        <Button x:Name="Go" DockPanel.Dock="Right" Content="Установить" Style="{StaticResource Primary}" MinWidth="150"/>
        <Button x:Name="Next" DockPanel.Dock="Right" Content="Далее" Style="{StaticResource Primary}" MinWidth="150"/>
        <Button x:Name="All" DockPanel.Dock="Right" Content="Выбрать всё" MinWidth="150"/>
        <Button x:Name="Log" DockPanel.Dock="Right" Content="Открыть лог" Style="{StaticResource Link}"/>
      </DockPanel>
    </StackPanel>
    <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
      <ScrollViewer.Template>
        <ControlTemplate TargetType="ScrollViewer">
          <Grid Background="Transparent">
            <ScrollContentPresenter x:Name="PART_ScrollContentPresenter"/>
            <ScrollBar x:Name="PART_VerticalScrollBar" HorizontalAlignment="Right" Value="{TemplateBinding VerticalOffset}" Maximum="{TemplateBinding ScrollableHeight}" ViewportSize="{TemplateBinding ViewportHeight}" Visibility="{TemplateBinding ComputedVerticalScrollBarVisibility}"/>
          </Grid>
        </ControlTemplate>
      </ScrollViewer.Template>
      <Grid x:Name="Pages" VerticalAlignment="Top"/>
    </ScrollViewer>
  </DockPanel>
  <Grid x:Name="Welcome" Background="@bg@">
    <Image x:Name="Dither" Stretch="Fill" Opacity="0.16" RenderOptions.BitmapScalingMode="NearestNeighbor"/>
    <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" Margin="30">
      <Viewbox StretchDirection="DownOnly" MaxHeight="400">
        <TextBlock x:Name="Ascii" AutomationProperties.Name="untitled.links" FontSize="12" LineHeight="14" LineStackingStrategy="BlockLineHeight"/>
      </Viewbox>
      <TextBlock Text="Всё нужное после переустановки Windows — в несколько кликов" FontSize="15" LineHeight="26" TextWrapping="Wrap" TextAlignment="Center" MaxWidth="580" Margin="0,20,0,36"/>
      <Button x:Name="Start" Content="Начать" IsDefault="True" Style="{StaticResource Primary}" FontSize="15" Padding="56,14" HorizontalAlignment="Center" Margin="0"/>
    </StackPanel>
  </Grid>
  <Border x:Name="Detect" Background="@shade@" Visibility="Collapsed">
    <Border Background="@card@" BorderBrush="@pill@" BorderThickness="1" CornerRadius="8" Padding="28" Margin="30" MaxWidth="600" VerticalAlignment="Center">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Margin="0,0,0,16">
          <TextBlock x:Name="DetectTitle" FontSize="20" FontWeight="Bold" TextWrapping="Wrap"/>
          <TextBlock x:Name="DetectHint" Foreground="@dim@" TextWrapping="Wrap" Margin="0,8,0,0"/>
        </StackPanel>
        <StackPanel DockPanel.Dock="Bottom">
          <TextBlock x:Name="DetectNote" Text="&gt; Сейчас ничего не устанавливается: выбор можно изменить до нажатия «Установить»." Foreground="@dim@" FontSize="12" LineHeight="19" TextWrapping="Wrap" Margin="0,10,0,20"/>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
            <Button x:Name="DetectSkip" Content="Отмена"/>
            <Button x:Name="DetectAdd" Content="Добавить" Style="{StaticResource Primary}" MinWidth="130"/>
          </StackPanel>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
          <StackPanel x:Name="DetectList"/>
        </ScrollViewer>
      </DockPanel>
    </Border>
  </Border>
  <Border x:Name="Overlay" Background="@shade@" Visibility="Collapsed">
    <Border Background="@card@" BorderBrush="@pill@" BorderThickness="1" CornerRadius="8" Padding="28" Margin="30" MaxWidth="600" VerticalAlignment="Center">
      <DockPanel>
        <TextBlock x:Name="ReportTitle" DockPanel.Dock="Top" FontSize="20" FontWeight="Bold" TextWrapping="Wrap" Margin="0,0,0,6"/>
        <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,22,0,0">
          <Button x:Name="ReportLog" Content="Открыть лог"/>
          <Button x:Name="ReportClose" Content="Понятно" Style="{StaticResource Primary}" MinWidth="120"/>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
          <StackPanel x:Name="ReportList"/>
        </ScrollViewer>
      </DockPanel>
    </Border>
  </Border>
  </Grid>
</Window>
'@
foreach ($k in $pal.Keys) { $markup = $markup.Replace('@' + $k + '@', $pal[$k]) }
[xml]$xaml = $markup

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'Bar', 'State', 'Counter', 'Go', 'All', 'Log', 'Pages', 'Scroll', 'Steps', 'PageHint', 'Back', 'Next', 'Welcome', 'Dither', 'Ascii', 'Start', 'Detect', 'DetectTitle', 'DetectHint', 'DetectNote', 'DetectList', 'DetectAdd', 'DetectSkip', 'Overlay', 'ReportTitle', 'ReportList', 'ReportLog', 'ReportClose') { $ui[$n] = $win.FindName($n) }

$global:busy = $false
$global:stop = $false
$global:winget = $null
$allItems = @($model | ForEach-Object { $_.Items })
$pages = @()
$chips = @()
$global:page = 0
$lastPage = $model.Count

function Brush([string]$hex) { return (New-Object Windows.Media.BrushConverter).ConvertFromString($hex) }

function Update-Counter {
    $on = @($allItems | Where-Object { $_.Check.IsChecked }).Count
    $ui.Counter.Text = 'выбрано: {0} из {1}' -f $on, $allItems.Count
    for ($i = 0; $i -lt $model.Count; $i++) {
        $n = @($model[$i].Items | Where-Object { $_.Check.IsChecked }).Count
        $chips[$i].Content = $model[$i].Title
        if ($n -gt 0) { $chips[$i].Content = '{0} · {1}' -f $model[$i].Title, $n }
    }
    if ($global:page -lt $lastPage) {
        $off = @($model[$global:page].Items | Where-Object { $gpuNames -notcontains $_.Name -and -not $_.Check.IsChecked }).Count
        if ($off -eq 0) { $ui.All.Content = 'Снять всё' } else { $ui.All.Content = 'Выбрать всё' }
    }
    if (-not $global:busy) { $ui.Go.IsEnabled = ($on -gt 0) }
}

function Add-Summary([string]$text, [string]$color, [double]$size, [string]$margin, [switch]$bold) {
    $tb = New-Object Windows.Controls.TextBlock
    $tb.Text = $text
    $tb.Foreground = Brush $color
    $tb.FontSize = $size
    $tb.Margin = $margin
    $tb.TextWrapping = 'Wrap'
    $tb.TextAlignment = 'Center'
    if ($bold) { $tb.FontWeight = 'Bold' }
    [void]$pages[$lastPage].Children.Add($tb)
}

function Update-Summary {
    $pages[$lastPage].Children.Clear()
    foreach ($s in $model) {
        $names = @($s.Items | Where-Object { $_.Check.IsChecked } | ForEach-Object { $_.Name })
        if ($names.Count -eq 0) { continue }
        Add-Summary ('> ' + $s.Title) $pal.text 17 '6,2,6,4' -bold
        Add-Summary ($names -join ', ') $pal.dim 14 '6,0,6,16'
    }
    if ($pages[$lastPage].Children.Count -eq 0) {
        Add-Summary 'Пока ничего не выбрано. Вернитесь назад и отметьте программы.' $pal.dim 14 '6,2,6,0'
    }
}

function Show-Page([int]$n) {
    $changed = ($n -ne $global:page)
    $global:page = $n
    for ($i = 0; $i -le $lastPage; $i++) {
        if ($i -eq $n) { $pages[$i].Visibility = 'Visible'; $chips[$i].DataContext = 'now' }
        else { $pages[$i].Visibility = 'Collapsed'; if ($i -lt $n) { $chips[$i].DataContext = 'done' } else { $chips[$i].DataContext = 'next' } }
    }
    if ($n -lt $lastPage) {
        $ui.PageHint.Text = ''
        if (@($model[$n].Items | Where-Object { $_.Kind -eq 'page' }).Count -gt 0) { $ui.PageHint.Text = '↗ откроется страница загрузки' }
        if ($model[$n].Hint) { $ui.PageHint.Text += ' ' + $model[$n].Hint }
        $ui.Next.Visibility = 'Visible'
        $ui.All.Visibility = 'Visible'
    } else {
        $ui.PageHint.Text = 'проверьте список и нажмите «Установить»'
        $ui.Next.Visibility = 'Collapsed'
        $ui.All.Visibility = 'Collapsed'
        Update-Summary
    }
    if ($n -eq $lastPage -or $global:busy) { $ui.Go.Visibility = 'Visible' } else { $ui.Go.Visibility = 'Collapsed' }
    if ($global:busy) { $ui.Next.Visibility = 'Collapsed' }
    $ui.Back.IsEnabled = ($n -gt 0)
    if ($changed) {
        $ui.Scroll.ScrollToTop()
        $fade = New-Object Windows.Media.Animation.DoubleAnimation(0, 1, (New-Object Windows.Duration([TimeSpan]::FromMilliseconds(180))))
        $pages[$n].BeginAnimation([Windows.UIElement]::OpacityProperty, $fade)
    }
    Update-Counter
}

$iconSites = @{
    'Steam' = 'store.steampowered.com'; 'Discord' = 'discord.com'; 'Telegram' = 'telegram.org'
    'Spotify' = 'spotify.com'; 'OBS Studio' = 'obsproject.com'; 'WinRAR' = 'rarlab.com'
    '7-Zip' = '7-zip.org'; 'Amnezia VPN' = 'amnezia.org'; 'Happ' = 'happ.su'
    'NVIDIA App' = 'nvidia.com'; 'AMD Software' = 'amd.com'; 'Intel Graphics' = 'intel.com'
    'Claude' = 'claude.ai'; 'ChatGPT' = 'chatgpt.com'; 'Cursor' = 'cursor.com'
    'Ollama' = 'ollama.com'; 'LM Studio' = 'lmstudio.ai'
    'HWiNFO' = 'hwinfo.com'; 'MSI Kombustor' = 'geeks3d.com'; 'AIDA64' = 'aida64.com'
    'Hard Disk Sentinel' = 'hdsentinel.com'; 'CrystalDiskInfo' = 'crystalmark.info'; 'MSI Afterburner' = 'msi.com'
    'VS Code' = 'code.visualstudio.com'; 'Python' = 'python.org'; 'PyCharm' = 'jetbrains.com'
    'Android Studio' = 'developer.android.com'; 'Git' = 'git-scm.com'
    'GitHub Desktop' = 'desktop.github.com'; 'Node.js' = 'nodejs.org'
}
$tileColors = @{ 'Word' = '#2B579A'; 'Excel' = '#217346'; 'PowerPoint' = '#B7472A'; 'Access' = '#A4373A' }

$iconDir = Join-Path (Split-Path -Parent $env:self) 'icons-hd'
try { $null = New-Item -ItemType Directory -Path $iconDir -Force -ErrorAction Stop }
catch { $iconDir = Join-Path $env:TEMP 'apps-icons-hd'; $null = New-Item -ItemType Directory -Path $iconDir -Force }

$iconBlock = @'
_window|iVBORw0KGgoAAAANSUhEUgAAALQAAAC0CAYAAAA9zQYyAAACcElEQVR4nO3dMW6DQBBAURz5YHs0H219MlJZSlIZS9jw815FAWiLr2lGiGUB4Jguj4t1XddPHgT+ut/vT987xrgsy7J87XYa+ABBkyJoUgRNiqBJETQpgiZF0KQImhRBk3J95aEtK0n4ac759L23223z+01oUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiblpa++j2CM8ekj7GbLl9H8ZkKTImhSBE2KoEkRNCmCJkXQpAiaFEGTImhSTrv63rIePsKa3Dr7PUxoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KQImhRBkyJoUgRNiqBJETQpgiZF0KRcP30A3meM8fS9c87dzrEnE5oUQZMiaFIETYqgSRE0KYImRdCkCJoUQZNi9X1yW9bZ/4EJTYqgSRE0KYImRdCkCJoUQZMiaFIETYqgSTnt6vtsK9+znfesTGhSBE2KoEkRNCmCJkXQpAiaFEGTImhSBE2KoEkRNCmCJkXQpAiaFEGTImhSBE2KoEkRNCmCJuW0X32f9V/U7MuEJkXQpAiaFEGTImhSBE2KoEkRNCmCJkXQpLy0+rZ25qhMaFIETYqgSRE0KYImRdCkCJoUQZMiaFIETcrlcTHnXJ99yH+rOaDLspjQxAiaFEGTImhSBE2KoEkRNCmCJkXQpAgaAHiDb+OSJHLG1nsIAAAAAElFTkSuQmCC
Telegram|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
Spotify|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
OBS Studio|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
7-Zip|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
Amnezia VPN|iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAA7sElEQVR42u19eZidVZH3r+qc971bL0kgCTsie4KIEAcBNR2XQcVthrntgoDLCJ8LoOMIqON3+47jiMOgo7gM6CeDuM297joOLtgdWUQNriQQ9j370t13eZdzqr4/3ttJJ+lOugMJAXKep588kM5d3qpTy69+VQXsPXvP3vPMPfTM+ZpCqsAnvnv7VyAyO3fgzPI/nHJwBABEpM9UBeBnwpesVIQB0su+s+xF1gRv7Zqx7xnRypG3EJHW68+MZ/CMVoADDrjNAICwnhrk8hq3G0Ki767V1PT3Q/YqwNP8PHbUqAIAC+ayMZQmsTLz8febPz8XIC3XamavAjydz1BfdsuZZov3IOI0X+xir3Q6AMybPZv2KsDT+FSrnSBPdbaIAFAWLyDmlwLAQF+f36sAT9ujBEBr5ZpR6GwVgQImSdqA6Ckf+95fDiYirVSU9yrA01L+2R8Plw8KAZoj6kEgUhEfFkpFcvpyAEAf9irA01j+EFPsBjBDvQdUCapqrEWQs6cCwLI19WckFmCf7l9wYAAEQBNgDqnmVAEQoKomjSPkinhp7aGHCv2HHNKGKuEZBgo9/c3eQOdPz/sws1UVAAQiJpcmavO5Z61bFZ8MADU889zA0/4Lz69ncDcbO8vYAATIGARODF/s7YIK/TUAoL43BnjanaWzhzJhQ+YYG0A7YYGKItdl2PsUPpUzMlSQ/DOnPvIMUYAVd3UTAAjRvmwCAOrZQIKiQVA0lEaRGmuOe+zA5ScCQLlW470K8DQ6+z+WwcAk/gATCAr7BFqaE1JxVgBiIlX1ha5uNsSvBYAyythbDn5a5YFZZH/ljcu/X+jpfl3caghAPO7vJcgXOGm3lgW50RPOX7Ag7TwX3WsBng4oIJFWVJksH5JhAFtfAeI0amsQ5uZ5N+NFqko1feaggubpzQMA9/X1UTe6Z1kTVgDkVQQgoq3UxOdLXRxHbT75kH2/Nw99ZvHia2WvBXiK3/5ZJ58cVKtVydnuM/LFrl5xTrYWfuYHyUSNUbU2OPMzv7p9XrW6yF21ZEmwNwZ4qt14Ve4bAg8NQapVEgD4jxvvPSQM9FfGBoe4NNHJlF5VJVcocprEv0nV//VFLzhqRFVpYAgGGMJAXx9w221bPq+TTpIswXjqoof0dAv2xv7zmsH781HOvxKW/83a4Iio3VJmpu2/hEi+2MVJHP+WvPzDu0494uapvbUaIvJ7FeBJFv7nf33n8UT2b1TkGCV6fpjLH64qcHEsIOIpCjOzBHEEURlUpZu6DN139rNmziXmgk9TZWaIiCMTLLdpc5AOOmidqlLGLyXZqwC72ewvq9fpJUc+/2CJ0tu6Z+47K01iuCRBmsRKgE5V+ONNAYg4VygiyOfRGBnBa+cU0oMOnRsgVYAIEAGiCOLcY+rlCjtn5qcAQAcHLS1a5PYqwC698Ep11Bl1YOnSslarJJ+9+c7XF7t6vhc1GwkAQ1mwx4/rbQBhQBIQH1G0q87Yv2umV1jVjtUB2IYho1CEjI7+L0v8Htp///tV1TxVYoOnSjmYKpUKoa+PMTQkHTPrAeCKW24pfPH0e5/j1Z8nzikBdto3fpL3JMAowAGBHm273lYKVwy54L3XsWzCxbEiScT29LzSR+amdNXaC4noOx1F5T3dJdCe7NfL9TrPmz2bqluZ1Mott8wy1vd59i/Lu+LLejHrCBvmKInaE2V5T4AmELyK+5v9uxsHduVnuNQpbY0lAM4GgYUxcHH8WduadQkdRtGeHiDaPdG899frXCfy9c4tB4CP3Lr4MAt9ORv7UpFkEYf52UGugKBlgYSQRm2hJ+bmT3hLUgHWxp4OLCm2kX72O9YliYAItrf3QvDGk+OHVr6TiP6yJ7sE2tOEP/aQPvDHn5a64vxJpLpIiV5K0AVhsVRgZiRRGz51qiS+W2Zwl/aSkNAufEjqQHRAjjeeeUB3SYgD1cllKSI+6O42Pkk2wCUX2bmzr9tTXQLtacKvLBncl2A/SqJ/C6KDcqUSxDmkcQwV8Z0Hz5mmKHpkphbRRbKLG3yICE4kOfOAnvYBpVxv6pzydvyNqnpjraFcHi6KrrSzH/1HouOSPc0l0J4i/AGAcNttebjmL7r3mXVKa3gY4j0AOAAEVZ7Iwc+S2WIRsu7i4h0DiBU4qhiMvvKA7qIX3WEdRUUUzGJ7e400GjcmzejcwrP2v39PShX3iFpAvV7nKpFoOvqR0szeUxrr1iXeOe2UZC0As63wFUatsFrS3VC5FQABEx5op7kNiUsMM7bnBjLKGRMBxm3Y4LlYfFHYXRpMHl75Alq0yKmq3WsBxvnFf/7t0PPA9tcKWHGOaQfhvEJQ0C7p0Zmsu6l0z0Roe/Evm12MnjOrWEpTD55i1qEi3haKRiCj0my9JThovx+qqiUi94y1AJ2In65asiTwQp+3YZgT50FTzOUChLS7uwxElVte85nOTf3tidmk7Zawl24uFr/tHlv5FiJyOjho9Um8iE+qAtQBrvf3+0fTkYsL3V2nxK2WJ5oaR4FgEGi42w2mIVCXIdoZo8PM7NJE4JzlfOk699iqd9GiRQ6qrKpBJ118ZuAAtVrN9BP5ym8GF9gg/Kek1ZKpKqRCYdQow+xy/6+ABxSkYKeK3sDQs0o5VhUw7Uw2wSzeC1Rhu7q/4Fat7yWiyzAO83j6xgCqVKvXeWl5qS6rz6cXHHRQOMrpLUExf0LcbAkzT1kBQs3JDNmXQApVTNltaCdym+rv5wrFLAVMEjSTBCfPzLtT9ylyKmCmx+X+FESwhQL5KPoevP+TGnNrMHefnz5jgsD/++tffrrY0/u+qNFw07FGCkVRuqQbM0VJrTEG4v0Oo3JVVRsEpAp4l+qOlICIIKo/A5Cq4qRiYPZ7+9EHAOrhMoulRGQeT7lJVDXo7SVYC6Qp3OjIF+1+s98z7jPoU94FdEAefPKmm7qiUPuk6AbR4LcG+dz7ombTT5ubqPAh5Uyh1M2txrB459YBmElEdjIlUFUEYUguSVYCZGwQzHbp5EqgUF8odZvm8Gj9ghce+eXKLbfPWhB2z08bIy82NniTLZXmgwiu0dAOzGt2ptzERORGRjwAZ4vFHIhf0gG6fIdj8NQPAuvZ+2g7cO8u9Pb8kBq0lA1f6dMUEDFTtUSaHZ8vdRlD1rVGhq9iy6doFD9bRb9RKHVDVSfypWqMgYqM2DD3QhC/DKDIGKM6qcZkSkOcNQpUTz1u/Wuee+iN4QFzPs6zZzzPR+1+ieNf2jBHtqvLqKpo1ni4MyijAWBhLVT0SwBUlywJdkftgHdLqgdI5f7BPBRvT1otZWsPUZEM6ZtqHp1Bq5TvKhkXJzd4pC9+z2lH/p93Pf/w37530XENZjrAezeZy/D5Uhe8S799/oJD733PKYf/2SXpf+ZLXYxJhEYAJ+0WADnti7c8dCBUaXBQrQ4OWiJK7Zx96mbfGS91Ln2FxPENtlRiWyiwqnrdkS/ajmkzhB4iEixY4HQ30NN3+RtcfdttFkSKNXROrrvrqDSOpYPyTbl0m936oiHQxrjdvvCjC0592ftPPv7XVy1ZElRU+XO33H2EAi9O4ghE234nUpgkjgAO/ltVqaLKDPpEqzGyyoa5iZWAiLyIL5S6S4lGp4NIhwB0UDwaS9mCufv81Ow742Xw7kxx/i+2d4ZhZprEEm1XFr7RBNj8U7pm/adx7/oeIhLdxQOseFfTtc5fsCAta80Q+H0+TZWyAHzKJp8AKfR0m7gd3eji5EUDz3/xlZVKhSuqfNToSVolUkBekS91hzKhSVEJcnlyUXzP6jb9ioi0b2iI333aEavJ42NhPk86SRcQAwpm9AR8OgHA0ICMBWZjBR1VNapKNLPnu7wyOlWajY+BObalklERPw03QBCBiCfbO+N9viS/3PDHPx5G/f3+icAHFCAFSBWkFbBWwFkesouJmpWbB48hyx+zudzfpe220hSTJwW8McawNfDOfVJG3T9VFy1yNVXTv/nhExHp5359948Lpa4z2o1RP0Ew5ordPbY5Mvzv7z31qA/Wamr6y5DKAGjWyXcH3Ivf5ovF4+N2axs+gapqEIT08pnhisMO3/9oIhodX7Le4nfHFXiSh1ecbPL5z3JX11+5jRslSxZ4ykrPxqg02itp/XqXOv+2wgtO+KXWagbl8lQ5BaQKoB+MeQsJWCxUnbhcancVvg9AP3brDc+FDQdtLpwZN5tTF76qD/J5o85vTOP4/OrJfTUQoaLKY8KvVCpMRHLlTXccoKoLk3YLNLFFM+1mQ60JvjvuuukyVa7TUfEXbr7rI6r6I5qIBALQAUblsH179o9Xru0D8KOO1dzmZo+5hk4E/5uHHnqo70DgMlssXihxDPF+h4QVVVWby5GLoxV+zTqXy+cPEXY/aP7mD+fQyc/7HgBorWaov99PkFES6mUGAOqv+87V9sDi7O8rC+3a4soCqe8NPXfBBOTVtWlXmf4qkVRuHfpacUbvWe2NwwmIporbulypaF0U3x3H7Tf8y2kv/0OtVjP95bKM5/0PDqpdtIjc5359z1vzxeI1Uavpaet0stP4GbfbS9cmj57QoZZtavwc+5yfvfnOn5W6el7ebjU8IbMgREDiFa/Yrys9+uC5Nl637ur8/nP+j9bUUP/26/nja/66au25EoSfZ6JS2m5PCnaNYRTey3C6YtXqIHVHJt6JNTmGWRsHvQ9+H+3cu+m4/vU6WLHom68YWprJr6/qtwan9Yp5s4YTPRFGF7DSc1TlWFE6mBn7FEOmKNXlHvJ5u6uE/8+/veloJT2zPTKiIAqm6KhcvqfLxs3mreJ9+V9Oe/kj403++DPU8ccMvIqJQRP5cSIJczl2UfTjrd0HkE2PqQJgDj+aJslLmIjG4ncnwKzQ6KEFa9BoEgOv0Ie0QIdQezI3MD5+HGcNrk0eXXUPCvn/DkqlA12zKTSBEhhjSKCRX7vuMROnR3iCMjF7n7qgtFrRVXqDUHqsLv/6O+nos367rQu6aIaT/InR3b9dqBsfefGIk+MDi1nFnIGIgk0m6mbbL4ucfNE3+RszqsvXP+EKsKxez9iy4i8sdnfl26MT+uVtjqi6Yk+3jVvNn7WjkTde9qJXbxirF0wCLMlVg3fum4q8NI5aY7du6zjCRO0WlNNfTiIoqajye4l+87lbln+32N1bbo2OeMNkEhEcVsohbw2ncaw2zB3q/LrTAPxiMjew1WsrAN8p+d4cPfbYy4Og+L+2UDjURdEW7oAACFj8uuGHdLR5GFsbeJ8CGoBzq4wJ2lY2kOdS/nh49yt/53VfVWtuxugGnzxy92GG8YKopX9ljdu3ZB00JLQ9I/HeSyQmHxDiyP9BgM880ORvHlddlgBArQxjn/DbD5LKkhsPgfdnx+22btGLvyPhN1vXj6xv/90Vp7+6Od7fb30GhoYMAOfyeGkuX5yVRFsFcJmRF2sDdknyWFPo1wDQj20DoY4VIGF8PG63X2c44/sFxDiiFI7ZFU/FomU38uqOAkwH5HEdJbhDH9nweiEZoiDo1jQRImJmAxWCojHCsqHgiQOf+sxomoba4ipSJRCTkVYkbDjHvV3vhOCdGFmBQncAKEFSQdRsqFu/zqkQQGJmFKxpxv7hxOlljz7k/t9RV94Tj8UDGFjsieD5Cb/9BIWTdxe6urvFOSHaPsqnIr7Y3W2jRuunI+tbf3fF6ac3x9zIpO+zZk3H/JpX2iAAaEvBtjekiEec5EtFEOhnl7zw2NFyrWYmGgHXsQJ04QuO/pNLkh9ovkQjzvv98gZzcpa8ahZcRhFU5NV6//356cK0ROSWLFkS0EEz/6hJdIHJFdjYHBMMRDRS3jjKudVFe6AcFBzqW9SNEQraPuh+mIg3zbQCEbF4URltOz88LNGqRyVqJC5qxj7xUG2uVUkTLuRMEDBxI5YvtBKcXPrgnV846sp74sHKQqsAUXWxG4sZ7BPXi1/harkslZtvnkPk3p622zsstqiqz3d1maTZurmQUHng9NOblUplu8KHKtWJ/CdvuqNbRE6P221AO9E/EdobUiSjHsTg1nAEWH89sP2B0PMzziEdf9eKz+WYysiV+OjuMOsAyyqN7KJITS53uGN6sar+fCpuYPx5/vOfn3bYT9e5lQ++gfK5E4GWmCDOg1ozQMZAAe6i7rAoTlY/RCQRsBUYSADBGOvXrgS5FGDLgEBVVEZWyYwi27bH7YngfTMvueMGABisLLR91cWeqovdLgOC5s+fn3XnmvTv891ds51z263vi4iEhYJJomh528dnXvLCF45WVLlarW4XTx+b5VckszCXL+zn03RT42d7fYqk4UEGysby8Irh9ZFzP9/RQOg3EHkF8OKj9r/p5F57y8mHzKYZ1ngZR9VRQCifB7y+cWcw+gwdHmKt1YwprL2Bu4dncrh+H9hkH8AYqGbMQwEQNZh8i7etkWn2q60RyMZVAJtN7AhKWtrlNtpGQtfGJnjRzEvuuEFrMKqgRdXFjiYHu54gvL9clkuW/LwXwLvTKFbaToFHVdWGIfnUbZDE/d0nTnnZqrLWTHUqnPl6fYyf96ogn1cyEEkVzbUpkpYHcSasIJcHE370gVOPW9/BDHS742SHhgwRSeTxZQiQypZ9BgSwNpsg5jN13bqDs9Bl6li9aoWxdDZTf7+H2IdBnIdyDk62BSLj0cmb1UTgVj8AdEBPVRFjDWF0JY0OD3+w+5Llb535/j9t1BoM9cPviLvET1i1j0gLEry10N19YKdDhicd3cEszExpkr6jetqi2yuDg7ZO/X4q6GJ/f7+/4pZbCgqcHo22qL3RcXNNAhfLZlxTlYgJuZlBli719e34e3YsRD5t/cCNjqwNwpDHF3WIiLxz3vR097hU39NRKJoKKKZaM0RVoeOOS3T9758LkouQJJnubREjEeBTlbjRQbR1KzDXwK1+ANoaAdhAvKixlkhdGrXbZ/V+9KF/11rZqIKof2ru6Qlpouwn8pf/8acl8XqBS5Id3X7Jd5VMkkT/9rFT+75XGRy01Sly5Gud/T6yYdYp0QZ59sZHGxqPOFbFeOErs+G43YyIeagDGsgUAjXVWs3QIYesZ2N+gFIJ2/h4IpJmW8nI23T490cCA6q6bbEmKxbVzBjjmajf67rfzNeR318DQ79FMf9CRBG2vCQCsAWiESUf85aiUcBY+LUPQzasBNhCVdQGrMTkklTfPOO8n35TBxfaDgqou40QUuuka40od2ahu+vwuNHwmCTvV8DnCgUTNRpL9pnZ/r/lWs0M9PX56jTf00f+5blSN1JNPTHZraIkCfNFE7caQxe9+KhlY5jBlF64XIYC5Lz/LlqtdwAw4yu7RGBJndgumQMvA0TVs3TJkkB1kIA+BYYI2LJ7WRt/eS68fxeg56C7q4DRBtBsCTaBQZRpLxlo0gQaq3nz7e8YGbbwax6BX/MQwCYrkjGLscbE7eTtpdd89ts6uNDSosVut1cDy5kvJFV9h4qoThL4q0KZmLz3sYe++6KjXhWXp0d5ov5+8rVazYjqK32aYJsQeeyREYHY/E+GGUyLbSQEaNTySySJ2zYIyBojNgxhrc24hwx2rTRGLnyDbvz9m2nBgpRokSMin/1ZFV1zU7eO/OFvtPHnOpxbgp6u88FUwEjDAaywwbg5hR5I29DR1cD6BwAZh1YTg4g0XXmf+jUPdoK+7GnmCoGJ2vG/FF/z2Wt1sLJTwn/cFqBWqxkaY/Za+8Kk3QZNSu9SyXUVTXN4+AsfO+Ulv6vVaqa/v3/KaVS5VuN6f7+/C/OeYwjPSdMYE8QZymRM1BpNWAsZuXJo6k2DxKwA0HX4fuuG/vdndxCbE0lEuru6+OD99sO+M2colChxYYCUPZi+psO/74PXXwEkYBwKNs+F+hcilzsQYQCMNoGRUZdJT6xGw0DSAlwEqACSZgGddirZYxeIGOqdpo/dA21uoDHhK9Tni6GJm/HPSq+58qNaKxv0Vf2TywlUOidXKnJrZGLYl1TFBgFHjcZjKfuPqyoNDAxMK5Uay+Ntzv51PlfkVmOjJ2KzFfNHwlzOJFH7dxefefg9F0/H/I+Zqezf+C9d9eV7ukqlE5vNJimApffeg2cfvL874egjUSz2qnhStiD09LwTafpOqAJhPrP87QhoR4pWJGBigKy2NwDNNR3Bjw9axlwAQxUKymrHcA7pI3cAUYPAdlxASOxSrwq5bMwGE+38sgv7eOr9/UT+siVLeltpo5y0oy3LsZoFuEqAMGtQKLCODF9+2Qtevu5EVVOtTk9rx2IF12q/yttQyRqibPFHZi0JgCjZIIeo3bqeiLQyOGg7zaVTNgL1ep0B+Fxgj2QAuTDclMffed+DwYo1q+WEYw9qHn74jCKIVTaOeCYwQEA7ls6OIs66SIxRnwIjK4Bo46abDSJkZHZkyX+mdIYtEwwTnCBddW8mfGMzhelgETlrOE7S1fku/zsFCOV+eVJYwZWhIVMFXBSNvLrQ271f3GyOaTuUqLOqCWARH3oxZsWqR2eMRP8FVSpjer3clUoWTX/4w7UTWkvvPa2dDzXcZ4Yzvd2GA8NkjFfAwTC1W6NpYOjHndROpoNlXH311ba/vz+95kvXvCKw4XPjJJHxjOUwCNFopnzTkvu7H1rRixOP3x+9s4oWSUZJz+oRY1/cQuMmMPwIkLaz4A3QjH6mYGaD0BLyOYYI0IzgnWuQhmv9hlUHSWO9BW8W/qZLZRiw9n6sWdFGZaG57fwGDVa6tA9AB9/X3WMBOqmVzwf9wixgFnghEo8wdT4XpwijhHKtKJ1B1iSjo/W3vPPtG2uTEBp28GbcadA9IxcWbLsx4tujzQDWgI3x3NXVMrnisM3lcl7873XV9X8GgOoUAsxKpcLz58+nTv0+/epXvvoSY/gahVJHqFugecYQVIH7H96AFatHcfy8/TDvqNngwGQ15E5Yos11wOgKQDyUjUBV2bBBoWBAAJrtRKLkTiTuZnX+DsN8R+Sx1G9cneQ2PLI0sMHcxIlOUEtRXf+w0ln1bZ9hFbupMaRD9/pS7fpZUdi614iW2Hk2iVObOmJVZi8ZL8kYUiLviBe87W1v+ePOTcnIoIVLP1y7MQzyp6Vp7EHI4FPdjMcUij1otZuXXfavZ36oXK6Zen0iRVOqVAYI6ONqdTP+8OUvf/nQ0IQXE/BuZoZzbru1jIzCJ3BOMHd2FxY89wDMnV0Ckja0tQ5ob4SCBCBwPmCEAWSkFbGlQe/0JyYIfo4HZ9+79ZyA6EcXHqlMtxvi0GdJFW2+/QH86GqX3vcbo8APoHQXSAMmJqiuR8H9Z89F96zpeETdZQpQqVRstVp1137l2tflmb+fpi67KoTM/I/NVVH4fC5n2lH063Pfce5plMlRp11kqlbln/6pdrTz+AszBR2EjrZi8WdJgfKpd9/tfzdz5rN5w4b7ZN68pQT0Yf78Ndrf3y9bj4H/xpevfZ4jnAvC2cVCcVar3cry7CkSV4kIaeoRBiyvP6WUlGyS96nL0M5CzsAaoBXfCS/XgX2Njjznni3vUs0AswlX30U47zyXXH/JPJHkD4Yo6JQcafOXJE3v+7VqYx13F8PNhXZRoGQxvDb58IxL7/yEnndSQFfflu4yFzB//nztgAgvt4UiIml42vq1sll6MMYAhB8TSAcHBu0iTHcyRh8DVUm9vqqQLwVR1Ng2+ldoEOQ4TaJll11WvnUML5rINr7//bVCoYCjRfTFhx2SvlatLCzkCzaJYzRbTU9EhqYxakxVEQQGBFHj2wLDMEFAKOaNRPGfOXGfxsPRt2jR26KxWANDQwZ9QwJUlToQuHbqFdFPPqATVM5AQQ5u7X0qjbVMJsBI2/mxy6QKKYkaIloFANi/a5cigdTf3+9rtZppjzb7kiQGVFm3NSYKELdabYHPSBRr5q/R6a996/PValb8yS4+TygEZgYZerDyL/UFLkUo4nOq3M2CGUrYD8CBIjiKgPkgPsAGgUnSVIjBrWbLAWp2ss9PVUHGoGkt5xFYiJeN3G7/Mz8Uf3GT4AcrFkMYQwndFOZSZWafAAQ5+PZGcSuWZx9RN3UTZcrPMK1YGwHp9egEg1ONB6atAFpRoiop4tGjjbHHqnpYOxb9bulrgyBAFCePqtU/A0DHBE/L/BORfOQj3z5U1J2WpvGEjR/GEidpBIlxemPYn65OiQxTrtvA5i0MByACvHfw3kHVI07i2HlEgPYAsI9nvqAo0FsiWAaLasyxvJ7mnbV4k+D7qp6oOjXLl1W1Eg1yhgyLiIc21kr60B+ZfMwgu3WRyJcK1o40/X+VLln+mJZhiKbOU5i2AtTnZ5y/lWtzfxXmOBbv4yw32eqheI1saEKX8vfee+E50Zgv3wnzryLyily+VIjjdtZIOuYYKQPT0raoayh8pAw/Fn94pA2v+X1TNblIxlrIsyAUIOKcc6QiItjKpUxvbAwocaL7djOjGFgdje+geWcvznx7v05Z8J0r21x2g7HWwvTM9QgLXlvD3o+uzpPKNsIXQIoB29GWvxclVDPyEmQ6kZ2dvvkvCwA8tjr82yDIh0nS5om7eykIcwXbbtNSAFix4gADTHeW25B0co5XbPrOCqNe1TmFRAoXKTTJEg5iANyJQQlQD0qGlQpzeNMon85NVyaC89wGyGRUcB3Xtp+lj7qZyTGmPDTBhFAwQQ6cyQQlKHGPPlQrEPW3VacfZBu4kjopyLr7SVQtE4PYImOr6xZxj2VAFLFTfuusC5at07XgyRpAniAFUACkl3/gq6V1hL9SdYaZJhnopFYkRi6QewFgw4aZ0/pg5XLNVKv9csEFP8m1V2x8fmJbEPUEIYhXgma3n2gzmrp1ZkMMSKLwscIWCOM6ACnbDoCcCFRVNgV/zAxm3sTcJqLNKV+awotsAXc7AWZ1scydQTnEDgzdDylmA3hoUzVvKmdZ9ouiNm+MQhFuii82Vwa3rK105azZ2HJfmvWh5TdprWyov+53aTUwy5+BDbn8kQTsO9aNqxmGPu4nI1N5J5G1fFdWOCpPVQFo4cKK7eTwyqMjAwbhgWnbi8Swkm4m0BDv+PmqAK6tHchAVVWdKoSYSYSKxWIpLJVKprMDIBHxI6lzD8ZJ/KckSW6N43iw3W5fnyTJb71Ku1AomM1TRgDvVY/cn4QtjE+9cDGf82n84o4FM9MpqwKAIV+ymbVRUp0wnc9uP5nR2DVylv9dFYSlO1cPsDuTkqling1Ck6bxhO1OqoBhAyW3Htiwduxh7QjsqSwcMNXFVbd4cdVddO43nwXBpywHf5O6RIh3rnRNBPhIPIRhTWCCMGe9T5Gmrp2m+qdmq3kbqd7lBXfB4oGw3V6VFArtBx54wA0MDPgxd1Cr1Ux7Y/vwdhR9LJ/P98dxLKLgQggcNpsshIhIPQLDxHQGgK91XNg0NKAOR6Ynb4BUtmM+CL6YN3a05X9YvPSOB7VRYZp2fPU4cAA1ODLM5eAl8ZusyHjIGqRsDHlxK5YtmxlvD3OqVCqMIXB1MbnqYrhzz70mP0sKbxfCR4Mwt1+ctGWiyH+Kn9SDYCwVTGACpNp+zMfyE4YMMfFNRPs9eu7bJ8clqtXNuVSndH0XgDd89StfzRfy+de2o0iYmAnUIXXCoBUDgpfqg1+fSXTWhg6avOPbuXQ1ZS+gvQEzIsj2psdx6gSi+LYCNLQZKt+1CrCsk8drSw5OnEcSySb3P666KcSqsATxuq5ef4Mfz70cu+3lcp1rtfJYXiwXnHVdj7HhmwG6wITBPPUp4rTldyY3V1UBgXJB0TgXw3s32B71X+P98Z1PXvp3w1tzGmbPnk1r1qzRpUuX6sDAgGZZxjaxHgYHB+2iRYuci90/NhUvT1LNBwWkSrCdleQkqRcuhrMRuZcC+DaGBg2mAn6taHRiAOxDhrJJmBOPzJPQgNuJrFRKf0mAanXx7uEDzFu6VAEgWislH6SIE09bcxqzB6HqA4c0o4YTUKFKJXMhAwN9noi0XocnAi5809ePhKG3kKGzrc0dJuIQJy3pBN5m+ks+IEGQN6IeqUt+xAaf/vRX+gfHB5flMlDOWq2xNSll/K3f+ixatMipVpjo7Xff9KPr/rd3VuG1++XTuBAgEBkHTxcLQBq9DMC3sWaK4FcHvWPGPqDJYxuFSiG0nHj301mX3DdcK5cN1eu7RwHG8ngF9lVMOl0gM3hKEE+j2a9XNXuuValWgUvP/u4+EbdfAbV/49W9Kp8rFpxPkaRN38m0eGduPTNzYAsm9fGt8G7gM9ed9dMt6hcDA75O5OuPa018HysGFPO/8TP05P4WG10XlMCBIYAgThJZuTL2ax5ZoLVKSP39ydSKM4ulI+G58IDoxGPoSEFeFKp6IwCU562m3cUHoAyyrvCG+9CjOsZjmEhLSSnr2B0GgIvOvWaGpcKRsbpTjJoXNxH1hSa/DzFDU0GUtBwUnKViO4XF+cDmjYiLUx9V/3j/3MsXL17kFEr95TrX6/2+Wq06VKt4/KfPE0hHWtfdWHBRk9lYiANc3JDmsJfhtSytkZ7A8klpUV8A4FeolRnbSdGydi2MKcCBXhQTddRphl+YZux9YM3vt1Cc3UUIWbHiAJNjLW13DpKqSV0EkJ5+wdnfGFTR+SnpPoWwixWAczGSNBaMtT0CdmcnFirE58Iu49JkmXfpO678+tm3jpl6qpNH/YmewJl90O5w/b3p6uZyVXewazdF06iHRKxhDoTZm1Ie6Wj7NQB+NdVXvr0yLySSg53oxCm6AsYSUofRdLR1fwdA1N06IyiXi5gUue29LRGRiAOzPTgMcn1s7GxAOU6aPkmaXsQpEbgzjOHxzNv0+bDbpEl0feSjRVd+/exbKwsrNmsg6t+1o1f/eJP69Y+VTDw8m9JoriEukLGBy0aXksYOUH2NXnVeQP11v92B0J1neWjIM1VxgJssASCoyYDM1Y+i1MLuHRKVfUpr92dVFDDm6LdzU7w4TV3kvYzN/ifT+Xnck0kU4sOgaNK49c3H2vy6//zaOavL5ZqpLq663TRb1cMETSirgLx0QLDOECxOEqfWmqPTA+0pWbpRnvxZD3RQwFx6OICC345R7/jIDfMHlqVP2pQwoqnlnNTpeKBNgC2eqBlELh92mSSJav9x3ZvOqtf7k0pFeZff+k112s4cHsjqrDQ1ceezLYZQWzpzC6hvwrMw63jyOKYrzwTAb6+7CgR9op4mT1f1H3kEHqBmR6a7fQuWQn0uLNokbQ8Oc3SuqqKCCo8ti949o29rYyT9e2ANaCsQpsMosi4WSdfcd8LtZYRT4UGS0jxjqANgY4/cF0DzVi8VQGN6/CrYGdOqXnVqFkUVYjkwqYseIufOuvbat0UDA6Aqqrt3E1dnOJOK/h6ph6qY8SpqrSVwkMaPLN/AK/7yV89+/vznK0BaK5uJMgAMbAJynuedQnV7+EdnYIXuZgWoVCoEQNfMmZ8HeI6o30EMsB2UDuqJiKwJKLB5Y41lxQ7HqyozKbJe/rf/x9fPXlEr18zuvPmbFSBTuHwuGIrbSWTYsEKFCSAbiItb69MHf7fOrVzWXSgE+VT92QQoyvN0EpeqGyqHzlDoc2OnwHZul8+IQjMwMC/YbQpQQYX/OQOByBbcF6wN9/feyTS5c6qqEgZ5zoUlo4rUefdomsZDXtyDlgPa/oxdkTAoGueSz3/22jfdUFk4aPt3g8+fUGDVrB+STr/ifiL8KigEILasZFpuxd2r0uVDrBsemUschK1IANX+0f84bi5RVbSy1TMfCw6LuZMCw/s4v51noB3eA1ERPSNmtyhApaJcRVXeed6S4IJzvvmNMCiePVkVcHu33rClMMizc8mtUdq6kKHPm1XoOuqz1715kYE9zYtbbYydUAlUIcaEHCfNR0oeA5VKhTNS5ZN5+rlzI//LeThpD69N7vl15B67fY4hnaEcEKBIvfjugp0pkTsra1VcyBMzi7ivlGMo6eQBYNZzAwUa6Jrrdvm+gIyUQf68864qFqN7rgvC4t9GSdMRTWO5g6paG7KqrHM++cfPfPWN124dPMZdGDajut2lbYZD8i79xGXfOGtDrVwzT9btH9dEJgBQaPH3Rx/89e22veZoSX2BbIhUVGnMPRJR6hQCvFM/c8Tn6aLF8fhhldRf97UajN6HV6dOsf2paqrWMMjpg3T+bemUK407YwHGGisufMc35hbi7h8HYf5v46ThCNMTvjEBichjjuKXfubaN/1XZlUGbaVS4crCQQso2Za82JpwjvcTNWOoWJujOGneHxUa/wUo9dfLsgfs29NsDMun27Lx0f8uhKYgZPwYFjB+tEw79dKV52Ma7eB12bjX7LlrDUYBOuPheSdZQ8e3U1HavlVWYwgilE0+GVhodokLGGPkvOfNX3sOO/vLICgsipKGB8juCCvS8a0XRGoMqSC++HPXnPOnSrkWAoRqdZGrVqsyhKGsdziR02wQAoR007/vvJZ6VcshKdFXrr76/Fa5XOcnI/2chMMhqqC49+DPjbT8vYWAWCeuyysp4FQvUgWhvPl3CFCXyltKOWLZwcIJBpnRtncK950nog4wgQIolcs1s3hx1V149tdfFYTBL9mYeXHc9ITJmbNjH5tzhLCXkduHUZjDWto/YLuvj3oOKt5UqVQY85a6zepBWLy46q64olbIzabX2FkOhbkG4QxypgDPOZKgi3xuZmC00N7Imn4VAObNW7pnCL8TvaMfPPe9ixvM/CHDRDRBNkNEppmI5EM6dfiyY19KBNXKQot+yCP/esw+qnhDO1bQdsy/qPquvCER/dGsD939J61MnwC6XQWoVCoMkNbr/f7Cc755kTHBDwHa17lofCeOdvYcSedPhQK2RMjPMSjMMcjNZARdDM4xyKjawOZF9Ihqtarz58+nzUSM/zYAsGaNnFaYkX8OrFcbmjCcYWx+X8uFOYZys1i79yshnGl+8tnrzn1o56jluzoUgFcFd1+8rN6M/A2lnDGqmGiat4ZZxfgiAFiKNUyAlgzO6SnxnMSLn2yopio0METtxEcGqGTYAZ64pVEdBq4vl2vh/kX/2dDmz0/SdgekoWx7OoiZiQ0b4mxODYQcgl54W9w0vmIL5q2qujAs2KjdeimAGyb5DIusyWmaJB4E27EP1OmIYkkFkuovMsxhiIE9SwG2UAbLH0mcLmQGb20HiGAasWhg8IqNnzjmpBkfWnabfuaI3Eik705SKLbbiKq+lDN2Y8t/dOaly/+iFfBU4fgdWoBaJ9h71xu+cvABeXd9R/hxNtPHmDDIcSHfbYMgZFVNnE8fSNPoFs/xkvxsahZnFI0KZJJYlNM0gULefPnlPy0tXbpUx0asdrqEiJgXeZ9OtEVEjWFO0naMHC8GSAcG+vweKXiCaKXCvR+84zdxKt/tyjFPYgUkF7BlRmX08uPnDLdNtRSaI6LtBH8KdT15aze2pTbz0uX/rrWyebwl4C0E1F/v9+8567oT84XSUC7ftUjEIZ/ryllj2YsfTdPolihufMq55Gwhfe4IJ8d+5ro3v/C0LwcvsCX3vCSOfhKGOZ5oYxYRsXOpz+dLh65dv+H91WpVrr76NlupZAslKpVvHqqqJzqXbBOPZBmEhYLuPXG+PDidHUNPyhnIYN0wh8vbibgJdxcRTDMWMOM14uP7AsOXNBPRyUivoiqlkG0z8X9WTc6rVMAo12Wqrd9TUt6Pf+BHb1yzrvVNwwGStLWKyfxZRX+rJL+jlG/97LfevGr7QNE1+TTt/o0N7HOSOFbibdeuMBsl4iTx8asv/8Sbbrjggs/kVq7c3x1+uJyTyxe/EsfRRDuDfS5XNEnSqP3rx9/4hh3N6N8TzlhevuETx1zfU+DTRyM/IalVFWoNyHnopH4fkICJAB0V4LTuD955u1Z2nv49aQxw6GEznv/YiuEPuiD9teF06WeufcvGbYTcIVmgD1KtDoyxFfS8864KqtW3RZde+q0PqJqfE7NsMbFhEznEwxjK52yu/uEPf+ud//qvb/wOAFz64frLOJt3uw0DIquoWXhv7su6hLMR8XuyAqAOVkCGma4RxemTYfpEICfbFb4aUgks29FYz9/n0jtvzzp/qn63rI6tLBy0y+as0Vq9LJ3PqDsCjC659FtfKJV63tVqjTqibfGCjknvUJ/9D1R0DRHOBTjY+uWzMb3i9pmVt0SNCz74wbM+V6kM2vETPfZkC7D+smf3MsLloaW5iVOlaZZOFXC9BWOHW/7yGZfeefFgZaFdVF28S747ZelfHy9btkbr9bJMF2TJRr6BGo3rCmG+8ItcmH9BFLW2UQKiscXNRLlcAcyMKGpuypqzOcgEUdXukvh9Z6aYOcNYL/Gbzjrnbd+a7lzBJ00JOvn58CeP/mZ33r5xJHKOdgSgbVHtU5lZsDwSuZ/1HLb8VWOA0+OFfCcNAqvVqlSri1zGppm+j8388gCuuOKcZgzXnyTxA2GYt6pb7szznuCFyXtIq9X2o42mF6FOzx7BOYK1IgftF/tDD4y5u0uscx5JbDbiKXRuW3GS6bQf3zzdMTyatXvTaCwPsAvOoX74gaWbp+7ssYsjq9WqlMtl86mPv+lhlyav9t6vDIK8UYUXITCrzOhN3X6zYz1o/8QdMDel2bNS5HM+tVY1n/Pp3NmJO/yQCPvM8BYAew8lIljrzVNJAU7a/zYPAAZ6eyP2SiCjUx7YlNURnOh7uz9y+yqtlU21CsFTYXt4vV73HTO99JJL6q+ygf7Y2vCA7lKzOXsfXwisGGYQQGE2Lg8q4kgExAzDrKxKcLJpLJaEYWjaLTlQVWloaIieKkqgFfAG1fUkUEtEfoq7ErvyxoxGfvGsS5f/j1bAO9Pu/aSuju3v7/flcs188pPlP4y0Wy/fd2Zr+WGHUMkar6pMzhGcA5wjiBAB4M5sER5zBzS+MEEEUXkJEemaNWt0jxe8gnDASYaqEHizqDtv2OsOCJ5bcAIIpJSNYJmEN7DH7w6u1/t9pVKxV15x9rJnHdR6XZrog2GYNyLej81CHo/n6OSxhW232xoE9nXXXHPNCf39/X7JkquCPdEMjPH9iKB0/m3p8OXHnJEPtBI7lak847GOn9HIC1laogDqyxbrU1IBOjGBq1Qq9vX9f788iRuv8N49mM/njUxjmfLm1NHkLfi666677qAFC85PtTN4aTpbu3YlCqy1sqGMpOBXVebt1/jkMZ9hxY9VaWbilKaaAjIDqkg8sDKbjg55yirAeCV42/nn35lErU1KMM216hzHseTC3HEuwdDgD7/6egWIFlVdNkSjwmMrUnb7ra/BoCP4WnleOHL5Me/u6pLflArmQlFo4lV5+tRpldi53Uxs2bVnbKroNVddc0yYs9cbaw+Nokh5ioukiYAoUT//4MCcfFQAJncLRK+BBj+go/rXbA68Ftr6ssVarmVTsp5IvHxrwY/fx9P6t3llYr00H/CJUSqIXGfe0PRciBoCeUEMdvNnXHzPvU8E3WuPUIAtRst+6UvH2rDwM1U90HuPHbGKmYAoVT3uIPYnH2UYooRCnmAI0ozXIY6+L48u/Y6NRxfTa69ubUm2hSnPW5i9/vzFWq8D5XmP44HOL9P4qLx5+fzXgPwlOcOniQKtRLwCvBO3PosBMhBGieRFPRffdfMTRfjYIxSgM4kj7O/vT679f9d8vKen98Ojo6MpgGB7wm+nqscdwP4FxxijAsoIw+oBBecKBmkLct+f4dP0gejum65Ba2SxL5b+NPP9f9pl4FHzU/NfA5F/sIw+JkIzERnj/j2e1xWFlkKiVuLeNOPSu7+llYWWdhH8u0twgB2dDRs2aKVSYSZqTkz/70zTJwZD0U4VR+/P7gVHs80GvjDYEAAymvWY+3TVY96nLmCfPqvbJNVGYMFxtH74k8csA3S5Kj2ohBUMXe2FN4YBRsVwBDe9ANKL5C30WCX++wDSx4YwGotSNsbrCYmjmNQFgQmQ0JG7MwbYbQpw1FFH6fnnny/XfuXaKEOJddMknowDaoUNc4A2Isc4Zn8bn3osG5AhiELjlvqoIfDOqUig7RFoa2NINq/pmntaUaMdwIaBNTQrtPRCa+iFIEC8InGKlBTOwyMbWzNNM0mcC41hQib4rAtoh63tmUp3ID7d5H54ksyAkK2SOAZPEOFzj1KATceEUAqhlEJVOoPwhEq2zWg9OBJEDwwfc/hzSyeceMQs+Bhu/QYvw6shjY0McQzVAKrEzMxhHunImoZbc2+OTRCIqqYCpKLjyGlE2fQREBN2aiC0AmilIhnEDwNMvomsI3TppHbGGkLARNyZptxKBRPxABTEiRcQ4Tlj/n86c//3eAW46667CABK7T8Xe7gIajeU4BxUfM4keW1u/Fwhuu/fuTG87oQFf13EurWvdKseeIf1rReBCG0VJWYlEDMzlK24kVUNd/+SwKiGklmTscdKWzRYjM3efhyPckd8fUG2YsQwmVKODQhoRD5NHdYk0IdBWE+KGIRFgaHexIvnLZWRUq8A9MgNhXkHAcsems6g0aeABbgaAFCI7sqXghxcEkOJTCkfBlGcXveKC+sXbAYRzmkAuBbAtelPP/AaVf2HQi7oAxMlqTrxaepX3pW4VXfnmZATMHZ0UWgXPMqsByCb4twdMhkGRtoSNRO9wcP/j2G+sbtRum8At0VjRZ0Nn5y/CCQ/78kbMxqLjCkWIWMI5SznI68nAnhoaGChAXZtIMi7S/zn/eLZkpVJc7OcZm6AOEfNGJH64v9VVRqsLLQdNjHpYMZCCk6/4kfh6Z9a5MS91qVys2mstMldN+bTFXf0KFHgQamqeAWyIR272GRm76FOARQD4t6CtSC4yMmNI235gAo/p/viO1494+K7vtj9wTtvp+ptrY7wSSvgmZcsHYycnJE4vTU0xKLjPi+pz+cYgC542gBBW+390f/57Bu/X8yHr2u206RUCMJWlF5/xoXffOVEnD8FqDNhaxMRcsMnjnh7yHQRTHB8MejcH1GkHki9wqtCNLuZ2WrmbJLF47EAWfeDCogoNMSFkNGKBU71LxD9nmHzva6Ll/1xi89dWWiAxTLG4B37/GP+/fbKvPCQogwWQj6lGXshIqOqvjtvTCOW63svufOVuwMMsrtP0UgrlYpVvesI58fNFhC5XgEaGhrYhvNHgI6NVxubhj3zQ/d8Zcl5J1139JGN00badIISDiToQaJ0OJMeDlBvMWATBMQqWQbgvHb66jVbs5KFYISJprGNj9qzkc0mMETFkI0I0Ezk0bQlP2BD3+npLd5I52/ezaOVhRZYLFSFYJIcnqoQrcwLqbos2XDZ0Z8mwqmbPwVx7BSqOEEvP75E9Ofmrg4E7e5BAkHVKvS0fZfPcYLDnFcoKPBecNjM0m8J0NqaZbr9RQWdSVu1MlN/PQUw1PkZew++qPDs7lBzz27EOt+kcgxU5ylhPoEONkyFUsgGTFCvcKJwkm37GM9LIwIsgQJDIENIUkGU6MYoxS+86nd68u4ndNE9IxMIXacK3FB1WaoKwoD54TD5pYXAzGunIiBQZ0Tc7PVJchiA21EBPZF9AE+KAsyfXyagjlHKHZ+zWoRPJW/Bh/Lon4445yW/x7nAG6ZAfhizCNnGTDDGoN7OravivmEAf+j8dAQ0L2zNSuZI2x473NajmfXZCjoMoocq6AAiLalSVspVUQGiFFjZTnE/FMuY8LuIzU29/7hs5RaFoDqAOmQn0TpFvWyoWk82XnbMf4YGV7YTFSJiEWjOkolUjwRwO+bvWje9WxSg3JmE/dzorudTsRt/pP2So2hV/tDhu79B9IN4sAK7qDp1yjcBmg2AXLxlvKAABkBDWMh9GNukuSwB8Ejn5+ebhVg2Kx9cni/mk3zQdAUoIHmfxhsKzYdXFOIFW61dUwWh3olH+p+A4ZPluihAa0mvHWn79+UD8+y2EyGC5EOyiddnAQCWLqTx3/OpGQN0tljNdWsXdCXr0ZLU9rTXt4O4WQeAPjz+ogdh0+g03YSiVccpRn9mMYYA9A0s9kR1D6DZ+ZmQ5IHKQoP5cxTleoeV+8RRtIigWoaZfcny0Y2fPOajgcE3IqeeAAUTFHrQ0yILGAti9KqTguENzb9YQ0eXrGgjwQ+7L1n++t1V9ZpQwBNRkmjLeYC7+tTKZdNfr/uNlx3z7d6SOXO46du9BS6MRP5bvZcsf9OuzgR49xWDUCTSuaIqwpac4DpkURwDT86Ej7FFp1v8dP7/7voc5VpdVEG9AZ832pbf9xZNIfEqqjR3E5D9lAaCOh9fgpEuKErdJcvDLX/LmqL/sSpoOr7/6Xg2bdr9wLL1bdAZzdj9IgyZCXrsXZ85IreFtXoqW4DRkWSdEn7Uavr/gaM3H3XRPTH2ns3xQAU89+JlKy9vLD+9Ecn7FPjc19ffk+59OnvP3rP37D17zy46/x/XOYXycYUi+QAAAABJRU5ErkJggg==
Zapret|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
NVIDIA App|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
AMD Software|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
Claude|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
ChatGPT|iVBORw0KGgoAAAANSUhEUgAAAIAAAACACAYAAADDPmHLAAAxRUlEQVR42u19d3Bc53Xv7/tu24JGECDRC9ErCYJF7BKLSDXLsUKY9rOe4yZl7IlbbCdv5s1IevPmTSZxYsdJPJabXOJYAt0USzYpqlESRbGBDQAJEEQnQPS69d77fe+Pe+9iG0CCAAiQ4p2xhd0Fdpf3nO+U3znndwjm4+KcPPP2s8JzDzynBT/3dy/+IJsJ4kYGVIKTAkJIJudsBSEkDoAMzgUQwvFhvjgnINDB4efAOCGkH0AnB64AqNcpOfndJz7bFnyfnnnrGfG5+5/V5+Pekbn+fW1tLa2pqdGtJ75V+7MNOvyPEtBdAK8gVIiVbQo4Y9B1Bs4YOOcA/3DLPfJOEhBCQCiFIFAQSqF6fWCMTQK4wDh/U5SkP/7jx/7qFAAOALW1tUJNTQ2zHt9WBdhfWyscNAX/xdp/j3HCcQAC/wwYNilOB9FVDbqqgjEGgOsAwEEI4ZyAkPlQvrvOFoBzcEI4CZwOIlBKIcgSBFGEz+3mBOQDxskLw5L+4k8/+vmJIEXQb48CcE6eefZZ8txzz7FPv/CCLTlO/wKF8GVJkfMZY1C9PnAODQAlBOSeoOfBSXBwAIwQiJKigAoUqtd3lTP8W7+LPP/zz3zG+8wzz9Dnnn2Wz9YtkFs99X/32xceASH/V5SlNZqqQlNV3Tji5J7QF1QZOAcBFyVJECUJqqqe55r+v/9p/+deCZfRvCqA9cZ///N/W645Hf8oitJnAQ7V79fBQU3B37tum78AAziXZFkgINBU7QXdr37rX/7H04OzUQIyG+F/879+vI7ahJ9JilLmcbkZOAchhN4Tx6KaBAZCYHM6qOr1N+qq76/++cDTp25WCW6oAFaA8c0Xf7yfyuJPqEBj/R6vTigV7t3+JaQIjOmy3SYwnU34vP7Pf/eTT9XeTHBIbkb4X3vx+acVRfkB0xkY03WA3BP+0lQDnVBBoAKF7lP/+tsHvvD8jZSA3kj4f1v7g6dsdvsPNE3nOmPsnvCXNJggMMYY0xmT7MoPvvbi80/X1NTotbW1wqwsgCX8r7/4/H5JUV5ijDGm6fcCvTsoQKQC5ZQKVPV5P/4vB54+OJ0liBDo/v37hYMHD+pf/a8fr5Pt4ltg3KnrOiczWIt719JUAkGgBJS4qKrd/w81Xzizv3a/cLDmoD6tC+Cck9LSUv6V37+QIIr4FaU0hukauyf8O9AZAJTpOqNUiNEI/dXf/+r7y0obSjnnnEyrADUHa+hzzz3HqM//HZvTUah6fHdFwEdg4uwmNPlhiglUj1e3OexFGhX/+bnnnmM1B2toVBdgmYe/rf3xI7IsvaIayB6901A9Q8gEHByMcwNH5RzcrJcEKwMN+l1+9xanOAiYJMmCpmmP/NNffvZPwa6AWPg+B/DsH39od3mE06JNKlG9fnangDzWydYZg6rr0JgOSRChiCJEQYAiSpAEERwcqqbBp2vQdB1+TYWq6xAFARIVIFAKboLvdxtYJNlkqnp9lyZG+brnn3rKY5TjCBcBYP/Bg5TU1Ohfr33+C/YYR4l3wqUTuvRNPyUEHIBPVcE4Q6zNjtzkFOSvSEVKXCKSYuOQYHdCEkRQM4FhnMOnqRjzuNA/MYre0RG0D/ahe2QAkz4vBEohi1KgCnN3VJoJVT0+3RbrLCHE8zlCyL/tr60VDgK6Vbjh3/zDj2O5j18UZClL82uckKUb+FnZqFf1Q6AUq5JSUJWVj7L0LCxzxNzSew5OjKGhtxNn2lvQOdwPDsAmSneNReAcTJRFovvVzmGFVJilZCLWck5rCNG5igOK05Htm3Qv6dNPCYFf18A4R1laNrYXlqM4JRPBCAXjzPT2ZqNFZIoEcB7ooqCEICk2HjtiK7CtoBwNPR146/IFtPT3QKQCJEEAu8OVgBBQ3afqSowjO9HjOQDgR7WcU6H22WcBgPqTY79PqZjGmMaBpef7iXny3X4fUuKX4ePrtuORyvVIjo0HIQgIKBDtzxD1k7Dfmyq6c1BCsTIuARtXFWGZMwZdI4MY93ggiyL4nZ8OcUoFovvVlAfL1v70S/ffzykhhE+WpFVTKqxXfT4sxbSPmL7eq/qxJb8UX9n1OFZn5oJzHhA8DRam6esZZ1HNd7TXjKyABl4HgPtWFePLuz6C1Zm5cPt9gSzijk4L/T5QQVg/WZJWTQjhFAAoFR5THA7COfSlaPJ1xsDAUbNuGz6xYQecig3MKEUHgrvAKeYcxPw7SmiQUvCQ9wx+zUoXg1+3nk90xuLz2/bioYp18GuaaSVI4D0oCU0rQ55bklVD6IrTQQDyGACQZ555hk6WZbwnK7ZNqs+7pIAfAgKdGWnak5t2ojw9xxB8UCBoCT74scvnNSL70SEMTo5jwuOGqmtGaihJiLc5kBwXj8xlychITIJoVrY55wAJPeXBz717pR6/PXPMsCCmUgqEBlkOBp0b4IlABYgCNRWCLiGsgeuSYhNUr/d9Z2P3NnGyLD2bc1Rqqoql5PuJeUMJpfirLXtQkpoJnTMIYV8xWPjNfddwuv0Kmq93Y8zjhl/Xgk670YjMwaEzBkoIFFFCUmw8KtKzUZ2dj5T4xMDJt6zAlJVg2FZQDkoo6jpakJawHPF2BxyKDZIgAgBUXYPb58OIexKDk2O4PjaCSa8Hbs0HWRAhiaL571pMRSBUU1Uw8NXe4pws8s3f/PTjhOBFpjG+lBwcAeDXNTy5aReqs/OhMwaB0qiC7xjqw+GGOlzu7Yaqa5BFEQKhMHAsHhK8kcD/G/GDputQdR0xig1rc/Kxp6QKy5wx03ZnzqYg6vb70DU8gJb+HtT3dKJndAicc9gkeXFxBg5OBUo0VT8gbPrYo59UHPZtmqYyskQsACUEHtWPveXV2FFYAcZ5VOFzcByur8NLp95B79gwZEGELIomvGuInkdJAYOfFwQBsihC5xytA724cK0diigjJX4ZKKUhJ4IQEvhsFgQx8+D3DcpGJEFEUkwcClem475VRchalgS/rqF/fAwq0yEJi+NtOeFMsdmprmtNIhVIAWd8yRx9Sgi8qoqClenYV1Ydceqsx26/D78+8TbqOq/CISuwS3JEMDebnmuBUiiihL7xUZxou4zStEzE2Z3TglCUECDCGpCQykkwiCRSARUZuajIyEXT9W4cbqjDlb4eKKIISulttQbEuo9AgcgZz9J1DbMzbgvp9zkUUcITa7dAoNTwx2HCd/m8+Ml7r6H5ejdiFDs4Z7fsVykh0DmHy+vFirh4PFG9FZvyimelPBHVtaCBiOC7asUWRSkZKFiZjqNNF3Go4Qx8qgpFFG9bbMBBiK5rAJAlciCZM27OqJFFz/fdfh/2lKxB+rLlIcGYZWo1Xccvj7+J5j5D+Dpnc4KT3X4/HLKCB8uq8EDxasTa7IHTG4kgcphJwU2VlxlngepjeHpJCcEDxZXIX5GKX514Gz2jQ7BLioliLvw8ImccHEgWCSFxsw1uFur064xhmT0GO4oqIwXAjRv48vkTuHitHbE2O3TGbrE3APBpKgCCqqxV2FtWjfRly0OEQ8JO+hTKaDzn1zUMTIxhzO0y3wuQRQlxNgeWx8TCISuB9NCCnqMpQmZiMr70wKP4zw/eRGNPJxyysuCWIBDLgMeJ5pTuos/qUULhUX3Ykl+KBIcz9PSbN6+xtxNHmy/CKdtuSfiUUKi6BlXXkJuUgn3l1ShNywrK98OAJfN567kJrweXervQ0t+DjqF+jLgnoOkscGopoRAFATZRQmpCIvKTU1Gano30hOWAedODcQZqBpOxNjs+u/VB/Pz913Gxu/22KIGZEysiB19UzMoq6fp1DQKlWJdTEBG1E0KgahpePX/KOMNkdsPF1o12+b1IionDzuJKbMkvC9T/EcUCBiwBIeifGMN7zfU4392KYbcL4NwoMVMKgVKIFnZmBqEuvxeXe7vQcK0DRy6dQ+GKdGwvKkfhyvQInIGaiqGIEj69eTd+9M4hNPddCwS1C2hwwQmIuJgNHBpj8Kh+iFSAXZZRkZ6DjMSkEDNpnf66TqNMO5vTYQnVo/qhiBIeKK7EruI1SHA4QwURJcugZjzy1uULONbSiHGvG4oowhHI4acQhvAIXiAUgiSAgIBxhgvdbWjs7UBVVj4eXb0ByxwxEWCTpQT/c9MufO+NlzE0OQFJFBc8OxAX48Srug5V15Bgd2Jtdh5KU7OQvyItEIBFO73HW5umTuxNVg59mgbOGcrSsrGvvBrZy1eECD68jhCsNKfamvFa41n0jg3BJspwyrabzjamys3G79plGRzAybbLaB24jgMbtqMoJSNCCRjniLM78IkN9+P7b78aqGvwu0EBpsywD8mx8di0qhjrcwtnbODgMMDJgYkx9I4OQRRufCIoodCYDp/qR1ZiMvaWVWN1Zm4Irk+nMfcA0NLfg8P1Z9B0/RoEgcIpW2nmrUfnltI4ZTtGPZP44Tt/xoH1O7A+tzDCHTDOkLciFTuLK/Hn+jNwysqCWgHxdgnfp6mQBBEPlq7F/cUViLM5QnLpaCkVZxyEErT098Dt98Eh26YVRLCfT7DH4KHyddheWD5Vx5/Bz1NCMDg5jiONdTjVfgWargdO7XymZTpnkAQRjDH86sRboJSgOrsg1BLAcAe7S6pwobsd/eOjC+oKxNshfJffh9ykFDxRvRk5y1cGbr7hfqcPQaew/v4ZzSAx0UNRoNiaX4rdpVVIiomb0c9bEb9PU/FOcz2ONl3EmMcFuyRDkm7cAUTMSHS2YuGcg1IKEcCLJ48i0RmL3KSUQNpruQJFkrC7dA1+efxNSHeqCyAwAqmt+aX4i7WboYhS9Dp+oHuZRM1XBybGIFIB0W43MYWYvyIND1euQ15y6vR+HhzgU4p1rqsVh+vPoGtkEIooBSzMTKfN6k/QmG6kfSaMy29BCfyaihdPvoOv7H7csDh8CmDiAKqy8vB200VcGxmELEjgCxANLKgCeDU/HqncgH3l1RG+NtL/ksj0D4Bf0zDsmjBAlTDBEELgU1WUpGbi89v2QjR79whm8PMEaB/sw+GGM2js6QQhNOBnZzL3BmTM4PariLXZEGd3YtLrwZjHBVmUIJqw9WyUwCbK6B4ZxBuXzuGx1RuDZheM7ytSARtyC/GboX4QcWF4tcSFSvO8qh8fWbMRu0uqogZfwSfU7fcZwWFMXCDwsy6NGX3+hESPhgVKsatkNURBiCgZh3/OqNuF1y+dxQetTfBraqAsO5PgglNJmyhjV8lqbC0oQ7zdAZfPhw9aL+Pd5nqMe92wS/IU4HNTwSGDXZLxwdXL2JxXiuUxsYE01LoDazJW4UjDWXhUf4RSL0kFsAT6YNla7C6pmvHUa7qOE21N+NPFU7gvrwSPVW6IqP7NJBzGGBRJwnLT30eYe5CAyX7vSgPevHweQ64J2CX5hkBLaCrJUZGei73la5GVmBz4nQSHiH3l1ajKysORhjqc6WwBYww2Sb6pdnKrCjnmceH9q414bPXGsD5IjniHE3nJqWbVc/7BIXHeha/6sSYzD4+u3hDw9xH+jxBcHejFH+qOo3N4wACD5qDd0eoY1hlq6OnEofozaB+8DkkU4TSBJDajn59KJbMTV2BfeTUqMnIiWsQsIa+MS8CnNu3E+tzCQJlXFATIgnjDLIJzDlmUcK6rFQ+WVUER5QhQKn9lGuo6W5Z2EEhMgCc5Jg4167eZAuARRRVCCN5uuoA/nj8JTdfhVBRoTJ+38Mb6jL7xUbxy4SQudrcD4HDICjjHDQQ/lUomOmLwSOV6bCsoM8fKIlNJEhSoggBFKRkoSsnA8auX8XrjWfSNj8ImyxDM953OCoiCgKHJCbT09aIsPTsiLspangybJEPn89+3Ma8WQGcMj6+5D7E2e4TptwTz3+c+wJHGs7BJMmySBJ3Pb7Mk4xwCITjbeRXvtzRiRWw89Buc+GA/LwsitheUYXdpFRKdsRGpZAC3CPo7Elbm3ZRXjIr0bLxpwshuvw92efo2MAICVddwdfA6ytKzI7qTV8YmwKkoGPd4ImKcJaEAlFB4/D5UZuRideaqCOFbj1+9eAqvNdTBodiMWaUo8cGtsiFEO832G/hiS4h+XYPOGIpTMrGvvBqrklMiAshgC0CmSSuDy7wxNjs+smYjqrPzcbjhDC50twEAFFEKqSNY7yNSip7RoYhYBgAUScIyZyxG3W6Iswgyb5sCMM4giSL2lFdFPZGUEJxsa8ahi2fgUGyz+geQOVqDm/Hz6QmJeLCsGtXZ+VEh42AL0DU8iPdaGrA6MxelqVkAQSDWIWEVTnCO9GXL8dmtD6KhpwOH6uvQNnjd6BAOGzcTqOEGNHNaORwOj7c5wZgOgvmdUBLnK+pfm52P7MQVIfVz68b1T4zi93XvQxZFLPZ8lYXguf1exNrt2FNahR1FFaa1CD3RwRZg3OPGG5fO4XjrJbh8Ppxqa0ZV1irsKV2LlPhlke3kZmuYhTqWpWWjOCUT715pwFtN5zE8OQGbJAfKwUY3lBd+XYMoCFMNMeYPdkkGW4pBoJXKbMwtimilspoPXz77AVw+D+wzYPnz7AGmLUF7VRWUEmzILcKDZVVYGbcsAijiYUHh+y2NeOPSOQxMjsMuyUaMwxhOtjXjUm8XthWUYUdRJRyyEtE+HqxMAqW4v6gCazJX4Y1LZ3G8tQke1Q+7JIOaJWa/ppnvE9oTJQh0QZAgca5dBZquISV+GQrMZofwOn79tXZcvNYOu3yb+t1m7ATSUbAyDXvL1qIoJSOoJhEKGVs/Xe7twqGGM7ja3wtJEOE0FdjqRnLICvyahlcvnkZdZyv2llVhXU7hVGaA6PFBgsOJJ6q3ojqnAIfrz6CxpysQH0wX5Bnvt8SAIEIofJoPxSmZkAQBBmspDTmZ715pWLR+I8O8Ai6/Fyti47GntAqb8kpCArhomcrAxBh+V3cMl3q6QCiFQ7aZlDMsanzjlG0YnBzDL46/iRNtzdhbthb5K9Kiwt/UBHjAgZzlK/H0jodxvqsVr1w4iQmv13CTUaIfn6YtSM+uONecWxIE5CalhJh/bjaZ94wOoXXgOmSzCHS7B+Ldqg+xNgd2Fa/BrpLViLM7Isx9tEsWRSxzxMAmyfCofnCBz+h+uFnmlQWg6Xo3Wgd6sT6nMHpV0gKpyFRVcnXmKhSuTEd9T2fAApCwFHXS58FCMPaIc61v2yUlAI9aX3CqibMLHtUfQN9wmykxKjNy8ZfVW5GxLCkyrQvy0wH83Xwcb3eiZv12bM4vxeGGM7jY3T7FGMIRtSpn4QMWxHyspRH11zqwo6gC2wvLjfQvDEwKjg/ssoL1Yf2QgXqIrmPENWF0RPElogBGv5uOBIczcLJIkGsAgI7BvgUpYMx0WSfovrxi7CldazaQTtX/oyJ6QdE6CRJoxrIkfG7rXjT0dOC1hrNoHTBiAWkGiNdSdIdsg0f14+VzH+Bsx1XsLV+L1Zmrpu0ODu9ADlbMMY8L4x73lPtYEgpADOQvKSYuInAhAFRdR+/YiFHHX4QhyOCOIxIln782OoRD9afBOfBQeTXSw6xE8BxgWVo2SlKzcOxKI964fA6DZjZAZ4B4GWcQCIFTVtAzNoyfvncEpWlZ2FtejZyw3kREmSIKxgCujQ4ZKKUozfu9nJMLYMxAvEIGNgPjWx64fd5Ac8OCE6NGeSa4w8Yy/ZNeL95qOh+AaAGgpe8aNuWXYmfQZBCLgmdsKyxDZWYO3rh0HsevXjJKxDNM+vJAsUc0C1MduNLfg/tWFWN3yWokmP2Q0yGiU9lINzTGoGAJWQCYX8ZmYdxhcavL54POGShZvEmjcETvg6uXcKTxHPomRmGTJKN+D0DjHEcaz+J8Vxt2l67BplXFIdF6sCLE25342NrNqM7Jx+H6M2i41gFCKBSzb49Pm8JNxQdvN13AxWtteKBoNbYXlhkEElGns4zHSTFxIDeNeNxmIEiYhk1O47ppHslijcAHbqgxjXsGV/p6IQpCREmYAHDKNoy6J/HrE0dxqq0Z+8rXoSgl3QSGDFMcHENkJ67AU9sfwoXuNhyqr0PncD8UUYJIhRvGB07ZhkmPB7858x7OdV7FR6s2ISdpZYQlsCzqzpLV6B0bxvHWy/MeUIvzUX2L+sZECLRR3dzkEZn3fsT+8VG81nAWdZ0t0JkOR6DTl0f12aJgUMK1DlzH80f/hKqsPDxYthYr4xIipn+toLEyIxfFqZl4t7kBR5suYNg9eXPxARXgFAS0DfbhP956BY+vuQ9bC8qmJaH4WPUWdA4PzHuXMJ0bBa3R9xdNfA5FgUAobn/2Z3zg+a5WfPu13+FkexNESqHcBH+AxTqmSEaP36n2Znz78G9xrqs1ws9b0DLjHLIgYlfJanx1z0exraAMjHN4VH9IahnNQjHOYZOMwO6lU+/g1QunQlDE4IERuyTjY2s3W75t/sCyuYRdlFJMej2BrCA4t41R7IHKH5mH0zwb0w8AnUMDGPe44FRss2b7tHy5U7FhwutG19BABNOY9TicUezj67fjSw88iuKUTHhVP1RdMziKZrCglFLYZQV/rj+NP9efDgg9vFGlKCUD1dn589ofSOeWcxMMuybAWKiv5zAQwtT4RGi6PqfRc8652YI9uxFWSRQhkLkxfBrNJQIkUZwBC+EhEC/nHKuSU/DFBx7BpzfvRnJsPFx+r8EeNp01MC2TQ1bw6oWTeKe5floXsrN4Deyy0R20uArADVbNEdckJnzukBjVOm05SSvA5hi5Wk2fLr8varrEOY9KEhFMET/XYDLYelg/eVQ/JryeEAtgkUEYv89RnZ2Pr+35CzxSuQGKJMHt982sxGar+B/Pn0DX8GAAsQyeIk5LSERFxir45skKzMkFCESAW/Whe2Qw6oBlSWrmrMaceZSQUBYlfPH+R/Bo5XpIogi33x/R929YoNsHMQPAqHsS//r6y3j3SkMAwbOUxVqeavnuh8qr8dVdj2NDbhFUpk/rwq3Suk9T8ccLJyLclvVoY06hMQOx2C6AEAK/puHqwPUI08g5R2rCcqxKToFfU2c0f5IgonOo3+TViWx5cio2PFyxHl/Z9TjW5eRD1XX4NKOuv1jMJgIx2rlfOnUU33vjv3GptytgAZgZQ1hpI+McK+IS8OSmnXhi7RboXJ82rrGU5nJvF+p7OkKCQuse5q1IRVr8cqiaNuf4is7tMBhVsKbr3QHyxfDEbmtB2YyG2JqLb+rrxntXGgKRMwsCVaybmBK/DJ/evBtP73gYuUkpcPv9RoyxOEuZIAoCHLKCtsHr+OHRP+Pn77+O3rHhkHiFBJlvzjm2FpShaGU6fJo6o/ISAO9daYi4d1ZjSVFKBlRdm3OFkM71JkiigF6z7BucY1uaW56WjeLUzBkjVw4j2Ppt3TH84vgb6BsfDdzE4FEvKzovTs3Al3d9BAfWb0e83XnLRFHzkXIyxs2NJAJOt1/B917/b/zp4im4fN4ohNfG989avsIU3vRWQBYltA5cR+/oUOBvg6+8FSnG5PMcg0E6dx9Coeo6TrY1Rd0VTwjBY5UboYgSdMZmmAQGJCrgVFsz/vX1P+DP9afh8fsiOoxIUBfP1oIyfHX34wFM/Xa6A0pDu5652SGk6hpevXAK33/rlQB5VHSm0psjy7zU2xU1vkpPSIJDUkx3sogKwLgxnnWhuw3Xx0ZCcljr58zEJDy2eqMBGs0gJOsm+jTjJn7nyB9wuv1KiEUJbzqNsdkDmH605VHztXEsWgwwHd+AQ1Yw5JqAX1XneLgI2of6QwRPAtVOOxKcMQbsPAfFp/MVELn9Phy5dHbaaZvtheV4pHKDkQrNgJBZgx1O2YaByTH84vgb+I+3XsHV/t6Q+CCkvSrKpWoadBM/mBNVPTfobGbjFq3J3rniH6IgoHds2IxzSJgFoljujIXOFtkFBEeudR0tuHy9OwLEsPz3Q+Xr8HDFOnj8PrAoQWPoTTQCTLsko+l6N77/9it48eRRDE2OR+Te0VDDzOXJiHM44fJ5o9bab6aD2OXzItbmQKbV8XQLiORc4itCCNw+LybNeMJyA9Z/Y2x2sDnS/NL57MEDB35f9z48qi8ExAh2Bw9XrMeBDTsCrB50BlNtYfNGcYXivZZGfOfIy3i98VwgteRRMHoAWJO5Ct/Y+zEz92YB4GTGyNtiDVFVaIxhfU4BvrH3CazJXDXPMQafRdONMasY7a+NNrO5VVzpfEbEsiji2ugQfnfm/RmHL7fkl+JLOx/DquQUuPw+01TTmyBZssGj+vCHc8fx3SMv43xXW8iAZvi41YrYBHzqvgfw1/c/jLwVqXD7/VD16G6BEgpN1+H2+7EqOQVP73gIT27ahZVxCYs2y2JgImxaUsz5QALndTiUcQ6nrOCD1stIiV+GXSVrIsqblmXIWb4Cf7PrI4G5/Vtrs3oNpWlZUSngAoASAYpWpqNoZTo+uHoZRy6ZU7uSFFg+oZsTwSti47G7tAqbVhVPpV4ciwY2GcUmYdpZgfnoCxAXZDUVOIZcEzfkqqWEYHthOVZn5OKNy7feZtVitlntKolCAhn08315xSjPyMFbl0NbwhySjD2lVdhZXIlYmyPqpBBZnF1/EAQjII7WOeFRfaZy8qWjAMakq4Bic/JmupsX3KgZ7zDarNbl5OPQLbZZvdV0AReutWNnUSW2FpQFTk1E2qjY8NjqjVibnT9jU2hw6zhZxJY2p2JDjGILTQWtWQGvd85uYN4VgDFjVsC6oSSK2YqcpDVMbVZIm9UZdA4PzKrNasLjxm/OvIfTHS14sKwKFek5IY2qIVO7Ccvxua17o1LHBbeOcwCTXk8UFlOy4IMtmq4jNT7RHBYNzXh0xjE8D7MCdN63fHGOeLsD8dasQJiGBkO84WCLddorM3Lx1T0fxV9UbYZDVgJR8EzazjiDSA1svmu4Hz9+5zB+9O5hdA4PTM/qEdZ/Hww9E7N1/Huvv4zjVy8FCDBu6/IMcGSbvIqBFNB8fdzrwojbZXRdLRUXYKQtOpY5YwKr2BA24VLXdRXladkGZcsMkzJWm9WarFwcaTiHU+1N8Gn6jKQP1kIHa/lzfXc7WvquoSorD/vK1yHB4YyYAkKU1vFxjxtvXj6PE61N6JsYQUlq5m13ATrncEgKSs3PDp9i6hoegMdvbCPjSyoG4BxOJWxWwFoIwRl+d+YYXmuowyMV61GVlTftpIylCMudcTiwYTs25BbgUH0dLl/vMjZ8CxI4n77dhJh4vVdVMep2wa+rM/YQTrWON+FIYx36xkfhVGxwSAoWa2lWaWoWUhMSQ8fNzd9pHeiFqmsm48gSUwBFlKKOafg1DSIVMDAxhp8dO4ITrU3YW16N3KSVN5ykXZWcii8+8AhOd1zBaw116BkdNuMDGoY6Bi2FSE7BQ2XrUJKWGRF8ho9iNfddw+H6M2ju64EkCHAqtpCdxItxbS0om5aM61Jvtxkks6VHFDmdr9YZC5h3SigaezvRMtCDjbnGpMyycFKmsElaQgjWZRegLC0bR5su4p0r9ZjwGASNlFLojBlLIZxx2FmyGlsKSk0fGRq2BY9/DUyM4XBDHeo6wlvHI5dU3rbNKX4vKjJyUZaWFXW0rbnvGvrGRiBLcx8VExcqeo0WMUuiEHSqWCCFO9p8MTAps62wzOQFnmGSVpIDBI2vNdThbOdV+Pw+OGUbdhavxq7i1YiPggcETwp5VT+ONtfjneaLGDeVSFzkNfEEBBrT4VTseLzqvkBsQsIU+ETrZXMh1dxnheafKRSAx5wVsL6x9cUVwSBk9vj9IEGm2ynbMOnz4rd1x3CmowX7yqtRnp4dMoARTsBkETQ+uWkn1ucU4GxXK7bklwZG1UMZvkIRvbqOqzjccAbXRodCSKJxm8irZnpTv6rh4+u3Y0VsQlQwq2OoHw09nYE5hyWFBBqzAgLGPK6IvBVmC9XymFj0j48YjCLBKRwRIMkCukcG8aN3D6EiPQf7yqsjZvujETQWp2ai2IyWp2f4AtoGr+NwfR0u9XaCEhq0BYTN2p3N+wIfs/L3cOV6bAhbJBF8HWk8C1XT5o1yR5zvAJASghHXBHzqFBlzsCDSEpab7J3TpXCiOdnThit917A5vzQ6RBuWGoWTNwZbgBHXBF6/dB4nWi/Dr2tBJNHsBiVhIxqPetLI/G5S8Zj8yg9XrI/gCbD+Lee6WnGxux02WZ43vqX5dwGUwuXzoW9iDNmJyRGanJeUMkW9OkNa5jCHH4yp3VbsKlmDzXklUU06CSN2sBA9jel4t9mkZXNN3iRJdPBeQWBTXgmqslbNuzUghEAgBC6/H6Ig4InqLXigqDLqqlxKCCa8brx87oOlyRSKkO4ggzewc6gf2YnJgRTQunn5K1ORFBOLYdeksWxhhsri1NSuCy+efAen269gb3m1UWcII2gM75mrv9aOQ/V1aB/qgyxOMXzdiCtYZTr8qoacpJXYV2bGIuFMInOs+hNugGIunw9Zy5Px0apNyEtOjRR+0DKNl069i8HJcTjmeZ2cuFBeraWvB9sKyiK0WRFlrM5chcP1ZyDdBGvodFO7e8vWBjj+ggXfNTyAww11qO9uB8zSsUESzW5qodVyZyweWG0UlALZSJR4Zi7pl8YZkmPj8FDFOmxcVWzWOqJPPVFC8MfzJ3C+q3VBFkrOfzHILNVeHejFmNuF+CD41bo255Xig6uXjeGOm2AQsXy8IkkA5zjV1ozLvV3YVlCOTXklcCoKxtxuvNfSgPevXoLX7w8QV9w0SbQo4f6iCuwqWRPYZBZtm4nVszg4OQ6fqhqFmqifYZj4aJ9nla4tYskIYu0gYorXG8/iSONZM+jjd8bGENFcgnCuuxU7CitCAjTOOZbHxOK+vGIcqj+D2FksgJ6KD4zO4T9dPIVjLY1wKjaMe92Y9HqgSBLs8s0tg/BrGhhnKEvLwt6yauSEIZLhQuHcGN3SdB1vXDoHnbEQXt/gqSiRUghRXgOA5Nj4aT8nOGs5VH8Gf7p4as5w721XAOtGnWxrxpb8UghUCOkL4ODYVbIG9dc60Dc+MmvyI+sUOmQFHtUPl98LgdCAibxZkuiMZUnYV14d6Pm70V5BQgwM/tULp3F1oAdKNCSOGO4mMSY2kNGQaIocdU8xAyXGbODv697HsZZG2CVlQZZFLawCwJhs6RoewNnOq1ifUzgVsJkm3yErOLBhO77/1quBXT+zDbAsHylQMdBAOjNrqEESHW93YG/ZWuworDCEeBN7BYdcE3i98SxOtjVD0/Xowg9C85JjEwLWgEzjCoIti6FgFO1DffjdmWNoHey7LfyK4kIPUB5pPIfK9NzAGFNw3T03KQUHNuzAL4+/YVbv6C2ZOn4DP09MPy9SAZvyivFg6VokhZnh6fYK+nUN7zY34O2mCxgx6V9sknRDF5NtIpLRFMBSXhK0kn7c48bbTRfwbksD/Kp228g1xYWcm5NFET2jQzhy6Swerdxg4tehq9Ors/PBOMOLJ48a5U1BmpdZP2ISVvp1FZrOUJSSjr3l1SgI4/Cdaa9geGfSzaSSOmdwyErgcwgl08YgADDsmsTp9mYcv3oZg5NjgU0qt6smIS708KRdkvHW5QsoSc1EXnJqlF25HOtzChFnc+DFk+9gcHIUdtkW0TU0W8HrTIdX9SAlLhF7Stdi46rCqPX/aMFXx1A/DjdM9SbezF7B4BW5GUkpAQsTraNwwutBS38PGns7camnC6MeF2RBvKkY5s5SAKvbhun49Ym38eVdjyPO7ggxi5ZvLkrJwFd2fwSvXDiJuo6rAT9LrZanGbZzWuid1XXk0/2IsznwQPFq3F9UAafZVDnTCjtrr+Cbl8/huJmi3sxewWgl7815xQHlDqd+ffHkUVy81gG33weN6aZlUaZlL7ujFSDgCgQR/RPGnN8Xtu8LpDXBUC7nHAmOGHzqvp3YkFuEd5rr0dx3DS6fsShJFIQpsqWwGoDONPjN+blEZwy2ZOZia0E5VsyQbgX7eZ0xHGtpwJuXLwTmE+yzRNys05+9fAWqsvKjLpPqHhnCibZmCIRAFkUoEG/7iY+k8wNZ8E+3avhN17vxi+Nv4NObd5s79UILO5YPLlyZjsKV6egZHUJDTyda+nvQOzoMr6ZC0/WAKRYIhSBQLI9dhuzlSchbkYbS1KwQulcSNd2a+txGc69g2+D1kKUQsxWK9euPVG4wdydEBn+n2pugMwabrEDnbLG35wQsgH+KUnvhep2ZyYJ1oasNP3n3MJ68b6cx3DgDj35awnKkJSzHntIquP0+DE1OYMLrhl/TArNxcQ4HkmPjIQvitH1+iNIJ1DM6hEP1deY2r+C9guyWGMonvB7sKa1CSWpmVCr6UbcLdR1XoYjiom1OmUYB+AQhJIlNw1C5EErQ2NuF/3jrFXxi4/0RDRyRZV6DjcwhK3AkKjeEi6ONnvMgqhaDLPoCjrU0wOWb2ud3q2ZYIAZXYkV6Dh6Jsi2Vm00ybzddwKjHtTi7E2ZWADJAKMkFIbdlAopxDocko3dsBP/+5h+xr7wa9xdVRjZwhJE8WGANnyalmmmCJ7iV6rWGsyZZtDynXbxWtjHp86AwJQNPbtoJyaTGD+897B4ZxPstl4yW9iUkfAAQOXiXIAgbdFW7bd/MKhgxzvD7uuO42N2OvWXVKE7NCFGEYCDHCv7ILaCSE14PfvbeEVy63g2nrCBGsQUaVDGHJg6Xz4O1WXn45Mb7YTdTxeCuY2JmBb+tO2ZmFdKSOv0AIGx+4vEqSZG3aqrKCW5vGyyFEQ0PTI6jrqMFHWbtPtEZG2DYIGFsmtYQOA8iceRBmUQ0ynXRpHO5Pj6KCa8blFKjUjcb0oigmMKrqRCpgH3l67B//TajwWWaRo4/XzyNk21NNyxQYRH2J3Jwv7Cl5rGVnPEnwNiikO5ZdGsCobg+NoxzXa2ov9aBYfcEODgcsg2SIE6Z+Wn+h2mUwIKYMxKTsDozFzpj6BsfgctnTAZTSgM4vFH5nXpP63nAYCP1qmpgg8gnN96P6pyCQDNKyMp7xkApxZmOFvzu7PvGriEsrctSAPKN3/0sj6vqBSoIDh5O+otFWPMGQNU1+DVj6iXWZsfKuGVIjo1DgiMGTsVQCHAOVdfg8vsw7nHj2uggqrMLsCW/FMysqkVF+gBcHxvB6Y4raLjWgYGJMfg0NcC/Z4FKVkZguat4mwNFKZlYl1OAgpVp0+L8ujlP0NjTiReOvRYo9CxFBWCcTZBn+DPUdTDzuKQoG1SfVweIsBS+nEHEbHTsajqDznQwcAiEBtBBzrlBUEkJKDFO8hPVW7CtoDwquUP4cxrT0T0yhK7hAQyMj2HM64JPVaHqGmRRRKzNgaSYOKQvS0Ju0spAA0c04fMgdtCL19rxy+NvQtd1sxS+1MQfpAAA8I2Xfvz/bLHO/+WZcGmELDw6eCst02E7u0Nes1AYxjn8moYHy6rwSOWGaeHfYGFNu20kiiEM7zuMZl3evdKAP5w9HmiMWWpBX7gCCACw9ROPunSNfQ6MU5DFcwE3ZO0OO0s8SJjcBJJESnH5ejd6RoeRnbQSzqC2q5Au4jCsgYdw8UW+hrB4IzhToYRg0ufF7+uO4VDDGUiCcMul7dseBIJzklbf2hvHPI/JNiWV6RoDFmEobh4vWZTQPTqIC11tsEkSMhOTg3B5FsG2MR1vYUigGUZDH/za+a42/OcHb6KhpxN2WZmXka3bFgTWci7UEKJ//aUffsnudP671+3WyRKIA+YjoFR1HRrTkb8iFTsKK1GRkRPRfzflSiJLt6HgEw8JLDkHmq534WhzPRp7OkEpCdQ37oQrEANw04t+5fcvJIiqVi+KUpqmaZzMM3vI4gWTRt4ODqNSl52H8rRsJMXG35KvG3FPorGnE3UdLWgd7IPO9BlJrZa8AgDA/tpa4WBNjf63tT/8ps0Z84/eCZdO6J1vBcJ78PyaQQAZo9iQYUb2qfGJSI5NQILDCUWUQpBIv65hzOPCwMQYro+NoG2oD11DAwaYRCgUSbrlxpUlpQCccwIA3/rJT2J4HOoEWcrTfH5OCKG4iy7LIuiMQWU6NF2HKAgBIipFFAOgk1/XDIXRdfg0g3BCpAJEQQhMNPE7UPDhCkDNB7zmYA39p89/foLr/O8opYRQynCXXVbnMCEEiighRrFDMVfb+zQVYx43BibH0D8xijG3C15VhW4CQTGK3exQIjdcP3dHKULwg/21+4WDNQf1r//6h7+2x8Uc8E66lxwucDswB0xTebzbrGHAAlhXaUMp55wTMP43fo+nTVIkEeD6h0UBeEjR6cNxhQR6R48e5QDoP3z5G67NH3vsNCj9JEBEzhjIYhHm3rsWFgeI9mIgK/j1809KDvsvdFXVmc7oPSW4y12AdR2sqdFra2uFf/7E07/0ebxfk2RZIJRyDrB7t+7uuqZN82pMJfjOgae+63d7vibKMqWU0g9TTPChVoBgJfj2gae+6/d5PkMI9YmyLHDG7inBh0EBLCXYX1sr/EvNUz/z+/17uM6u2mJiBIDrnN9zCXe9Algxwf7aWuG7n3jq3cmRye0+j+clyWYXJFminHGd3y2oyIcxGJzNL1vZAQB86+BPaohA/4+kKEV+rx+6rurghBACeu+23mG1gFnCqcSCj//u+efjWaLwJRDyRdlmT9c1DZrPBw6igYAacz64lzreTQpgXbW1tUKNaQ2+/qvnk0RJ/BSn5NOE0jWyTYHmV6FrGpiucxAwcEJgmoh7SnEXKIBpDsj+gwep5RaeeeYZ0V2Ru40x9VEC7CKEFlBBcIiyBKbrYDoDY8wopNwLG+4CBQhyC8++/azw3APPBXasPvX881JColLImLYZhJSBs0KAZIEgGeBxAJGBe/HCYivA/wctyno4ijpMOgAAAABJRU5ErkJggg==
VS Code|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
Python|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
Git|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
GitHub Desktop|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
Node.js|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
'@
$embedded = @{}
foreach ($line in ($iconBlock -split "`n")) {
    $pair = $line.Trim() -split '\|', 2
    if ($pair.Count -eq 2) { $embedded[$pair[0]] = $pair[1] }
}

$oldStyle = 'Steam', 'Discord', 'Cursor', 'Ollama', 'LM Studio', 'Android Studio'
$iconUrls = @{ 'WinRAR' = 'https://i.postimg.cc/mrqHDZxJ/winrar.png' }
$oldDir = Join-Path (Split-Path -Parent $env:self) 'icons'

function Update-Icon($it) {
    $on = $it.Check -and ($it.Check.IsChecked -or $it.Check.IsMouseOver)
    if ($it.Color) {
        if ($on) { $it.Image.OpacityMask = $null; $it.Image.Source = $it.Color }
        else { $it.Image.Source = $it.Gray; $it.Image.OpacityMask = $it.Mask }
    }
    if ($on -and $tileColors.ContainsKey($it.Name)) {
        $it.Tile.Background = Brush $tileColors[$it.Name]
        $it.Tile.Child.Foreground = Brush '#FFFFFF'
    } else {
        $it.Tile.Background = Brush $pal.hover
        $it.Tile.Child.Foreground = Brush $pal.text
    }
}

function Connect-Check($it, $box) {
    $it | Add-Member -NotePropertyName Check -NotePropertyValue $box
    $box.Tag = $it
    $refresh = { Update-Icon $this.Tag }
    $box.Add_MouseEnter($refresh)
    $box.Add_MouseLeave($refresh)
    $box.Add_Checked($refresh)
    $box.Add_Unchecked($refresh)
    $box.Add_Click({ Update-Counter })
}

function Set-Icon($it, [byte[]]$bytes) {
    try {
        $bmp = New-Object Windows.Media.Imaging.BitmapImage
        $stream = New-Object IO.MemoryStream(, $bytes)
        $bmp.BeginInit()
        $bmp.CacheOption = 'OnLoad'
        $bmp.StreamSource = $stream
        $bmp.EndInit()
        $stream.Close()
        $it.Color = $bmp
        $it.Gray = New-Object Windows.Media.Imaging.FormatConvertedBitmap($bmp, [Windows.Media.PixelFormats]::Gray8, $null, 0)
        $it.Mask = New-Object Windows.Media.ImageBrush $bmp
        $it.Tile.Visibility = 'Hidden'
        Update-Icon $it
    } catch {
        Add-Content -Path $log -Value ('иконка {0}: {1}' -f $it.Name, $_)
    }
}

function New-IconContent($it) {
    $row = New-Object Windows.Controls.StackPanel
    $row.Orientation = 'Horizontal'

    $holder = New-Object Windows.Controls.Grid
    $holder.Width = 40
    $holder.Height = 40
    $holder.Margin = '0,0,14,0'
    $holder.VerticalAlignment = 'Center'

    $tile = New-Object Windows.Controls.Border
    $tile.CornerRadius = 8
    $tile.Background = Brush $pal.hover
    $tile.BorderBrush = Brush $pal.lineHover
    $tile.BorderThickness = 1
    $letter = New-Object Windows.Controls.TextBlock
    $letter.Text = $it.Name.Substring(0, 1)
    $letter.Foreground = Brush $pal.text
    $letter.FontSize = 20
    $letter.FontWeight = 'Bold'
    $letter.HorizontalAlignment = 'Center'
    $letter.VerticalAlignment = 'Center'
    $tile.Child = $letter

    $img = New-Object Windows.Controls.Image
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($img, 'HighQuality')

    $img.Clip = New-Object Windows.Media.RectangleGeometry((New-Object Windows.Rect(0, 0, 40, 40)), 8, 8)
    $img.Width = 40
    $img.Height = 40

    [void]$holder.Children.Add($tile)
    [void]$holder.Children.Add($img)

    $label = New-Object Windows.Controls.TextBlock
    $label.Text = $it.Name
    if ($it.Kind -eq 'page') { $label.Text = $it.Name + [string][char]0x00A0 + '↗' }
    $label.FontSize = 15
    $label.FontWeight = 'SemiBold'
    $label.TextWrapping = 'Wrap'

    $note = New-Object Windows.Controls.TextBlock
    $note.FontSize = 12
    $note.Margin = '0,3,0,0'
    $note.TextWrapping = 'Wrap'
    $note.Visibility = 'Collapsed'
    $texts = New-Object Windows.Controls.StackPanel
    $texts.VerticalAlignment = 'Center'
    $texts.Width = 168
    [void]$texts.Children.Add($label)
    [void]$texts.Children.Add($note)

    [void]$row.Children.Add($holder)
    [void]$row.Children.Add($texts)
    $it | Add-Member -NotePropertyName Note -NotePropertyValue $note
    $it | Add-Member -NotePropertyName Image -NotePropertyValue $img
    $it | Add-Member -NotePropertyName Tile -NotePropertyValue $tile
    foreach ($p in 'Color', 'Gray', 'Mask') { $it | Add-Member -NotePropertyName $p -NotePropertyValue $null }
    return $row
}

$global:iconJobs = @()
function Add-IconJob($it, [string]$file, [string]$url, [string]$spareFile = '', [string]$spareUrl = '') {
    $wc = New-Object Net.WebClient
    $global:iconJobs += [pscustomobject]@{ Item = $it; File = $file; Task = $wc.DownloadDataTaskAsync($url); SpareFile = $spareFile; SpareUrl = $spareUrl }
}

function Start-Icons {
    foreach ($it in $allItems) {
        if ($it.Image.Source) { continue }
        $file = Join-Path $iconDir (($it.Name -replace '[\\/:*?"<>|]', '_') + '.png')
        $direct = $iconUrls[$it.Name]
        if ($direct) {
            $hd = $file -replace '\.png$', '-hd.png'
            if (Test-Path -LiteralPath $hd) { Set-Icon $it ([IO.File]::ReadAllBytes($hd)); continue }
        }
        if (-not $direct -and (Test-Path -LiteralPath $file)) { Set-Icon $it ([IO.File]::ReadAllBytes($file)); continue }
        $size = 256
        if ($oldStyle -contains $it.Name) {
            $size = 64
            $old = Join-Path $oldDir ($it.Name + '.png')
            if (Test-Path -LiteralPath $old) { $it.Image.Clip = $null; Set-Icon $it ([IO.File]::ReadAllBytes($old)); continue }
        }
        if ($embedded.ContainsKey($it.Name)) { $it.Image.Clip = $null; Set-Icon $it ([Convert]::FromBase64String($embedded[$it.Name])); continue }
        if ($tileColors.ContainsKey($it.Name)) { continue }
        $site = $iconSites[$it.Name]
        if (-not $site -and $it.Url) { $site = ([Uri]$it.Url).Host }
        if (-not $site) { continue }
        $url = 'https://www.google.com/s2/favicons?sz=' + $size + '&domain=' + $site
        if ($direct) { Add-IconJob $it $hd $direct $file $url }
        else { Add-IconJob $it $file $url }
    }
}

function Receive-Icons {
    $jobs = $global:iconJobs
    $global:iconJobs = @()
    foreach ($j in $jobs) {
        if (-not $j.Task.IsCompleted) { $global:iconJobs += $j; continue }
        if ($j.Task.IsFaulted -or $j.Task.IsCanceled) {
            if ($j.SpareUrl) { Add-IconJob $j.Item $j.SpareFile $j.SpareUrl }
            continue
        }
        try {
            [IO.File]::WriteAllBytes($j.File, $j.Task.Result)
            Set-Icon $j.Item $j.Task.Result
        } catch { Add-Content -Path $log -Value ('иконка {0}: {1}' -f $j.Item.Name, $_) }
    }
}

$cellW = 292 + 12
$minCols = 3
$maxCols = 4
$sideGap = 120
$smallGap = 38

$gpuNames = 'NVIDIA App', 'AMD Software', 'Intel Graphics'
$gpuButtons = @()

function New-GpuRow($items) {
    $card = New-Object Windows.Controls.Border
    $card.Padding = '8,0,0,0'
    $card.Margin = '6,-4,6,14'
    $dock = New-Object Windows.Controls.DockPanel
    $card.Child = $dock

    $icons = New-Object Windows.Controls.StackPanel
    $icons.Orientation = 'Horizontal'
    [Windows.Controls.DockPanel]::SetDock($icons, 'Left')
    [void]$dock.Children.Add($icons)

    $btn = New-Object Windows.Controls.Button
    $btn.Content = 'Подобрать приложение'
    $btn.VerticalAlignment = 'Center'
    $btn.Add_Click({
        $this.IsEnabled = $false
        $this.Content = 'Определяю…'
        Pump
        try { Show-Detect }
        catch { Add-Content -Path $log -Value ('подбор: ' + $_) }
        finally { $this.Content = 'Подобрать приложение'; $this.IsEnabled = -not $global:busy }
    })
    [Windows.Controls.DockPanel]::SetDock($btn, 'Right')
    [void]$dock.Children.Add($btn)

    $texts = New-Object Windows.Controls.StackPanel
    $texts.VerticalAlignment = 'Center'
    $texts.Margin = '10,0,6,0'
    $title = New-Object Windows.Controls.TextBlock
    $title.Text = 'Программа для видеокарты ↗'
    $title.FontSize = 15
    $title.FontWeight = 'SemiBold'
    $title.TextWrapping = 'Wrap'
    [void]$texts.Children.Add($title)
    $sub = New-Object Windows.Controls.TextBlock
    $sub.Text = 'Подберём под ваш компьютер или выберите сами'
    $sub.Foreground = Brush $pal.dim
    $sub.FontSize = 13
    $sub.TextWrapping = 'Wrap'
    [void]$texts.Children.Add($sub)
    [void]$dock.Children.Add($texts)

    foreach ($it in $items) {
        $content = New-IconContent $it
        $holder = $content.Children[0]
        $content.Children[1].Children.Remove($it.Note)
        $content.Children.Clear()
        $holder.Margin = '0'

        $box = New-Object Windows.Controls.CheckBox
        $box.Style = $win.Resources['IconTile']
        $box.Margin = '0,0,12,0'
        $box.Content = $holder
        $box.ToolTip = $it.Name
        [Windows.Automation.AutomationProperties]::SetName($box, $it.Name)
        Connect-Check $it $box
        [void]$icons.Children.Add($box)

        $line = New-Object Windows.Controls.DockPanel
        $name = New-Object Windows.Controls.TextBlock
        $name.Text = $it.Name + ': '
        $name.FontSize = 12
        $name.Margin = '0,3,0,0'
        $name.Foreground = Brush $pal.dim
        [void]$line.Children.Add($name)
        [void]$line.Children.Add($it.Note)
        $bind = New-Object Windows.Data.Binding 'Visibility'
        $bind.Source = $it.Note
        [void]$line.SetBinding([Windows.UIElement]::VisibilityProperty, $bind)
        [void]$texts.Children.Add($line)
    }
    return [pscustomobject]@{ Card = $card; Button = $btn }
}

function Set-PageWidth {
    $full = $ui.Scroll.ActualWidth
    $gap = [Math]::Max($smallGap, [Math]::Min($sideGap, [Math]::Floor(($full - $minCols * $cellW) / 2)))
    $ui.Pages.Margin = New-Object Windows.Thickness($gap, 8, $gap, 12)
    $avail = $full - 2 * $gap
    $cols = [Math]::Max(1, [Math]::Min($maxCols, [Math]::Floor($avail / $cellW)))
    foreach ($pg in $pages) { $pg.Width = $cols * $cellW }
}

for ($i = 0; $i -le $lastPage; $i++) {
    $chip = New-Object Windows.Controls.Button
    $chip.Content = 'Установка'
    $chip.Style = $win.Resources['Step']
    $chip.CommandParameter = $i + 1
    if ($i -eq 0) { $chip.Uid = 'first' }
    if ($i -eq $lastPage) { $chip.Uid = 'last' }
    $chip.Tag = $i
    $chip.Add_Click({ Show-Page $this.Tag })
    $chips += $chip
    [void]$ui.Steps.Children.Add($chip)

    if ($i -eq $lastPage) {
        $panel = New-Object Windows.Controls.StackPanel
    } else {
        $gpu = @($model[$i].Items | Where-Object { $gpuNames -contains $_.Name })
        $rest = @($model[$i].Items | Where-Object { $gpuNames -notcontains $_.Name })
        $panel = New-Object Windows.Controls.StackPanel
        $panel.HorizontalAlignment = 'Center'
        $panel.MaxWidth = $maxCols * $cellW
        if ($gpu.Count -gt 0) {
            $gpuRow = New-GpuRow $gpu
            $gpuButtons += $gpuRow.Button
            [void]$panel.Children.Add($gpuRow.Card)
        } else {
            $panel.Margin = '0,70,0,0'
        }
        $wrap = New-Object Windows.Controls.WrapPanel
        [void]$panel.Children.Add($wrap)
        foreach ($it in $rest) {
            $box = New-Object Windows.Controls.CheckBox
            $box.Style = $win.Resources['Tile']
            $box.Width = 292
            $box.MinHeight = 84
            $box.Margin = '6'
            $box.Content = New-IconContent $it
            Connect-Check $it $box
            [void]$wrap.Children.Add($box)
        }
        foreach ($it in $model[$i].Items) {
            $it | Add-Member -NotePropertyName Result -NotePropertyValue ''
            $it | Add-Member -NotePropertyName Page -NotePropertyValue $i
        }
    }
    $pages += $panel
    [void]$ui.Pages.Children.Add($panel)
}

function Get-IntelDriver([string]$card, [string]$cpu) {
    $base = 'https://www.intel.com/content/www/us/en/download/'
    $arc = @{ Url = $base + '785597/intel-arc-iris-xe-graphics-windows.html'; Note = 'драйвер для Intel Arc и Core Ultra'; Pick = $true }
    if ($card -match '\bArc\b' -or $cpu -match 'Core(\(TM\))? Ultra') { return $arc }
    if ($cpu -match 'i[3579]-(\d{4,5})') {
        $num = $Matches[1]
        if ($num.Length -eq 5 -or $num.StartsWith('1')) { $gen = [int]$num.Substring(0, 2) } else { $gen = [int]$num.Substring(0, 1) }
        if ($gen -ge 11 -and $gen -le 14) { return @{ Url = $base + '864990/intel-11th-14th-gen-processor-graphics-windows.html'; Note = "драйвер для процессоров $gen-го поколения"; Pick = $true } }
        if ($gen -ge 7 -and $gen -le 10) { return @{ Url = $base + '776137/intel-7th-10th-gen-processor-graphics-windows.html'; Note = "драйвер для процессоров $gen-го поколения"; Pick = $true } }
        if ($gen -lt 7) { return @{ Url = $arc.Url; Note = 'старый процессор: обычно хватает драйвера из Windows Update'; Pick = $false } }
    }
    return @{ Url = $arc.Url; Note = 'поколение не распознано, проверьте совместимость на странице'; Pick = $true }
}

function Get-Hardware {
    $found = @()
    try {
        $cards = @(Get-CimInstance Win32_VideoController -ErrorAction Stop)
        $cpu = [string](Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name
    } catch {
        Add-Content -Path $log -Value ('определение железа: ' + $_)
        return $found
    }
    $vendors = @(
        @{ Id = '10DE'; Name = 'NVIDIA'; App = 'NVIDIA App' }
        @{ Id = '1002'; Name = 'AMD';    App = 'AMD Software' }
        @{ Id = '8086'; Name = 'Intel';  App = 'Intel Graphics' }
    )
    foreach ($v in $vendors) {
        $card = $cards | Where-Object { $_.PNPDeviceID -match ('^PCI\\VEN_' + $v.Id) } | Select-Object -First 1
        if (-not $card) { continue }
        $it = $allItems | Where-Object { $_.Name -eq $v.App } | Select-Object -First 1
        if (-not $it) { continue }
        $device = [string]$card.Name
        if ($device -match 'Basic|Базовый') { $device = 'видеокарта ' + $v.Name + ' (драйвер ещё не установлен)' }
        $pick = $true
        if ($v.Id -eq '8086') {
            $drv = Get-IntelDriver $device $cpu
            $it.Url = $drv.Url
            $pick = $drv.Pick
            $device += [Environment]::NewLine + $drv.Note
        }
        Add-Content -Path $log -Value ('найдено: {0} -> {1}' -f ($device -replace '\r?\n', ', '), $it.Name)
        $found += [pscustomobject]@{ Item = $it; Device = $device; Pick = $pick }
    }
    return $found
}

$global:detected = @()
function Show-Detect {
    $found = @(Get-Hardware)
    if ($found.Count -gt 0) {
        $ui.DetectTitle.Text = 'Подходит этому компьютеру'
        $ui.DetectHint.Text = 'Определили видеокарту. Добавить в список установки?'
        $ui.DetectSkip.Content = 'Отмена'
        $ui.DetectAdd.Visibility = 'Visible'
        $ui.DetectNote.Visibility = 'Visible'
    } else {
        $ui.DetectTitle.Text = 'Не удалось определить видеокарту'
        $ui.DetectHint.Text = 'Выберите программу сами: нажмите на значок NVIDIA, AMD или Intel.'
        $ui.DetectSkip.Content = 'Понятно'
        $ui.DetectAdd.Visibility = 'Collapsed'
        $ui.DetectNote.Visibility = 'Collapsed'
    }
    $global:detected = @()
    $ui.DetectList.Children.Clear()
    foreach ($f in $found) {
        $row = New-Object Windows.Controls.StackPanel
        $row.Orientation = 'Horizontal'
        $img = New-Object Windows.Controls.Image
        $img.Width = 36
        $img.Height = 36
        $img.Margin = '4,0,14,0'
        $img.Source = $f.Item.Color
        $texts = New-Object Windows.Controls.StackPanel
        $texts.Width = 390
        $name = New-Object Windows.Controls.TextBlock
        $name.Text = $f.Item.Name
        $name.FontSize = 15
        $name.FontWeight = 'SemiBold'
        $sub = New-Object Windows.Controls.TextBlock
        $sub.Text = $f.Device
        $sub.FontSize = 12
        $sub.Foreground = Brush $pal.dim
        $sub.TextWrapping = 'Wrap'
        [void]$texts.Children.Add($name)
        [void]$texts.Children.Add($sub)
        [void]$row.Children.Add($img)
        [void]$row.Children.Add($texts)
        $box = New-Object Windows.Controls.CheckBox
        $box.Content = $row
        $box.IsChecked = $f.Pick
        $box.Margin = '0,6,0,6'
        [void]$ui.DetectList.Children.Add($box)
        $global:detected += [pscustomobject]@{ Item = $f.Item; Box = $box }
    }
    $ui.Detect.Visibility = 'Visible'
}

function Pump { $win.Dispatcher.Invoke([Action]{ }, [Windows.Threading.DispatcherPriority]::Background) }

function Wait-Until([scriptblock]$isDone, [int]$timeoutSec) {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        if (& $isDone) { return $true }
        if ($sw.Elapsed.TotalSeconds -ge $timeoutSec) { return $false }
        Pump
        Start-Sleep -Milliseconds 30
    }
}

function Say([string]$text) {
    $ui.State.Text = $text
    $ui.State.Visibility = 'Visible'
    Add-Content -Path $log -Value ('{0}  {1}' -f (Get-Date -Format 'HH:mm:ss'), $text)
    Pump
}

function Mark($it, [string]$text, [string]$color, [string]$result = '') {
    $it.Result = $result
    $it.Note.Text = $text
    $it.Note.Foreground = Brush $color
    $it.Note.Visibility = 'Visible'
    if ($global:busy -and $result -ne 'skipped') {
        Show-Page $it.Page
        $it.Check.BringIntoView()
    }
    Add-Content -Path $log -Value ('{0}  {1}: {2}' -f (Get-Date -Format 'HH:mm:ss'), $it.Name, $text)
    Pump
}

function Open-Url($url) {
    try { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $url + '"') -ErrorAction Stop }
    catch { Start-Process $url }
}

function Test-Online {
    foreach ($ip in '1.1.1.1', '8.8.8.8', '9.9.9.9') {
        $c = New-Object Net.Sockets.TcpClient
        try {
            $a = $c.BeginConnect($ip, 443, $null, $null)
            if ($a.AsyncWaitHandle.WaitOne(1500)) { $c.EndConnect($a); return $true }
        } catch { } finally { $c.Close() }
    }
    return $false
}

function Invoke-Winget([string]$label, [string[]]$wargs) {
    $out = Join-Path $env:TEMP 'winget-out.tmp'
    $err = Join-Path $env:TEMP 'winget-err.tmp'
    Remove-Item $out, $err -ErrorAction SilentlyContinue
    $p = Start-Process -FilePath $global:winget -ArgumentList $wargs -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $h = $p.Handle
    if (-not (Wait-Until { $p.HasExited } 1800)) { try { $p.Kill() } catch { } }
    $p.WaitForExit()
    $text = ''
    foreach ($f in $out, $err) { if (Test-Path $f) { $text += [IO.File]::ReadAllText($f) } }
    Add-Content -Path $log -Value ('=== ' + $label + ' ===' + [Environment]::NewLine + $text)
    return [pscustomobject]@{ Code = $p.ExitCode; Text = $text }
}

function Get-Reason($res) {
    $t = $res.Text
    if ($t -match 'hash does not match')   { return 'хеш установщика не совпадает' }
    if ($t -match 'administrator context') { return 'установщик не работает от имени администратора' }
    if ($t -match 'No package found')      { return 'пакет не найден в источнике' }
    if ($res.Code -eq -1978335226)         { return 'не удалось запустить установщик' }
    if ($res.Code -eq -2147467260)         { return 'установка прервана' }
    return ('ошибка, код 0x{0:X8}' -f $res.Code)
}

function Install-Package([string]$label, [string]$id) {
    $src = 'winget'
    if ($id -match '^9[A-Z0-9]{11}$') { $src = 'msstore' }
    return Invoke-Winget $label @('install', '-e', '--id', $id, '--source', $src, '--silent', '--accept-package-agreements', '--accept-source-agreements')
}

function Install-App($it) {
    Mark $it 'устанавливается…' $pal.info
    $res = Install-Package $it.Name $it.Id
    if ($res.Code -eq 0) {
        Mark $it 'установлено' $pal.ok 'new'
    } elseif (@(-1978335189, -1978335135) -contains $res.Code) {
        Mark $it 'уже установлено' $pal.dim 'have'
    } elseif ($it.Url) {
        Open-Url $it.Url
        Mark $it ((Get-Reason $res) + ', открыта страница загрузки') $pal.warn 'failed'
    } else {
        Mark $it (Get-Reason $res) $pal.err 'failed'
    }
}

function Fail-Office($items, [string]$reason) {
    foreach ($it in $items) { Mark $it $reason $pal.err 'failed' }
}

function Install-Office($items) {
    foreach ($it in $items) { Mark $it 'загрузка и установка, это долго…' $pal.info }
    $res = Install-Package 'Office Deployment Tool' $odtId
    if ($res.Code -ne 0 -and @(-1978335189, -1978335135) -notcontains $res.Code) {
        Fail-Office $items (Get-Reason $res)
        return
    }
    $setup = @(
        (Join-Path $env:ProgramFiles 'OfficeDeploymentTool\setup.exe'),
        (Join-Path ([Environment]::GetEnvironmentVariable('ProgramFiles(x86)')) 'OfficeDeploymentTool\setup.exe')
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $setup) {
        Fail-Office $items 'не найден setup.exe от Office Deployment Tool'
        return
    }
    $names = @($items | ForEach-Object { $_.Name })
    $allApps = @('Access', 'Excel', 'Groove', 'Lync', 'OneDrive', 'OneNote', 'Outlook', 'Publisher', 'PowerPoint', 'Teams', 'Word')
    $xml = @('<Configuration>', '  <Add OfficeClientEdition="64" Channel="Current">', ('    <Product ID="' + $officeProduct + '">'), '      <Language ID="MatchOS" />')
    foreach ($x in $allApps) {
        if ($names -notcontains $x) { $xml += ('      <ExcludeApp ID="' + $x + '" />') }
    }
    $xml += @('    </Product>', '  </Add>', '  <Display Level="None" AcceptEULA="TRUE" />', '</Configuration>')
    $cfg = Join-Path $env:TEMP 'office-config.xml'
    [IO.File]::WriteAllLines($cfg, [string[]]$xml)
    $po = Start-Process -FilePath $setup -ArgumentList @('/configure', $cfg) -PassThru
    $h = $po.Handle
    if (-not (Wait-Until { $po.HasExited } 14400)) { try { $po.Kill() } catch { } }
    $po.WaitForExit()
    if ($po.ExitCode -eq 0) {
        foreach ($it in $items) { Mark $it 'установлено' $pal.ok 'new' }
    } else {
        Fail-Office $items ('ошибка, код ' + $po.ExitCode)
    }
}

function Find-Winget {
    try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop }
    catch { Add-Content -Path $log -Value ('App Installer: ' + $_) }
    return (Wait-Until {
        $c = Get-Command winget -ErrorAction SilentlyContinue
        if ($c) { $global:winget = $c.Source; return $true }
        $w = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path $w) { $global:winget = $w; return $true }
        return $false
    } 300)
}

function Start-Install {
    foreach ($it in $allItems) { $it.Note.Visibility = 'Collapsed'; $it.Result = '' }
    $selected = @()
    foreach ($s in $model) {
        $its = @($s.Items | Where-Object { $_.Check.IsChecked })
        if ($its.Count -gt 0) { $selected += [pscustomobject]@{ Type = $s.Type; Items = $its } }
    }
    $picked = @($selected | ForEach-Object { $_.Items })
    $ui.Bar.Maximum = $picked.Count
    $ui.Bar.Value = 0
    $ui.Bar.Visibility = 'Visible'

    Say 'Проверяю интернет. Подключитесь к Wi-Fi или кабелю…'
    if (-not (Wait-Until { $global:stop -or (Test-Online) } 600)) { Say 'Интернет не найден, установка невозможна.'; return }
    if ($global:stop) { Say 'Остановлено.'; return }

    if (@($picked | Where-Object { $_.Kind -ne 'page' }).Count -gt 0) {
        Say 'Готовлю winget…'
        if (-not (Find-Winget)) { Say 'winget не найден: обновите «Установщик приложений» в Microsoft Store и запустите файл снова.'; return }
        $null = Invoke-Winget 'обновление источников' @('source', 'update')
    }

    $done = 0
    foreach ($s in $selected) {
        if ($global:stop) { break }
        if ($s.Type -eq 'office') {
            Say 'Устанавливаю Office…'
            Install-Office $s.Items
            $done += $s.Items.Count
            $ui.Bar.Value = $done
            continue
        }
        foreach ($it in $s.Items) {
            if ($global:stop) { break }
            Say ('[{0}/{1}]  {2}' -f ($done + 1), $picked.Count, $it.Name)
            if ($it.Kind -eq 'page') {
                try {
                    Open-Url $it.Url
                    Mark $it 'открыта страница загрузки' $pal.dim 'page'
                } catch {
                    Mark $it ('не удалось открыть ' + $it.Url) $pal.err 'failed'
                }
                Start-Sleep -Milliseconds 600
            } else {
                Install-App $it
            }
            $done++
            $ui.Bar.Value = $done
        }
    }

    if ($global:stop) { Say 'Остановлено.' } else { Say 'Готово.' }
}

function Add-Line([string]$text, [string]$color, [double]$size, [string]$margin) {
    $tb = New-Object Windows.Controls.TextBlock
    $tb.Text = $text
    $tb.Foreground = Brush $color
    $tb.FontSize = $size
    $tb.Margin = $margin
    $tb.TextWrapping = 'Wrap'
    [void]$ui.ReportList.Children.Add($tb)
}

function Show-Report {
    $picked = @($allItems | Where-Object { $_.Check.IsChecked })
    foreach ($it in $picked) {
        if (-not $it.Result) { Mark $it 'не выполнено' $pal.dim 'skipped' }
    }
    $ui.ReportList.Children.Clear()
    $groups = @(
        @{ Key = 'new';     Title = 'Установлено';             Color = $pal.ok }
        @{ Key = 'have';    Title = 'Уже было';                Color = $pal.info }
        @{ Key = 'failed';  Title = 'Не получилось';           Color = $pal.err }
        @{ Key = 'page';    Title = 'Открыты страницы загрузки'; Color = $pal.warn }
        @{ Key = 'skipped'; Title = 'Не выполнено';            Color = $pal.dim }
    )
    foreach ($g in $groups) {
        $list = @($picked | Where-Object { $_.Result -eq $g.Key })
        if ($list.Count -eq 0) { continue }
        Add-Line ('> {0}: {1}' -f $g.Title, $list.Count) $g.Color 15 '0,14,0,4'
        foreach ($it in $list) {
            $line = $it.Name
            if ($g.Key -eq 'failed') { $line += ' — ' + $it.Note.Text }
            Add-Line $line $pal.text 14 '0,2,0,0'
        }
    }
    $bad = @($picked | Where-Object { $_.Result -eq 'failed' }).Count
    $left = @($picked | Where-Object { $_.Result -eq 'skipped' }).Count
    if ($left -gt 0) { $ui.ReportTitle.Text = $ui.State.Text }
    elseif ($bad -gt 0) { $ui.ReportTitle.Text = 'Готово, но не всё получилось' }
    else { $ui.ReportTitle.Text = 'Готово' }
    $ui.Overlay.Visibility = 'Visible'

    if ($win.WindowState -eq 'Minimized') { $win.WindowState = 'Normal' }
    $win.Topmost = $true
    [void]$win.Activate()
    $win.Topmost = $false
    [System.Media.SystemSounds]::Asterisk.Play()
}

function Set-Busy([bool]$v) {
    $global:busy = $v
    foreach ($it in $allItems) { $it.Check.IsEnabled = -not $v }
    $ui.All.IsEnabled = -not $v
    foreach ($b in $gpuButtons) { $b.IsEnabled = -not $v }
    $ui.Go.IsEnabled = $true
    if ($v) { $ui.Go.Content = 'Остановить'; $ui.Go.Style = $win.Resources['Danger'] }
    else { $ui.Go.Content = 'Установить'; $ui.Go.Style = $win.Resources['Primary'] }
    Show-Page $global:page
}

function Request-Stop {
    $global:stop = $true
    $ui.Go.IsEnabled = $false
    $ui.State.Text = 'Остановлю после текущей программы…'
}

$ui.Go.Add_Click({
    if ($global:busy) { Request-Stop; return }
    $global:stop = $false
    Set-Busy $true
    try { Start-Install }
    catch { Say ('Ошибка: ' + $_) }
    finally {
        Set-Busy $false
        $ui.Bar.Visibility = 'Collapsed'
        Update-Counter
        Show-Report
    }
})
$ui.All.Add_Click({
    $items = $model[$global:page].Items
    $common = @($items | Where-Object { $gpuNames -notcontains $_.Name })
    if (@($common | Where-Object { -not $_.Check.IsChecked }).Count -gt 0) {
        foreach ($it in $common) { $it.Check.IsChecked = $true }
    } else {
        foreach ($it in $items) { $it.Check.IsChecked = $false }
    }
    Update-Counter
})
$openLog = { Start-Process notepad.exe -ArgumentList ('"' + $log + '"') }
$ui.Log.Add_Click($openLog)
$ui.ReportLog.Add_Click($openLog)
$ui.ReportClose.Add_Click({ $ui.Overlay.Visibility = 'Collapsed' })

$fontName = $win.FontFamily
$logoCols = 136
$logoRows = 27
$logoW = 960
$logoH = 378
$visual = New-Object Windows.Media.DrawingVisual
$dc = $visual.RenderOpen()
$face = New-Object Windows.Media.Typeface($fontName, [Windows.FontStyles]::Normal, [Windows.FontWeights]::ExtraBold, [Windows.FontStretches]::Normal)
$y = -4
foreach ($word in 'untitled', '.links') {
    $ft = New-Object Windows.Media.FormattedText($word, [Globalization.CultureInfo]::InvariantCulture, 'LeftToRight', $face, 190, [Windows.Media.Brushes]::White)
    $dc.DrawText($ft, (New-Object Windows.Point((($logoW - $ft.Width) / 2), ($y + 160 - $ft.Baseline))))
    $y += 186
}
$dc.Close()
$shot = New-Object Windows.Media.Imaging.RenderTargetBitmap($logoW, $logoH, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
$shot.Render($visual)
$raw = New-Object byte[] ($logoW * $logoH * 4)
$shot.CopyPixels($raw, $logoW * 4, 0)
$logoMap = [Art]::Sample($raw, $logoW, $logoH, $logoCols, $logoRows)
$inkColor = ([Windows.Media.ColorConverter]::ConvertFromString($pal.text))
$ink = [BitConverter]::ToInt32([byte[]]($inkColor.B, $inkColor.G, $inkColor.R, 255), 0)
$calm = -not [Windows.SystemParameters]::ClientAreaAnimation
$artClock = [Diagnostics.Stopwatch]::StartNew()

function Update-Art {
    $t = $artClock.Elapsed.TotalSeconds
    if ($calm) { $t = 10 }
    $ui.Ascii.Text = [Art]::Logo($logoMap, $logoCols, $logoRows, $t)
    $dw = [int][Math]::Ceiling($ui.Welcome.ActualWidth / 4)
    $dh = [int][Math]::Ceiling($ui.Welcome.ActualHeight / 4)
    if ($dw -lt 2 -or $dh -lt 2) { return }
    $ui.Dither.Source = [Windows.Media.Imaging.BitmapSource]::Create($dw, $dh, 96, 96, [Windows.Media.PixelFormats]::Bgra32, $null, [Art]::Dither($dw, $dh, $t, $ink), $dw * 4)
}

$artTimer = New-Object Windows.Threading.DispatcherTimer
$artTimer.Interval = [TimeSpan]::FromMilliseconds(80)
$artTimer.Add_Tick({ Update-Art })
$ui.Welcome.Add_SizeChanged({ Update-Art })
Update-Art
if (-not $calm) { $artTimer.Start() }

$ui.Start.Add_Click({
    $artTimer.Stop()
    $ui.Welcome.Visibility = 'Collapsed'
    $ui.Start.IsDefault = $false
})
$ui.DetectSkip.Add_Click({ $ui.Detect.Visibility = 'Collapsed' })
$ui.DetectAdd.Add_Click({
    foreach ($d in $global:detected) {
        if (-not $d.Box.IsChecked) { continue }
        $d.Item.Check.IsChecked = $true
        $d.Item.Note.Text = 'подходит этому ПК'
        $d.Item.Note.Foreground = Brush $pal.ok
        $d.Item.Note.Visibility = 'Visible'
    }
    $ui.Detect.Visibility = 'Collapsed'
    Update-Counter
})
$ui.Back.Add_Click({ if ($global:page -gt 0) { Show-Page ($global:page - 1) } })
$ui.Next.Add_Click({ if ($global:page -lt $lastPage) { Show-Page ($global:page + 1) } })

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
Start-Icons
$global:iconTick = 0
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(300)
$timer.Add_Tick({
    Receive-Icons
    $global:iconTick++
    if ($global:iconTick % 50 -eq 0 -and $global:iconJobs.Count -eq 0) { Start-Icons }
})
$timer.Start()

$win.Height = [Math]::Min(820, [Windows.SystemParameters]::WorkArea.Height - 20)
$win.Width = [Math]::Min(1220, [Windows.SystemParameters]::WorkArea.Width - 20)
$ui.Scroll.Add_SizeChanged({ Set-PageWidth })
$win.Add_Loaded({
    $grid = $minCols * $cellW + 2 * $sideGap
    $strip = 12 + $ui.Steps.ActualWidth + 12 + 28 * $model.Count
    $frame = $win.ActualWidth - $win.Content.ActualWidth
    $need = [Math]::Max($grid, $strip) + 40 + $frame
    $win.MinWidth = [Math]::Min($need, [Windows.SystemParameters]::WorkArea.Width)
})

if ($embedded.ContainsKey('_window')) {
    try {
        $ico = New-Object Windows.Media.Imaging.BitmapImage
        $ico.BeginInit()
        $ico.CacheOption = 'OnLoad'
        $ico.StreamSource = New-Object IO.MemoryStream(, [Convert]::FromBase64String($embedded['_window']))
        $ico.EndInit()
        $win.Icon = $ico
    } catch { Add-Content -Path $log -Value ('значок окна: ' + $_) }
}

$win.Add_SourceInitialized({
    try {
        $h = (New-Object Windows.Interop.WindowInteropHelper $win).Handle
        $global:hwnd = $h
        [void]$win.Dispatcher.BeginInvoke([Windows.Threading.DispatcherPriority]::Background, [Action]{
            [void][Dwm]::ShowWindow($global:hwnd, 5)
            [void]$win.Activate()
        })
        $on = [int](-not $light)
        if ([Dwm]::DwmSetWindowAttribute($h, 20, [ref]$on, 4) -ne 0) {
            [void][Dwm]::DwmSetWindowAttribute($h, 19, [ref]$on, 4)
        }
        $caption = 0x000B0909
        if ($light) { $caption = 0x00A0B2BE }
        $textColor = 0x00F0F0F0
        if ($light) { $textColor = 0x001E1E1E }
        [void][Dwm]::DwmSetWindowAttribute($h, 35, [ref]$caption, 4)
        [void][Dwm]::DwmSetWindowAttribute($h, 36, [ref]$textColor, 4)
    } catch {
        Add-Content -Path $log -Value ('тёмная рамка: ' + $_)
    }
})
$win.Add_Closing({
    param($sender, $e)
    if ($global:busy) { $e.Cancel = $true; Request-Stop }
})

Show-Page 0
$win.Add_ContentRendered({ [void]$win.Activate() })
[void]$win.ShowDialog()
} catch {
    Add-Content -Path $log -Value ('GUI: ' + $_ + [Environment]::NewLine + $_.ScriptStackTrace)
    Add-Type -AssemblyName PresentationFramework
    [void][Windows.MessageBox]::Show(('Не удалось запустить окно: ' + $_ + [Environment]::NewLine + 'Лог: ' + $log), 'untitled.links')
}
