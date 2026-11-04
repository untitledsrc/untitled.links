(() => {
    const root = document.getElementById('winget-gen');
    if (!root) return;

    const list = document.getElementById('winget-list');
    const out = document.getElementById('winget-script');
    const save = document.getElementById('winget-save');
    const KEY = 'untitled.links:winget';
    const FILE = 'install-apps.cmd';

    const GROUPS = [
        { key: 'base', title: 'Базовое ПО', tab: 'Базовое' },
        { key: 'office', title: 'Office', tab: 'Office' },
        { key: 'code', title: 'ПО для кода', tab: 'Код' },
        { key: 'hw', title: 'Диагностика', tab: 'Диагностика', modes: true }
    ];

    const APPS = [
        { cat: 'base', key: 'Valve.Steam', id: 'Valve.Steam', name: 'Steam' },
        { cat: 'base', key: 'Discord.Discord', id: 'Discord.Discord', name: 'Discord' },
        { cat: 'base', key: 'Telegram.TelegramDesktop', id: 'Telegram.TelegramDesktop', name: 'Telegram' },
        { cat: 'base', key: 'spotify', id: '9NCBCSZSJRSB', name: 'Spotify' },
        { cat: 'base', key: 'OBSProject.OBSStudio', id: 'OBSProject.OBSStudio', name: 'OBS Studio' },
        { cat: 'base', key: 'RARLab.WinRAR', id: 'RARLab.WinRAR', name: 'WinRAR' },
        { cat: 'base', key: '7zip.7zip', id: '7zip.7zip', name: '7-Zip' },
        { cat: 'base', key: 'AmneziaVPN.AmneziaVPN', id: 'AmneziaVPN.AmneziaVPN', name: 'Amnezia VPN' },
        { cat: 'base', key: 'Happ.Happ', id: 'Happ.Happ', name: 'Happ' },
        { cat: 'office', key: 'office-word', office: 'Word', name: 'Word' },
        { cat: 'office', key: 'office-excel', office: 'Excel', name: 'Excel' },
        { cat: 'office', key: 'office-powerpoint', office: 'PowerPoint', name: 'PowerPoint' },
        { cat: 'office', key: 'office-access', office: 'Access', name: 'Access' },
        { cat: 'code', key: 'vscode', url: 'https://code.visualstudio.com/', name: 'VS Code' },
        { cat: 'code', key: 'python', url: 'https://www.python.org/downloads/', name: 'Python' },
        { cat: 'code', key: 'pycharm', url: 'https://www.jetbrains.com/pycharm/download/', name: 'PyCharm' },
        { cat: 'code', key: 'android-studio', url: 'https://developer.android.com/studio?hl=ru', name: 'Android Studio' },
        { cat: 'code', key: 'git', url: 'https://git-scm.com/install/windows', name: 'Git' },
        { cat: 'code', key: 'nodejs', url: 'https://nodejs.org/en/download', name: 'Node.js' },
        { cat: 'base', key: 'nvidia-app', url: 'https://www.nvidia.com/en-eu/software/nvidia-app/', name: 'NVIDIA App' },
        { cat: 'base', key: 'amd-software', url: 'https://www.amd.com/en/products/software/adrenalin.html', name: 'AMD Software' },
        { cat: 'base', key: 'intel-graphics', url: 'https://www.intel.com/content/www/us/en/download/785597/intel-arc-iris-xe-graphics-windows.html', name: 'Intel Graphics' },
        { cat: 'hw', key: 'hwinfo', id: 'REALiX.HWiNFO', url: 'https://www.hwinfo.com/download/', name: 'HWiNFO' },
        { cat: 'hw', key: 'msi-afterburner', id: 'Guru3D.Afterburner', url: 'https://www.msi.com/Landing/afterburner/graphics-cards', name: 'MSI Afterburner' },
        { cat: 'hw', key: 'msi-kombustor', id: 'MSI.Kombustor.4', url: 'https://www.msi.com/Landing/kombustor', name: 'MSI Kombustor' },
        { cat: 'hw', key: 'aida64', id: 'FinalWire.AIDA64.Extreme', url: 'https://www.aida64.com/downloads', name: 'AIDA64' },
        { cat: 'hw', key: 'hd-sentinel', id: 'HDSentinel.HDSentinel', url: 'https://www.hdsentinel.com/hard_disk_sentinel_download.php', name: 'Hard Disk Sentinel' },
        { cat: 'hw', key: 'crystaldiskinfo', id: 'CrystalDewWorld.CrystalDiskInfo', url: 'https://crystalmark.info/en/software/crystaldiskinfo/', name: 'CrystalDiskInfo' }
    ];

    const HEAD = String.raw`@echo off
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

$officeProduct = 'O365HomePremRetail'
$office = @(
__OFFICE__
)

$groups = @(
__GROUPS__
)
`;

    const TAIL = String.raw`
$odtId = 'Microsoft.OfficeDeploymentTool'

$model = @()
foreach ($g in $groups) {
    $its = @()
    if ($g.Type -eq 'office') {
        foreach ($o in $office) {
            $its += [pscustomobject]@{ Kind = 'office'; Name = [string]$o; Id = ''; Url = '' }
        }
    } else {
        foreach ($entry in $g.Items) {
            $p = $entry -split '\|', 4
            if ($p[0] -eq 'page') {
                $its += [pscustomobject]@{ Kind = 'page'; Name = $p[1]; Id = ''; Url = $p[2] }
            } else {
                $nm = $p[1]
                if ($p.Count -gt 2 -and $p[2]) { $nm = $p[2] }
                $u = ''
                if ($p.Count -gt 3) { $u = $p[3] }
                $its += [pscustomobject]@{ Kind = 'app'; Name = $nm; Id = $p[1]; Url = $u }
            }
        }
    }
    if ($its.Count -eq 0) { continue }
    $model += [pscustomobject]@{ Title = $g.Title; Type = $g.Type; Items = $its }
}

$global:stepNo = 0
$frames = '|', '/', '-', '\'

function Show-Banner {
    Write-Host '                 █   ▀  █   █         █   █ ▀      █' -ForegroundColor White
    Write-Host '      █  █ █▀▀▄ ▀█▀▀ █ ▀█▀▀ █ ▄▀▀▄ ▄▀▀█   █ █ █▀▀▄ █ ▄▀ ▄▀▀▀' -ForegroundColor White
    Write-Host '      █  █ █  █  █   █  █   █ █▀▀▀ █  █   █ █ █  █ █▀▄   ▀▀▄' -ForegroundColor White
    Write-Host '       ▀▀▀ ▀  ▀   ▀▀ ▀   ▀▀ ▀  ▀▀▀  ▀▀▀ ▀ ▀ ▀ ▀  ▀ ▀  ▀ ▀▀▀' -ForegroundColor White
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
    Write-Host ('  ' + ([string]$name).PadRight(24)) -NoNewline -ForegroundColor White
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

function Write-Names([string[]]$names, [int]$indent) {
    try { $width = [Console]::WindowWidth } catch { $width = 100 }
    if ($width -le 0) { $width = 100 }
    $limit = [Math]::Max(40, $width - $indent - 4)
    $line = ''
    foreach ($n in $names) {
        $piece = $n
        if ($line) { $piece = ', ' + $n }
        if ($line -and (($line.Length + $piece.Length) -gt $limit)) {
            Write-Host ((' ' * $indent) + $line + ',') -ForegroundColor DarkGray
            $line = $n
        } else {
            $line += $piece
        }
    }
    if ($line) { Write-Host ((' ' * $indent) + $line) -ForegroundColor DarkGray }
}

function Confirm-Start {
    Clear-Host
    Write-Host ''
    Show-Banner
    Write-Host ''
    Write-Host '    будет установлено:' -ForegroundColor DarkGray
    foreach ($s in $model) {
        Write-Host ''
        Write-Host ('    ' + $s.Title) -ForegroundColor White
        $names = @($s.Items | ForEach-Object { if ($_.Kind -eq 'page') { $_.Name + ' ↗' } else { $_.Name } })
        Write-Names $names 6
    }
    Write-Host ''
    Write-Host '    ↗  откроется страница загрузки' -ForegroundColor DarkGray
    Write-Host ''
    Write-Host '    Enter' -NoNewline -ForegroundColor Green
    Write-Host '  начать      ' -NoNewline -ForegroundColor DarkGray
    Write-Host 'Esc' -NoNewline -ForegroundColor Red
    Write-Host '  отмена' -ForegroundColor DarkGray
    while ($true) {
        try { $k = [Console]::ReadKey($true) } catch { return $true }
        if ($k.Key -eq 'Enter') { return $true }
        if ($k.Key -eq 'Escape') { return $false }
    }
}

function Install-App($it, [int]$n, [int]$total) {
    $src = 'winget'
    if ($it.Id -match '^9[A-Z0-9]{11}$') { $src = 'msstore' }
    $res = Invoke-Winget ('[' + $n + '/' + $total + ']  ' + $it.Name) @('install', '-e', '--id', $it.Id, '--source', $src, '--silent', '--accept-package-agreements', '--accept-source-agreements')
    if ($res.Code -eq 0) {
        Item '+' $it.Name 'установлено' Green
    } elseif (@(-1978335189, -1978335135) -contains $res.Code) {
        Item '=' $it.Name 'уже установлено'
    } else {
        $reason = Get-Reason $res
        if ($it.Url) {
            Open-Url $it.Url
            $global:manual += $it.Name
            Item '>' $it.Name ($reason + ', открыта страница загрузки') Yellow
        } else {
            $global:failed += $it.Name
            Item '!' $it.Name $reason Red
        }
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

if ($model.Count -eq 0) {
    Write-Host '    в списке ничего нет'
    Quit 0
}

if (-not (Confirm-Start)) { exit 0 }

$needWinget = $false
foreach ($s in $model) {
    if ($s.Type -eq 'office') { $needWinget = $true }
    elseif (@($s.Items | Where-Object { $_.Kind -eq 'app' }).Count -gt 0) { $needWinget = $true }
}

Clear-Host
Write-Host ''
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

foreach ($s in $model) {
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
`;

    const DEFAULTS = ['Valve.Steam', 'Discord.Discord', 'Telegram.TelegramDesktop', 'vscode', 'git'];
    const KNOWN = new Set(APPS.map(a => a.key));

    const read = () => {
        try {
            const v = JSON.parse(localStorage.getItem(KEY));
            if (Array.isArray(v)) return v.filter(k => KNOWN.has(k));
        } catch (e) {}
        return DEFAULTS;
    };

    const write = keys => {
        try { localStorage.setItem(KEY, JSON.stringify(keys)); } catch (e) {}
    };

    const MKEY = KEY + ':mode';
    const readModes = () => {
        try {
            const v = JSON.parse(localStorage.getItem(MKEY));
            if (v && typeof v === 'object') return v;
        } catch (e) {}
        return {};
    };
    const modes = readModes();
    const isDl = a => a.id && a.url && modes[a.key] === 'dl';

    const selected = new Set(read());
    const boxes = [];

    const build = () => {
        const chosen = APPS.filter(a => selected.has(a.key));
        if (!chosen.length) return '';
        const blocks = [];
        GROUPS.forEach(group => {
            const apps = chosen.filter(a => a.cat === group.key);
            if (!apps.length) return;
            if (group.key === 'office') {
                blocks.push("    @{ Title = '" + group.title + "'; Type = 'office' }");
                return;
            }
            const items = apps.map(a => {
                if (a.id && (!a.url || isDl(a))) {
                    return "        '" + ['app', a.id, a.name].concat(a.url ? [a.url] : []).join('|') + "'";
                }
                return "        '" + ['page', a.name, a.url].join('|') + "'";
            });
            blocks.push("    @{ Title = '" + group.title + "'; Items = @(\n" + items.join('\n') + "\n    ) }");
        });
        const office = chosen.filter(a => a.office).map(a => "    '" + a.office + "'").join('\n');
        const head = HEAD.replace('__OFFICE__', () => office).replace('__GROUPS__', () => blocks.join('\n'));
        return head + TAIL;
    };

    const counters = [];

    const render = () => {
        const text = build();
        out.textContent = text || 'Ничего не выбрано';
        save.disabled = !text;
        write(Array.from(selected));
        try { localStorage.setItem(MKEY, JSON.stringify(modes)); } catch (e) {}
        counters.forEach(fn => fn());
    };

    const tabs = document.createElement('div');
    tabs.className = 'winget-tabs';
    tabs.setAttribute('role', 'tablist');
    list.appendChild(tabs);
    const panels = [];

    const activate = key => {
        panels.forEach(p => {
            const on = p.group.key === key;
            p.cols.classList.toggle('is-collapsed', !on);
            p.tab.classList.toggle('is-active', on);
            p.tab.setAttribute('aria-selected', String(on));
        });
    };

    GROUPS.forEach(group => {
        const cols = document.createElement('div');
        cols.className = group.wide ? 'winget-cols is-wide' : 'winget-cols';
        cols.setAttribute('role', 'tabpanel');
        APPS.filter(a => a.cat === group.key).forEach(app => {
            const label = document.createElement('label');
            label.className = 'winget-item';
            const input = document.createElement('input');
            input.type = 'checkbox';
            input.checked = selected.has(app.key);
            input.addEventListener('change', () => {
                if (input.checked) selected.add(app.key); else selected.delete(app.key);
                render();
            });
            const text = document.createElement('span');
            text.className = 'winget-name';
            text.textContent = app.name;
            label.append(input, text);
            const row = document.createElement('div');
            row.className = 'winget-row';
            row.appendChild(label);
            if (group.modes) {
                const mode = document.createElement('button');
                mode.type = 'button';
                mode.className = 'winget-mode';
                const paint = () => {
                    mode.textContent = isDl(app) ? 'скачать' : 'сайт';
                    mode.title = isDl(app) ? 'установит актуальную версию через winget' : 'откроет официальный сайт';
                };
                mode.addEventListener('click', () => {
                    modes[app.key] = isDl(app) ? 'site' : 'dl';
                    paint();
                    render();
                });
                paint();
                row.appendChild(mode);
            }
            cols.appendChild(row);
            boxes.push({ app, input });
        });
        const tab = document.createElement('button');
        tab.type = 'button';
        tab.className = 'winget-tab';
        tab.setAttribute('role', 'tab');
        const label = document.createElement('span');
        label.textContent = group.tab;
        const count = document.createElement('span');
        count.className = 'winget-count';
        tab.append(label, count);
        tab.addEventListener('click', () => activate(group.key));
        const apps = APPS.filter(a => a.cat === group.key);
        counters.push(() => {
            const n = apps.filter(a => selected.has(a.key)).length;
            count.textContent = n ? String(n) : '';
        });
        tabs.appendChild(tab);
        list.appendChild(cols);
        panels.push({ group, tab, cols });
    });

    activate(GROUPS[0].key);

    const setAll = on => {
        boxes.forEach(b => {
            b.input.checked = on;
            if (on) selected.add(b.app.key); else selected.delete(b.app.key);
        });
        render();
    };

    const all = document.getElementById('winget-all');
    const none = document.getElementById('winget-none');
    if (all) all.addEventListener('click', () => setAll(true));
    if (none) none.addEventListener('click', () => setAll(false));

    save.addEventListener('click', () => {
        const text = build();
        if (!text) return;
        const blob = new Blob([text.replace(/\r?\n/g, '\r\n')], { type: 'application/octet-stream' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = FILE;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        setTimeout(() => URL.revokeObjectURL(url), 1000);
    });

    render();
})();
