# Membuat kunci tanda tangan release FinLix (sekali saja).
#
# Jalankan dari folder finlix:
#   powershell -ExecutionPolicy Bypass -File android\buat-kunci-rilis.ps1
#
# Hasilnya (keduanya tidak ikut git):
#   android\app\finlix-release.jks   kunci
#   android\key.properties           letak kunci dan passwordnya, dibaca build.gradle.kts

$ErrorActionPreference = 'Stop'

$androidDir = $PSScriptRoot
$jks = Join-Path $androidDir 'app\finlix-release.jks'
$props = Join-Path $androidDir 'key.properties'

if ((Test-Path $jks) -or (Test-Path $props)) {
    Write-Host 'Kunci sudah ada. Tidak ada yang diubah.' -ForegroundColor Yellow
    Write-Host "  $jks"
    Write-Host "  $props"
    Write-Host 'Jangan dihapus: tanpa kunci ini, aplikasi yang terpasang tidak bisa diperbarui.'
    exit 1
}

# keytool ikut terpasang bersama Android Studio atau JDK.
$candidates = @()
if ($env:JAVA_HOME) { $candidates += (Join-Path $env:JAVA_HOME 'bin\keytool.exe') }
$candidates += 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
$candidates += (Join-Path $env:LOCALAPPDATA 'Programs\Android Studio\jbr\bin\keytool.exe')
$onPath = Get-Command keytool.exe -ErrorAction SilentlyContinue
if ($onPath) { $candidates += $onPath.Source }
$keytool = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $keytool) {
    Write-Host 'keytool tidak ditemukan. Jalankan "flutter doctor -v", lihat baris "Java binary at",' -ForegroundColor Red
    Write-Host 'lalu set JAVA_HOME ke folder di atas \bin\java dan ulangi.' -ForegroundColor Red
    exit 1
}

function Read-Plain([string]$prompt) {
    $secure = Read-Host $prompt -AsSecureString
    return (New-Object System.Net.NetworkCredential('', $secure)).Password
}

Write-Host 'Buat password untuk kunci ini. Huruf dan angka saja, minimal 8.'
Write-Host 'Ketikan tidak terlihat di layar, itu normal.'
while ($true) {
    $pass = Read-Plain 'Password'
    if ($pass -cnotmatch '^[A-Za-z0-9]{8,}$') {
        Write-Host 'Harus huruf dan angka saja, minimal 8 karakter.' -ForegroundColor Yellow
        continue
    }
    if ($pass -cne (Read-Plain 'Ulangi password')) {
        Write-Host 'Tidak sama, coba lagi.' -ForegroundColor Yellow
        continue
    }
    break
}

$env:FINLIX_KEY_PASS = $pass
try {
    & $keytool -genkeypair -keystore $jks -storetype PKCS12 -alias finlix `
        -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=FinLix' `
        -storepass:env FINLIX_KEY_PASS -keypass:env FINLIX_KEY_PASS
    if ($LASTEXITCODE -ne 0) { throw "keytool gagal (kode $LASTEXITCODE)" }
} finally {
    Remove-Item Env:FINLIX_KEY_PASS
}

# Tanpa BOM, karena Gradle akan membaca BOM sebagai bagian dari nama kunci pertama.
$text = "storePassword=$pass`nkeyPassword=$pass`nkeyAlias=finlix`nstoreFile=finlix-release.jks`n"
[System.IO.File]::WriteAllText($props, $text, (New-Object System.Text.ASCIIEncoding))

Write-Host ''
Write-Host 'Selesai.' -ForegroundColor Green
Write-Host "  $jks"
Write-Host "  $props"
Write-Host ''
Write-Host 'PENTING: salin kedua file itu ke tempat aman (misalnya flashdisk atau Drive pribadi).'
Write-Host 'Kalau hilang, pembaruan berikutnya hanya bisa dipasang dengan menghapus aplikasi dulu.'
Write-Host ''
Write-Host 'Pemasangan pertama dengan kunci baru:'
Write-Host '  1. Di HP: Profil > Backup, dan pastikan filenya ada di luar aplikasi.'
Write-Host '  2. flutter build apk --release'
Write-Host '  3. Hapus FinLix lama dari HP, pasang APK baru, lalu Pulihkan backup.'
