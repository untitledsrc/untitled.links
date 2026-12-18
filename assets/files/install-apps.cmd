@echo off
set "self=%~f0"
fltmc >nul 2>&1
if errorlevel 1 powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath $env:self" & exit /b
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:self,[Text.Encoding]::UTF8); iex ($t.Split([string[]]('#'+'PS#'),[StringSplitOptions]::None)[1])"
exit /b
#PS#
$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'
$log = Join-Path $env:TEMP 'apps-install.log'
Set-Content -Path $log -Value ('untitled.links  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$Host.UI.RawUI.WindowTitle = 'untitled.links · установка программ'

# ───────── данные: список можно править вручную ─────────
# Категории показываются и выполняются в том порядке, в каком они записаны.
# Пункты категории:
#   'app|id в winget|название'                    установка через winget
#   'app|id в winget|название|запасная ссылка'    если установщик не сработал, откроется эта страница
#   'page|название|ссылка'                        открывается страница загрузки в браузере
# Категория с Type = 'office' берёт состав из $office и $officeProduct.
# Внутри строк одинарную кавычку нужно удваивать: ' -> ''
$officeProduct = 'O365HomePremRetail'   # Microsoft 365 Family/Personal, нужна подписка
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
        'app|AmneziaVPN.AmneziaVPN|Amnezia VPN|https://amnezia.org/ru'
        'app|Happ.Happ|Happ'
        'app|BlenderFoundation.Blender|Blender|https://www.blender.org/download/'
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
        'app|JanosMathe.HardDiskSentinel.Standard|Hard Disk Sentinel|https://www.hdsentinel.com/hard_disk_sentinel_download.php'
        'app|CrystalDewWorld.CrystalDiskInfo|CrystalDiskInfo'
        'page|MSI Afterburner|https://www.msi.com/Landing/afterburner/graphics-cards'
    ) }
    @{ Title = 'ПО для кода'; Items = @(
        'page|VS Code|https://code.visualstudio.com/'
        'app|GitHub.GitHubDesktop|GitHub Desktop|https://desktop.github.com/'
        'page|Python|https://www.python.org/downloads/'
        'page|PyCharm|https://www.jetbrains.com/pycharm/download/'
        'page|Android Studio|https://developer.android.com/studio?hl=ru'
        'page|Git|https://git-scm.com/install/windows'
        'page|Node.js|https://nodejs.org/en/download'
    ) }
)
# ───────────────────────────────────────────────────────────────

# Office Deployment Tool ставится автоматически перед Office и в списке не показывается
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
    $model += [pscustomobject]@{ Title = $g.Title; Type = $g.Type; Items = $its }
}

# ширина колонки с названиями считается по самому длинному названию
$global:colW = 16
foreach ($s in $model) {
    foreach ($it in $s.Items) {
        $len = $it.Name.Length + 2
        if ($it.Kind -eq 'page') { $len += 2 }
        if ($len -gt $global:colW) { $global:colW = $len }
    }
}

# левая колонка: названия категорий; пункты начинаются правее самого длинного названия
$global:titleW = 0
foreach ($s in $model) { if ($s.Title.Length -gt $global:titleW) { $global:titleW = $s.Title.Length } }
$global:itemsCol = 4 + $global:titleW + 4

$global:stepNo = 0
$frames = '|', '/', '-', '\'

# ───────── печать «как на клавиатуре» ─────────
$global:typeMs = 0          # средняя задержка на символ, 0 = выводить сразу
$global:typeRnd = New-Object System.Random

function Wait-Ms([double]$ms) {
    $s = [Diagnostics.Stopwatch]::StartNew()
    while ($s.Elapsed.TotalMilliseconds -lt $ms) { }
}

# W работает как Write-Host, но набирает текст по символам; любая клавиша дописывает остальное сразу
function W([string]$text, [string]$ForegroundColor = 'White', [switch]$NoNewline) {
    if ($global:typeMs -le 0) {
        Write-Host $text -NoNewline:$NoNewline -ForegroundColor $ForegroundColor
        return
    }
    foreach ($ch in $text.ToCharArray()) {
        Write-Host $ch -NoNewline -ForegroundColor $ForegroundColor
        if ($global:typeMs -gt 0 -and $ch -ne ' ') {
            try { if ([Console]::KeyAvailable) { [void][Console]::ReadKey($true); $global:typeMs = 0 } } catch { }
            if ($global:typeMs -gt 0) { Wait-Ms ($global:typeMs * (0.4 + 1.2 * $global:typeRnd.NextDouble())) }
        }
    }
    if (-not $NoNewline) { Write-Host '' }
}

