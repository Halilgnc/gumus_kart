@echo off
chcp 65001 >nul
echo Gümüş Kart — Android Emülatör başlatılıyor...
start "" "C:\dev\sdk\emulator\emulator.exe" -avd flutter_emulator -no-snapshot-load -dns-server 8.8.8.8
echo Android açılışı bekleniyor...
"C:\dev\sdk\platform-tools\adb.exe" wait-for-device
:boot_wait
for /f "delims=" %%b in ('"C:\dev\sdk\platform-tools\adb.exe" shell getprop sys.boot_completed 2^>nul') do set BOOT=%%b
if not "%BOOT%"=="1" (
  timeout /t 2 /nobreak >nul
  goto boot_wait
)
if exist "C:\projeler\gumushane_ulasim\build\app\outputs\flutter-apk\app-debug.apk" (
  echo Güncel Gümüş Kart APK yükleniyor...
  "C:\dev\sdk\platform-tools\adb.exe" install -r "C:\projeler\gumushane_ulasim\build\app\outputs\flutter-apk\app-debug.apk"
)
echo Gümüş Kart açılıyor...
"C:\dev\sdk\platform-tools\adb.exe" shell am start -n com.gumushane.gumushane_ulasim/.MainActivity
