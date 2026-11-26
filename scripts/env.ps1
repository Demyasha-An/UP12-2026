# Окружение проекта УП12(2026) на текущей машине.
#
# Скрипты проекта не должны знать, на каком компьютере их запускают: пути к
# проекту, к файловой базе и к платформе 1С определяются здесь один раз.
#
# Использование из другого скрипта:
#   . (Join-Path $PSScriptRoot 'env.ps1')
#   $env1c = Get-ProjectEnv
#   & $env1c.Exe DESIGNER "/F$($env1c.BaseDir)" ...
#
# Проверка окружения вручную:
#   powershell -ExecutionPolicy Bypass -File scripts\env.ps1

$ErrorActionPreference = 'Stop'

function Get-ProjectRoot {
    param([string]$ScriptsDir = $PSScriptRoot)
    return (Split-Path -Parent $ScriptsDir)
}

function Find-PlatformExe {
    <#
    Ищет 1cv8.exe по всем известным местам установки, свежую версию первой.
    Порядок: переменная окружения ONEC_BIN, затем стандартные каталоги.
    #>
    param([switch]$ThinClient)

    $name = if ($ThinClient) { '1cv8c.exe' } else { '1cv8.exe' }

    if ($env:ONEC_BIN) {
        $direct = Join-Path $env:ONEC_BIN $name
        if (Test-Path -LiteralPath $direct) { return $direct }
    }

    $roots = @(
        'C:\Program Files\1cv8',
        'C:\Program Files (x86)\1cv8',
        'D:\1с', 'D:\1С', 'E:\1с', 'E:\1С'
    )

    $found = foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^\d+(\.\d+)+$' } |
            Sort-Object { [version]($_.Name) } -Descending |
            ForEach-Object { Join-Path $_.FullName "bin\$name" }
    }

    foreach ($candidate in $found) {
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }

    throw "Не найден $name. Укажите каталог bin платформы в переменной окружения ONEC_BIN."
}

function Get-ProjectEnv {
    param([string]$ProjectRoot)

    if (-not $ProjectRoot) { $ProjectRoot = Get-ProjectRoot }

    $baseDir = Join-Path $ProjectRoot 'Исходники\База1С'
    $exe = Find-PlatformExe

    [pscustomobject]@{
        Root        = $ProjectRoot
        Src         = Join-Path $ProjectRoot 'src\cf'
        BaseDir     = $baseDir
        BaseFile    = Join-Path $baseDir '1Cv8.1CD'
        WorkDir     = Join-Path $ProjectRoot '.work'
        BackupDir   = Join-Path $baseDir 'backup'
        Exe         = $exe
        ExeThin     = Find-PlatformExe -ThinClient
        Version     = (Get-Item -LiteralPath $exe).VersionInfo.FileVersion
        Machine     = $env:COMPUTERNAME
    }
}

# Запуск напрямую: печатаем окружение, чтобы видеть, что найдено на этой машине.
if ($MyInvocation.InvocationName -ne '.') {
    $env1c = Get-ProjectEnv
    $env1c | Format-List
}