function Show-Banner {
    W '                 █   ▀  █   █         █   █ ▀      █' -ForegroundColor White
    W '      █  █ █▀▀▄ ▀█▀▀ █ ▀█▀▀ █ ▄▀▀▄ ▄▀▀█   █ █ █▀▀▄ █ ▄▀ ▄▀▀▀' -ForegroundColor White
    W '      █  █ █  █  █   █  █   █ █▀▀▀ █  █   █ █ █  █ █▀▄   ▀▀▄' -ForegroundColor White
    W '       ▀▀▀ ▀  ▀   ▀▀ ▀   ▀▀ ▀  ▀▀▀  ▀▀▀ ▀ ▀ ▀ ▀  ▀ ▀  ▀ ▀▀▀' -ForegroundColor White
}

function Step($title, $extra = '') {
    $global:stepNo++
    Write-Host ''
    Write-Host ('    ' + $global:stepNo + '  ') -NoNewline -ForegroundColor DarkGray
    Write-Host $title -NoNewline -ForegroundColor White
    if ($extra) { Write-Host ('  ' + $extra) -NoNewline -ForegroundColor DarkGray }
    Write-Host ''
}

function Item($mark, $name, $note, $color = 'DarkGray') {
    Write-Host '       ' -NoNewline
    Write-Host $mark -NoNewline -ForegroundColor $color
    Write-Host ('  ' + ([string]$name).PadRight([Math]::Max($global:colW, 24))) -NoNewline -ForegroundColor White
    Write-Host $note -ForegroundColor $color
    Add-Content -Path $log -Value ('{0}  {1}  {2}  {3}' -f (Get-Date -Format 'HH:mm:ss'), $mark, $name, $note)
}

function Spin([string]$text, [scriptblock]$isDone, [int]$timeoutSec = 600) {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $i = 0
    $result = $false
    while ($true) {
        if (& $isDone) { $result = $true; break }
        if ($sw.Elapsed.TotalSeconds -ge $timeoutSec) { break }
        Write-Host ([string][char]13 + ('       {0}  {1}  {2}s   ' -f $frames[$i % 4], $text, [int]$sw.Elapsed.TotalSeconds)) -NoNewline -ForegroundColor DarkGray
        $i++
        Start-Sleep -Milliseconds 150
    }
    Write-Host ([string][char]13 + (' ' * 78) + [char]13) -NoNewline
    return $result
}

function Quit($code) {
    Write-Host ''
    Read-Host '    нажмите Enter, чтобы закрыть' | Out-Null
    exit $code
}

# проверка сети по TCP 443, ICMP во многих сетях закрыт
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

# через explorer страница откроется в браузере с обычными правами, а не с правами администратора
function Open-Url($url) {
    try { Start-Process -FilePath 'explorer.exe' -ArgumentList $url -ErrorAction Stop }
    catch { Start-Process $url }
}

