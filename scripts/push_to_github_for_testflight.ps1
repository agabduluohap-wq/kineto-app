# Скрипт отправки Kineto на GitHub для автоматической сборки iPhone TestFlight через Codemagic
# Запуск: .\scripts\push_to_github_for_testflight.ps1

param(
    [string]$RepoUrl = ""
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "ERROR: Git не найден. Установите Git: https://git-scm.com/download/win" -ForegroundColor Red
    exit 1
}

if (-not $RepoUrl) {
    Write-Host ""
    Write-Host "Создайте пустой приватный репозиторий на https://github.com/new (например, kineto-app)" -ForegroundColor Cyan
    $RepoUrl = Read-Host "Вставьте HTTPS-ссылку репозитория (например https://github.com/USERNAME/kineto-app.git)"
}

$RepoUrl = $RepoUrl.Trim()
if (-not $RepoUrl) {
    Write-Host "Ссылка не указана — отмена." -ForegroundColor Yellow
    exit 1
}

$existingRemote = git remote get-url origin 2>$null
if ($LASTEXITCODE -eq 0 -and $existingRemote) {
    git remote set-url origin $RepoUrl
} else {
    git remote add origin $RepoUrl
}

# Коммитим свежие изменения, если появились после инициализации
$dirty = git status --porcelain
if ($dirty) {
    git add -A
    git commit -m "chore: prepare Kineto iPhone TestFlight release"
}

Write-Host "Отправляем ветку main на GitHub..." -ForegroundColor Cyan
git push -u origin main

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "ГОТОВО! Код на GitHub." -ForegroundColor Green
    Write-Host "Теперь откройте https://codemagic.io -> Add application -> выберите репозиторий -> Start build (ios-testflight)!" -ForegroundColor Cyan
}
