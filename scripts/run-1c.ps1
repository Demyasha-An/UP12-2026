param(
    [string[]]$Mode = @(),
    [int]$TimeoutSec = 180,
    [string]$Tag = 'run',
    [string]$File = '',
    [string]$Src = ''
)
# Paths are resolved relative to the repository location.
$exe = @(
    'D:\1с\8.3.26.1318\bin\1cv8.exe',
    'C:\Program Files\1cv8\8.3.26.1318\bin\1cv8.exe',
    'C:\Program Files (x86)\1cv8\8.3.26.1318\bin\1cv8.exe'
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $exe) {
    $found = Get-ChildItem 'C:\Program Files\1cv8', 'C:\Program Files (x86)\1cv8', 'D:\1с', 'D:\1C', 'E:\1с', 'E:\1C' `
        -Filter '1cv8.exe' -Recurse -Depth 3 -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if ($found) { $exe = $found.FullName }
}
if (-not $exe) { throw '1cv8.exe not found: pass -Exe or install 1C platform' }
$root = Split-Path -Parent $PSScriptRoot
$base = Join-Path $root 'Исходники\База1С'
if ($Src) { $src = $Src } else { $src = Join-Path $root 'src\cf' }
$work = Join-Path $root '.work\c1'
$log = Join-Path $work "$Tag.log"
$res = Join-Path $work "$Tag.result"
New-Item -ItemType Directory -Force -Path $work | Out-Null
Remove-Item $log, $res -ErrorAction SilentlyContinue
$env:TEMP = Join-Path $root '.work\tmp'
$env:TMP = $env:TEMP
New-Item -ItemType Directory -Force -Path $env:TEMP | Out-Null

$list = New-Object System.Collections.Generic.List[string]
$list.Add('DESIGNER')
$list.Add("/F`"$base`"")
foreach ($m in $Mode) {
    if ($m -eq 'LOAD') { $list.Add('/LoadConfigFromFiles'); $list.Add("`"$src`"") }
    elseif ($m -eq 'LOADFILES') { $list.Add('/LoadConfigFromFiles'); $list.Add("`"$src`""); $list.Add('-files'); $list.Add("`"$File`"") }
    elseif ($m -eq 'UPD') { $list.Add('/UpdateDBCfg') }
    elseif ($m -eq 'CHECKMOD') { $list.Add('/CheckModules') }
    elseif ($m -eq 'DUMP') { $list.Add('/DumpConfigToFiles'); $list.Add("`"$Tag`""); $list.Add('-Format'); $list.Add('Hierarchical') }
    elseif ($m -eq 'CHECKCFG') { $list.Add('/CheckConfig') }
    else { $list.Add($m) }
}
$list.Add('/DisableStartupDialogs')
$list.Add('/N"dir"')
$list.Add('/P""')
$list.Add("/Out`"$log`"")
$list.Add("/DumpResult`"$res`"")

Write-Host ('MODE: ' + ($Mode -join ' '))
$t0 = Get-Date
$p = Start-Process -FilePath $exe -ArgumentList $list -PassThru
$finished = $p.WaitForExit($TimeoutSec * 1000)
if (-not $finished) {
    Get-Process -Name 1cv8 -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.Id -Force }
    Write-Host "TIMEOUT after $TimeoutSec s - killed"
} else {
    Write-Host ("exit={0} elapsed={1}s" -f $p.ExitCode, [math]::Round(((Get-Date) - $t0).TotalSeconds, 1))
}
if (Test-Path $res) { Write-Host "result=$(Get-Content $res)" } else { Write-Host 'no result file' }
if (Test-Path $log) { Write-Host '--- log ---'; Get-Content $log -Encoding UTF8 | Out-String -Width 160 }
if ($Mode -contains 'DUMP') { Write-Host ('dump dir: ' + $work + '\' + $Tag) }
