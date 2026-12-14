# Генератор релизного Android Upload Keystore для Google Play (kz.kineto.app)
# Запуск из корня проекта: .\scripts\generate_android_keystore.ps1

$ErrorActionPreference = "Stop"

$keytool = Get-Command keytool -ErrorAction SilentlyContinue
if (-not $keytool) {
    $candidates = @(
        "$env:JAVA_HOME\bin\keytool.exe",
        "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe",
        "C:\Program Files\Eclipse Adoptium\jdk-17*\bin\keytool.exe",
        "C:\Program Files\Java\jdk-*\bin\keytool.exe"
    )
    foreach ($pattern in $candidates) {
        $found = Get-ChildItem -Path $pattern -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) {
            $keytool = $found.FullName
            break
        }
    }
}

if (-not $keytool) {
    Write-Host "ERROR: keytool.exe не найден." -ForegroundColor Red
    Write-Host "Установите Android Studio (https://developer.android.com/studio) или OpenJDK 17 (winget install EclipseAdoptium.Temurin.17.JDK) и запустите скрипт снова." -ForegroundColor Yellow
    exit 1
}

$keytoolExe = if ($keytool -is [System.Management.Automation.CommandInfo]) { $keytool.Source } else { $keytool }
$projectRoot = Split-Path -Parent $PSScriptRoot
$keystorePath = Join-Path $projectRoot "android\app\kineto-upload-keystore.jks"
$keyPropsPath = Join-Path $projectRoot "android\key.properties"

if (Test-Path $keystorePath) {
    Write-Host "Keystore уже существует: $keystorePath" -ForegroundColor Yellow
    Write-Host "Сохраните его резервную копию в надёжном облаке — без него нельзя обновлять приложение в Google Play!" -ForegroundColor Cyan
    exit 0
}

$password = Read-Host -Prompt "Придумайте надёжный пароль для Android Upload Keystore (мин. 8 символов)" -AsSecureString
$plainPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($password)
)

if ($plainPass.Length -lt 8) {
    Write-Host "Пароль должен быть не короче 8 символов." -ForegroundColor Red
    exit 1
}

& $keytoolExe -genkey -v `
    -keystore $keystorePath `
    -storetype JKS `
    -keyalg RSA `
    -keysize 2048 `
    -validity 10000 `
    -alias kineto-upload `
    -storepass $plainPass `
    -keypass $plainPass `
    -dname "CN=Kineto Kazakhstan, OU=Mobile, O=Kineto, L=Almaty, ST=Almaty, C=KZ"

if ($LASTEXITCODE -ne 0) {
    Write-Host "Ошибка генерации keystore." -ForegroundColor Red
    exit $LASTEXITCODE
}

$propsContent = @"
storePassword=$plainPass
keyPassword=$plainPass
keyAlias=kineto-upload
storeFile=kineto-upload-keystore.jks
"@

Set-Content -Path $keyPropsPath -Value $propsContent -Encoding UTF8

Write-Host ""
Write-Host "ГОТОВО! Релизный Android Keystore создан:" -ForegroundColor Green
Write-Host "  Keystore: $keystorePath"
Write-Host "  Config:   $keyPropsPath (защищён в .gitignore)"
Write-Host ""
Write-Host "Теперь соберите релизный бандл для Google Play командой:" -ForegroundColor Cyan
Write-Host "  flutter build appbundle --release --dart-define=KINETO_SERVER_URL=wss://impulse.kineto.kz/ws"
