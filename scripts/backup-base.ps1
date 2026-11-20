# Резервная копия файловой базы 1С перед новым днём работы.
# Копия кладётся в Исходники\База1С\backup с датой в имени и фиксируется в git.
#
# Запуск (из корня проекта):
#   powershell -ExecutionPolicy Bypass -File scripts\backup-base.ps1
#
# Перед копированием закройте 1С:Предприятие и Конфигуратор: открытая база
# может быть скопирована в несогласованном состоянии.

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$base = Join-Path $root 'Исходники\База1С'
$src  = Join-Path $base '1Cv8.1CD'

if (-not (Test-Path $src)) { throw "Не найден файл базы: $src" }

$lock = Get-Process -Name '1cv8','1cv8c','1cv8s' -ErrorAction SilentlyContinue
if ($lock) { throw "Закрыта ли 1С? Найдены процессы: $($lock.ProcessName -join ', ')" }

$dir = Join-Path $base 'backup'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$stamp = Get-Date -Format 'yyyy-MM-dd'
$dst = Join-Path $dir "1Cv8_$stamp.1CD"
Copy-Item $src $dst -Force
Write-Host "Копия: $dst"

# исходники конфигурации тоже меняются каждый день — фиксируем их вместе с базой
Push-Location $root
try {
    git add -A
    $changes = git status --porcelain
    if ($changes) {
        git commit -m "База 1С: состояние на $stamp" | Out-Null
        Write-Host "Коммит: База 1С: состояние на $stamp"
    } else {
        Write-Host 'Изменений нет, коммит не нужен'
    }
} finally {
    Pop-Location
}