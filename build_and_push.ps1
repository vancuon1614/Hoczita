# Script tu dong build APK va push Git tren o C cho HocZiTa
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "  HOCZITA: BAT DAU BUILD APK VA PUSH GIT (HOAN TOAN O C)" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""

Set-Location "C:\Personal\HocZiTa"

Write-Host "[1/3] Dang build file APK Release..." -ForegroundColor Yellow
flutter build apk --release --android-skip-build-dependency-validation
if ($LASTEXITCODE -ne 0) {
    Write-Host "[LOI] Build APK that bai!" -ForegroundColor Red
    Read-Host "Nhan Enter de thoat..."
    exit $LASTEXITCODE
}

Write-Host "`n[THANH CONG] File APK Release da duoc build tai:" -ForegroundColor Green
Write-Host "C:\Personal\HocZiTa\build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor Green
Copy-Item "C:\Personal\HocZiTa\build\app\outputs\flutter-apk\app-release.apk" "C:\Personal\HocZiTa\build\app\outputs\flutter-apk\NVC_HZT_2610.apk" -Force
Copy-Item "C:\Personal\HocZiTa\build\app\outputs\flutter-apk\app-release.apk" "C:\Personal\HocZiTa\NVC_HZT_2610.apk" -Force
Write-Host "Da tao ban sao APK voi ten NVC_HZT_2610.apk tai thu muc goc va flutter-apk!`n" -ForegroundColor Green

Write-Host "[2/3] Dang commit code len Git..." -ForegroundColor Yellow
git add .
git commit -m "fix: responsive game ui for all aspect ratios, safe riverpod cleanup, and stable build config"

Write-Host "`n[3/3] Dang push len GitHub (origin/main)..." -ForegroundColor Yellow
git push origin main
if ($LASTEXITCODE -ne 0) {
    Write-Host "[LOI] Git push that bai!" -ForegroundColor Red
    Read-Host "Nhan Enter de thoat..."
    exit $LASTEXITCODE
}

Write-Host "`n========================================================" -ForegroundColor Green
Write-Host "  HOAN TAT 100%: DA CAP NHAT APK VA PUSH LEN GIT XONG!" -ForegroundColor Green
Write-Host "========================================================" -ForegroundColor Green
Write-Host ""
Read-Host "Nhan Enter de hoan tat..."
