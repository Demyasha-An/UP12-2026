# РџР°РєРµС‚РЅС‹Рµ РєРѕРјР°РЅРґС‹ 1РЎ РґР»СЏ РїСЂРѕРµРєС‚Р° РЈРџ12(2026).
#
# РџСѓС‚Рё Рє РїСЂРѕРµРєС‚Сѓ, Р±Р°Р·Рµ Рё РїР»Р°С‚С„РѕСЂРјРµ Р±РµСЂСѓС‚СЃСЏ РёР· scripts\env.ps1, РїРѕСЌС‚РѕРјСѓ РєРѕРјР°РЅРґР°
# РѕРґРёРЅР°РєРѕРІР° РЅР° РІСЃРµС… РјР°С€РёРЅР°С….
#
# РџСЂРёРјРµСЂС‹ (РёР· РєРѕСЂРЅСЏ РїСЂРѕРµРєС‚Р°):
#   powershell -ExecutionPolicy Bypass -File scripts\1c.ps1 -Op load,update
#   powershell -ExecutionPolicy Bypass -File scripts\1c.ps1 -Op checkconfig
#   powershell -ExecutionPolicy Bypass -File scripts\1c.ps1 -Op dump -Tag check
#   powershell -ExecutionPolicy Bypass -File scripts\1c.ps1 -Op run
#
# РљСЂРёС‚РµСЂРёР№ СѓСЃРїРµС…Р° вЂ” С„Р°Р№Р» /DumpResult СЃРѕ Р·РЅР°С‡РµРЅРёРµРј 0. РљРѕРґ РІРѕР·РІСЂР°С‚Р° 1cv8.exe
# СЂР°РІРµРЅ 0 РґР°Р¶Рµ РїСЂРё РѕС€РёР±РєРµ, РїРѕСЌС‚РѕРјСѓ РЅР° РЅРµРіРѕ РЅРµ СЃРјРѕС‚СЂРёРј.

param(
    [ValidateSet('load', 'update', 'loadupdate', 'dump', 'dumpcf', 'checkconfig', 'checkmodules', 'run')]
    [string[]]$Op = @('load', 'update'),

    # РРјСЏ РїСЂРѕРіРѕРЅР°: РїРѕРґ РЅРёРј Р»РµР¶Р°С‚ Р»РѕРі, СЂРµР·СѓР»СЊС‚Р°С‚ Рё РєР°С‚Р°Р»РѕРі РІС‹РіСЂСѓР·РєРё РІ .work\c1.
    [string]$Tag = 'run',

    [int]$TimeoutSec = 300
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'env.ps1')
$e = Get-ProjectEnv

$outDir = Join-Path $e.WorkDir "c1\$Tag"
$log = Join-Path $e.WorkDir "c1\$Tag.log"
$res = Join-Path $e.WorkDir "c1\$Tag.result"
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $log) | Out-Null
Remove-Item -LiteralPath $log, $res -ErrorAction SilentlyContinue

# Р’СЂРµРјРµРЅРЅС‹Рµ С„Р°Р№Р»С‹ РїР»Р°С‚С„РѕСЂРјС‹ РґРµСЂР¶РёРј РІРЅСѓС‚СЂРё РїСЂРѕРµРєС‚Р°, С‡С‚РѕР±С‹ РЅРµ РјСѓСЃРѕСЂРёС‚СЊ РІ TEMP РїСЂРѕС„РёР»СЏ.
$env:TEMP = Join-Path $e.WorkDir 'tmp'
$env:TMP = $env:TEMP
New-Item -ItemType Directory -Force -Path $env:TEMP | Out-Null

$lock = Get-Process -Name '1cv8', '1cv8c', '1cv8s' -ErrorAction SilentlyContinue
if ($lock) { throw "1РЎ Р·Р°РїСѓС‰РµРЅР° (РїСЂРѕС†РµСЃСЃС‹: $(($lock.ProcessName | Sort-Object -Unique) -join ', ')). Р—Р°РєСЂРѕР№С‚Рµ Рё РїРѕРІС‚РѕСЂРёС‚Рµ." }

if ($Op -contains 'run') {
    Start-Process -FilePath $e.ExeThin -ArgumentList @('ENTERPRISE', "/F`"$($e.BaseDir)`"")
    Write-Host "Р—Р°РїСѓС‰РµРЅРѕ 1РЎ:РџСЂРµРґРїСЂРёСЏС‚РёРµ РЅР° Р±Р°Р·Рµ $($e.BaseDir)"
    return
}

$cli = New-Object System.Collections.Generic.List[string]
$cli.Add('DESIGNER')
$cli.Add("/F`"$($e.BaseDir)`"")

foreach ($o in $Op) {
    switch ($o) {
        'load' { $cli.Add('/LoadConfigFromFiles'); $cli.Add("`"$($e.Src)`"") }
        'update' { $cli.Add('/UpdateDBCfg') }
        'dump' { $cli.Add('/DumpConfigToFiles'); $cli.Add("`"$outDir`""); $cli.Add('-Format'); $cli.Add('Hierarchical') }
        'dumpcf' { $cli.Add('/DumpCfg'); $cli.Add("`"$outDir.cf`"") }
        'checkconfig' { $cli.Add('/CheckConfig') }
        'checkmodules' { $cli.Add('/CheckModules') }
    }
}

$cli.Add('/DisableStartupDialogs')
$cli.Add("/Out`"$log`"")
$cli.Add("/DumpResult`"$res`"")

Write-Host ("1РЎ {0} | Р±Р°Р·Р° {1}" -f $e.Version, $e.BaseDir)
Write-Host ('Р РµР¶РёРј: ' + ($Op -join ' '))

$t0 = Get-Date
$p = Start-Process -FilePath $e.Exe -ArgumentList $cli -PassThru -Wait:$false
$finished = $p.WaitForExit($TimeoutSec * 1000)
if (-not $finished) {
    Get-Process -Name '1cv8' -ErrorAction SilentlyContinue | Stop-Process -Force
    throw "РўР°Р№РјР°СѓС‚ $TimeoutSec СЃ вЂ” РїСЂРѕС†РµСЃСЃ СЃРЅСЏС‚"
}

Write-Host ("exit={0} Р·Р° {1} СЃ" -f $p.ExitCode, [math]::Round(((Get-Date) - $t0).TotalSeconds, 1))

$resultText = if (Test-Path -LiteralPath $res) { (Get-Content -LiteralPath $res -Raw -Encoding UTF8).Trim() } else { '' }
Write-Host "Р РµР·СѓР»СЊС‚Р°С‚ (/DumpResult): '$resultText'"

if (Test-Path -LiteralPath $log) {
    $logText = Get-Content -LiteralPath $log -Raw -Encoding UTF8
    if ($logText.Trim()) { Write-Host "--- Р»РѕРі ---`n$logText" }
}

if ($resultText -ne '0') { throw "РћС€РёР±РєР° 1РЎ: СЂРµР·СѓР»СЊС‚Р°С‚ $resultText (СЃРј. Р»РѕРі $log)" }
Write-Host 'Р“РѕС‚РѕРІРѕ: 0'