function Invoke-Winget([string]$label, [string[]]$wargs) {
    $out = Join-Path $env:TEMP 'winget-out.tmp'
    $err = Join-Path $env:TEMP 'winget-err.tmp'
    Remove-Item $out, $err -ErrorAction SilentlyContinue
    $p = Start-Process -FilePath $global:winget -ArgumentList $wargs -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $h = $p.Handle
    $finished = Spin $label { $p.HasExited } 1800
    if (-not $finished) { try { $p.Kill() } catch { } }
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

# ───────── анимация «матрица» ─────────
function Start-Rain([double]$seconds = 2.0) {
    if ([Environment]::OSVersion.Platform -eq 'Win32NT' -and [Environment]::OSVersion.Version.Build -lt 17763) { return }
    try { $w = [Console]::WindowWidth - 1; $h = [Console]::WindowHeight - 1 } catch { return }
    if ($w -lt 20 -or $h -lt 8) { return }

    $e = [string][char]27
    $rnd = New-Object System.Random
    $glyphs = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ=+*<>|:.'.ToCharArray()
    $maxLen = 18

    $shade = New-Object string[] $maxLen
    $shade[0] = $e + '[38;2;245;245;245m'
    for ($i = 1; $i -lt $maxLen; $i++) {
        $t = 1 - ($i / $maxLen)
        $g = [int](40 + 190 * $t * $t)
        $shade[$i] = $e + '[38;2;' + $g + ';' + $g + ';' + $g + 'm'
    }

    $head = New-Object int[] $w
    $len = New-Object int[] $w
    $spd = New-Object int[] $w
    $done = New-Object bool[] $w
    for ($c = 0; $c -lt $w; $c++) {
        $head[$c] = -$rnd.Next(0, $h * 2)
        $len[$c] = $rnd.Next(6, $maxLen + 1)
        $spd[$c] = $rnd.Next(1, 3)
    }

    $sb = New-Object System.Text.StringBuilder
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $frame = 0
    $spawn = $true
    try {
        [Console]::Write($e + '[0m' + $e + '[2J' + $e + '[?25l')
        while ($true) {
            $t0 = $sw.ElapsedMilliseconds
            $frame++
            if ($spawn -and $sw.Elapsed.TotalSeconds -ge $seconds) { $spawn = $false }
            [void]$sb.Clear()
            $alive = 0
            for ($c = 0; $c -lt $w; $c++) {
                if ($done[$c]) { continue }
                $alive++
                $step = 1
                if ($spawn) { $step = $spd[$c] }
                if (($frame % $step) -ne 0) { continue }
                $head[$c]++
                $hd = $head[$c]
                $tl = $len[$c]
                $x = $c + 1
                for ($k = 0; $k -lt $tl; $k++) {
                    $row = $hd - $k
                    if ($row -ge 0 -and $row -lt $h) {
                        [void]$sb.Append($e).Append('[').Append($row + 1).Append(';').Append($x).Append('H').Append($shade[$k]).Append($glyphs[$rnd.Next(0, $glyphs.Length)])
                    }
                }
                $row = $hd - $tl
                if ($row -ge 0 -and $row -lt $h) {
                    [void]$sb.Append($e).Append('[').Append($row + 1).Append(';').Append($x).Append('H ')
                }
                if (($hd - $tl) -ge $h) {
                    if ($spawn) {
                        $head[$c] = -$rnd.Next(0, $h)
                        $len[$c] = $rnd.Next(6, $maxLen + 1)
                        $spd[$c] = $rnd.Next(1, 3)
                    } else { $done[$c] = $true }
                }
            }
            if ($sb.Length -gt 0) { [Console]::Write($sb.ToString()) }
            if ((-not $spawn) -and $alive -eq 0) { break }
            if ($sw.Elapsed.TotalSeconds -gt ($seconds + 3.5)) { break }
            $hasKey = $false
            try { $hasKey = [Console]::KeyAvailable } catch { }
            if ($hasKey) { break }     # любая клавиша пропускает анимацию
            $d = 50 - ($sw.ElapsedMilliseconds - $t0)
            if ($d -gt 0) { Start-Sleep -Milliseconds $d }
        }
    } catch { }
    finally {
        try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch { }
        [Console]::Write($e + '[0m' + $e + '[2J' + $e + '[H' + $e + '[?25h')
    }
}

# ───────── экран выбора ─────────
function Read-Key { return [Console]::ReadKey($true) }
function Set-Pos($x, $y) { [Console]::SetCursorPosition($x, $y) }
function Get-Top { return [Console]::CursorTop }

# пустые строки: над логотипом, под логотипом, между категориями (Wait-Fit выбирает самый просторный вариант по высоте окна)
$global:topPad = 2
$global:bannerGap = 1
$global:secGap = 1
$global:footGap = 1

function Get-PerRow {
    try { $width = [Console]::WindowWidth } catch { $width = 100 }
    if ($width -le 0) { $width = 100 }
    return [int][Math]::Max(1, [Math]::Floor(($width - $global:itemsCol - 4) / ($global:colW + 6)))
}

function Get-PlanHeight {
    $perRow = Get-PerRow
    $rows = 0
    foreach ($s in $model) {
        $rows += [int][Math]::Ceiling($s.Items.Count / $perRow)
    }
    # логотип 4 строки, внизу пустая строка, две строки подсказок и счётчик
    return $global:topPad + 4 + $global:bannerGap + $rows + $global:secGap * ($model.Count - 1) + 3 + $global:footGap
}

function Wait-Fit {
    while ($true) {
        try { $h = [Console]::WindowHeight } catch { return }
        if ($h -le 0) { return }
        foreach ($mode in @(@(2, 1, 1, 1), @(2, 1, 1, 0), @(1, 1, 1, 1), @(1, 1, 1, 0), @(1, 1, 0, 0), @(0, 0, 0, 0))) {
            $global:topPad = $mode[0]
            $global:bannerGap = $mode[1]
            $global:secGap = $mode[2]
            $global:footGap = $mode[3]
            if (((Get-PlanHeight) + 1) -le $h) { return }
        }
        Clear-Host
        Write-Host ('  окно слишком низкое: нужно {0} строк, сейчас {1}' -f ((Get-PlanHeight) + 1), $h) -ForegroundColor Yellow
        Write-Host '  увеличьте окно (или нажмите F11), Esc: отмена' -ForegroundColor DarkGray
        Start-Sleep -Milliseconds 300
        try {
            if ([Console]::KeyAvailable) {
                if ([Console]::ReadKey($true).Key -eq 'Escape') { exit 0 }
            }
        } catch { }
    }
}

function Draw-Item($it, [bool]$focus) {
    Set-Pos $it.Col $it.Row
    if ($focus) { W '› ' -NoNewline -ForegroundColor Cyan } else { W '  ' -NoNewline }
    $fg = 'White'
    if ($it.On) {
        W '[x] ' -NoNewline -ForegroundColor Green
    } else {
        W '[ ] ' -NoNewline -ForegroundColor DarkGray
        $fg = 'DarkGray'
    }
    if ($focus) { $fg = 'Cyan' }
    W $it.Name -NoNewline -ForegroundColor $fg
    if ($it.Kind -eq 'page') { W ' ↗' -NoNewline -ForegroundColor DarkGray }
}

function Update-Counter($items, $row) {
    $on = @($items | Where-Object { $_.On }).Count
    Set-Pos 4 $row
    if ($on -eq 0) {
        Write-Host ('ничего не выбрано').PadRight(40) -NoNewline -ForegroundColor Red
    } else {
        Write-Host ('выбрано: {0} из {1}' -f $on, $items.Count).PadRight(40) -NoNewline -ForegroundColor DarkGray
    }
}

# рисует экран выбора; выбранное остаётся в $model (поле On). Возвращает $false, если нажали Esc
function Select-Items {
    $perRow = Get-PerRow
    $cellW = $global:colW + 6
    $items = New-Object System.Collections.ArrayList
    foreach ($s in $model) { foreach ($it in $s.Items) { $it.On = $false; [void]$items.Add($it) } }

    # первый показ: набор текста
    Clear-Host
    for ($i = 0; $i -lt $global:topPad; $i++) { Write-Host '' }
    $global:typeMs = 1.5
    Show-Banner
    $global:typeMs = 5
    for ($i = 0; $i -lt $global:bannerGap; $i++) { Write-Host '' }
    $secNo = 0
    foreach ($s in $model) {
        $secNo++
        $i = 0
        $rowTop = 0
        foreach ($it in $s.Items) {
            $c = $i % $perRow
            if ($c -eq 0) {
                if ($i -gt 0) { Write-Host '' }
                $rowTop = Get-Top
                if ($i -eq 0) { W ('    ' + $s.Title) -NoNewline -ForegroundColor White }
            }
            $it.Row = $rowTop
            $it.Col = $global:itemsCol + $c * $cellW
            Draw-Item $it $false
            $i++
        }
        Write-Host ''
        if ($secNo -lt $model.Count) {
            for ($g = 0; $g -lt $global:secGap; $g++) { Write-Host '' }
        }
    }
    for ($g = 0; $g -lt $global:footGap; $g++) { Write-Host '' }
    W '    ←↑↓→' -NoNewline -ForegroundColor Cyan
    W '  перемещение      ' -NoNewline -ForegroundColor DarkGray
    W 'Пробел' -NoNewline -ForegroundColor Cyan
    W '  выбрать      ' -NoNewline -ForegroundColor DarkGray
    W 'A' -NoNewline -ForegroundColor Cyan
    W '  все / ничего' -ForegroundColor DarkGray
    W '    Enter' -NoNewline -ForegroundColor Green
    W '  начать      ' -NoNewline -ForegroundColor DarkGray
    W 'Esc' -NoNewline -ForegroundColor Red
    W '  отмена      ' -NoNewline -ForegroundColor DarkGray
    W '↗' -NoNewline -ForegroundColor Cyan
    W '  откроется страница' -ForegroundColor DarkGray
    $counterRow = Get-Top
    $global:typeMs = 0

    # выбор
    try { [Console]::CursorVisible = $false } catch { }
    try { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } } catch { }
    $cur = 0
    Draw-Item $items[$cur] $true
    Update-Counter $items $counterRow
    $finish = $false
    $cancel = $false
    while (-not $finish) {
        $k = Read-Key
        $new = $cur
        switch ($k.Key) {
            'RightArrow' { if ($cur -lt ($items.Count - 1)) { $new = $cur + 1 } }
            'LeftArrow'  { if ($cur -gt 0) { $new = $cur - 1 } }
            'UpArrow' {
                $c0 = $items[$cur]
                $cand = @($items | Where-Object { $_.Row -lt $c0.Row })
                if ($cand.Count -gt 0) {
                    $r = ($cand | Measure-Object -Property Row -Maximum).Maximum
                    $best = @($cand | Where-Object { $_.Row -eq $r } | Sort-Object { [Math]::Abs($_.Col - $c0.Col) })[0]
                    $new = $items.IndexOf($best)
                }
            }
            'DownArrow' {
                $c0 = $items[$cur]
                $cand = @($items | Where-Object { $_.Row -gt $c0.Row })
                if ($cand.Count -gt 0) {
                    $r = ($cand | Measure-Object -Property Row -Minimum).Minimum
                    $best = @($cand | Where-Object { $_.Row -eq $r } | Sort-Object { [Math]::Abs($_.Col - $c0.Col) })[0]
                    $new = $items.IndexOf($best)
                }
            }
            'Spacebar' {
                $items[$cur].On = -not $items[$cur].On
                Draw-Item $items[$cur] $true
                Update-Counter $items $counterRow
            }
            'A' {
                $anyOff = @($items | Where-Object { -not $_.On }).Count -gt 0
                foreach ($it in $items) { $it.On = $anyOff }
                for ($j = 0; $j -lt $items.Count; $j++) { Draw-Item $items[$j] ($j -eq $cur) }
                Update-Counter $items $counterRow
            }
            'Enter' { if (@($items | Where-Object { $_.On }).Count -gt 0) { $finish = $true } }
            'Escape' { $cancel = $true; $finish = $true }
        }
        if ($new -ne $cur) {
            Draw-Item $items[$cur] $false
            $cur = $new
            Draw-Item $items[$cur] $true
        }
    }
    try { [Console]::CursorVisible = $true } catch { }
    return (-not $cancel)
}

# ───────── установка ─────────
function Test-Installed([string]$id) {
    $o = & $global:winget list -e --id $id --accept-source-agreements 2>&1 | Out-String
    $code = $LASTEXITCODE
    Add-Content -Path $log -Value ('=== проверка ' + $id + ' ===' + [Environment]::NewLine + $o)
    return ($code -eq 0)
}

function Fail-App($it, [string]$reason) {
    if ($it.Url) {
        Open-Url $it.Url
        $global:manual += $it.Name
        Item '>' $it.Name ($reason + ', открыта страница загрузки') Yellow
    } else {
        $global:failed += $it.Name
        Item '!' $it.Name $reason Red
    }
}

function Install-App($it, [int]$n, [int]$total) {
    $src = 'winget'
    if ($it.Id -match '^9[A-Z0-9]{11}$') { $src = 'msstore' }
    $res = Invoke-Winget ('[' + $n + '/' + $total + ']  ' + $it.Name) @('install', '-e', '--id', $it.Id, '--source', $src, '--silent', '--accept-package-agreements', '--accept-source-agreements')
    if ($res.Code -eq 0) {
        if ($src -eq 'msstore' -or (Test-Installed $it.Id)) {
            Item '+' $it.Name 'установлено' Green
        } else {
            Fail-App $it 'winget сообщил об успехе, но программа не найдена'
        }
    } elseif (@(-1978335189, -1978335135) -contains $res.Code) {
        Item '=' $it.Name 'уже установлено'
    } else {
        Fail-App $it (Get-Reason $res)
    }
}

function Open-Page($it) {
    try {
        Open-Url $it.Url
        Item '>' $it.Name 'открыта страница загрузки'
    } catch {
        $global:failed += $it.Name
        Item '!' $it.Name ('не удалось открыть ' + $it.Url) Red
    }
    Start-Sleep -Milliseconds 600
}

function Install-Office($items) {
    Step 'Office' ('[' + $items.Count + ']')
    $res = Invoke-Winget 'Office Deployment Tool' @('install', '-e', '--id', $odtId, '--source', 'winget', '--silent', '--accept-package-agreements', '--accept-source-agreements')
    if ($res.Code -eq 0) {
        Item '+' 'Office Deployment Tool' 'установлено' Green
    } elseif (@(-1978335189, -1978335135) -contains $res.Code) {
        Item '=' 'Office Deployment Tool' 'уже установлено'
    } else {
        $global:failed += 'Office'
        Item '!' 'Office Deployment Tool' (Get-Reason $res) Red
        return
    }
    $setup = @(
        (Join-Path $env:ProgramFiles 'OfficeDeploymentTool\setup.exe'),
        (Join-Path ([Environment]::GetEnvironmentVariable('ProgramFiles(x86)')) 'OfficeDeploymentTool\setup.exe')
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $setup) {
        $global:failed += 'Office'
        Item '!' 'Office' 'не найден setup.exe от Office Deployment Tool' Red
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
    [IO.File]::WriteAllLines($cfg, $xml)
    $po = Start-Process -FilePath $setup -ArgumentList @('/configure', $cfg) -PassThru
    $h = $po.Handle
    $finished = Spin 'Office: загрузка и установка, это долго' { $po.HasExited } 14400
    if (-not $finished) { try { $po.Kill() } catch { } }
    $po.WaitForExit()
    if ($po.ExitCode -eq 0) {
        Item '+' 'Office' ($names -join ', ') Green
    } else {
        $global:failed += 'Office'
        Item '!' 'Office' ('ошибка, код ' + $po.ExitCode) Red
    }
}

# ───────── запуск ─────────
if ($model.Count -eq 0) {
    Write-Host '  в списке ничего нет'
    Quit 0
}

Start-Rain 2.0
Wait-Fit
if (-not (Select-Items)) { exit 0 }

# что осталось отмеченным, в порядке категорий
$selected = @()
foreach ($s in $model) {
    $its = @($s.Items | Where-Object { $_.On })
    if ($its.Count -gt 0) { $selected += [pscustomobject]@{ Title = $s.Title; Type = $s.Type; Items = $its } }
}
$needWinget = $false
foreach ($s in $selected) {
    if ($s.Type -eq 'office') { $needWinget = $true }
    elseif (@($s.Items | Where-Object { $_.Kind -eq 'app' }).Count -gt 0) { $needWinget = $true }
}

Clear-Host
for ($i = 0; $i -lt $global:topPad; $i++) { Write-Host '' }
Show-Banner

Step 'сеть'
$online = Spin 'Подключитесь к Wi-Fi или используйте кабель' { Test-Online } 600
if (-not $online) {
    Item '!' 'интернет' 'не найден, установка невозможна' Red
    Quit 1
}
Item '+' 'интернет' 'подключено' Green

$global:failed = @()
$global:manual = @()

if ($needWinget) {
    Step 'winget'
    try {
        Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop
    } catch {
        Add-Content -Path $log -Value ('App Installer: ' + $_)
    }
    $global:winget = $null
    $found = Spin 'ищу winget' {
        $c = Get-Command winget -ErrorAction SilentlyContinue
        if ($c) { $global:winget = $c.Source; return $true }
        $w = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path $w) { $global:winget = $w; return $true }
        return $false
    } 300
    if (-not $found) {
        Item '!' 'winget' 'не найден: обновите "Установщик приложений" в Microsoft Store и запустите файл снова' Red
        Quit 1
    }
    $null = Invoke-Winget 'обновляю источники' @('source', 'update')
    $ver = (& $global:winget --version 2>$null) -join ''
    Item '+' 'winget' $ver Green
}

foreach ($s in $selected) {
    if ($s.Type -eq 'office') {
        Install-Office $s.Items
        continue
    }
    Step $s.Title ('[' + $s.Items.Count + ']')
    $n = 0
    foreach ($it in $s.Items) {
        $n++
        if ($it.Kind -eq 'page') { Open-Page $it } else { Install-App $it $n $s.Items.Count }
    }
}

Write-Host ''
Write-Host ''
if ($global:failed.Count -eq 0 -and $global:manual.Count -eq 0) {
    Write-Host '    готово' -ForegroundColor Green
} else {
    if ($global:failed.Count -gt 0) {
        Write-Host ('    не получилось: {0} ({1})' -f $global:failed.Count, ($global:failed -join ', ')) -ForegroundColor Red
    }
    if ($global:manual.Count -gt 0) {
        Write-Host ('    поставьте вручную: {0} ({1})' -f $global:manual.Count, ($global:manual -join ', ')) -ForegroundColor Yellow
    }
    Write-Host ('    подробности: ' + $log) -ForegroundColor DarkGray
}
Write-Host ''
Write-Host ('    untitled.links · {0}' -f (Get-Date).Year) -ForegroundColor DarkGray
Quit 0
#PS#
