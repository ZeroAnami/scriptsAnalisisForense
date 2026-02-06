@echo off
setlocal EnableDelayedExpansion
rem ===============================================================
rem  collect_53.cmd – Evidencias 5.3 INCIBE  (Win 10/11 100 % portable)
rem  • TODOS los .exe se llaman desde la ruta indicada en %saveDrive%
rem  • NO se toca %PATH%
rem ===============================================================

:: --------- Comprobación de %saveDrive% --------------------------
set "currentDrive=%~d0"
echo Unidad de ejecución actual: %currentDrive%
echo.

set "BIN=%currentDrive%\Windows10\pendriveAutomatizacion\tools"        :: carpeta donde residen TODOS los .exe portables
set "USERS_ROOT=%SystemDrive%\Users"   
:: Comprobar privilegios de administrador
%BIN%\net session >nul 2>&1
if errorlevel 1 (
    echo Este script requiere privilegios de Administrador.
    echo Haga clic derecho sobre el .bat y seleccione "Ejecutar como administrador".
    pause
    endlocal
    exit /b
)

REM ————————————————————————————
REM Pedir la letra y limpiarla
REM ————————————————————————————
:askDrive
set /p "saveLetter=¿En qué unidad quieres guardar el resultado? (solo letra, ej: D) "
echo.

REM Eliminar cualquier caracter que no sea letra A–Z (por si incluyen ":" o "\")
for /f "tokens=1 delims=:.\\" %%L in ("%saveLetter%") do set "saveLetter=%%L"

REM Forzar mayúscula (opcional, pero ayuda con la validación)
for %%L in (%saveLetter%) do set "saveLetter=%%~L"
set "saveLetter=%saveLetter:A=a%"
set "saveLetter=%saveLetter:B=b%"
REM ...repite para C, D, E... o quita si no crees que meta minúsculas.

REM ————————————————————————————
REM Formar la unidad con ":" y validar existencia
REM ————————————————————————————
set "saveDrive=%saveLetter%:"
echo Comprobando existencia de %saveDrive%\ ...
if not exist "%saveDrive%\" (
    echo Error: la unidad "%saveDrive%" no existe o no está montada. Inténtalo de nuevo.
    echo.
    goto askDrive
)



:: --------- 0. Timestamp y carpeta raíz --------------------------
for /f "tokens=1-4 delims=/.- " %%a in ("%date%") do (
    set "DD=%%a" & set "MM=%%b" & set "YY=%%c"
)
for /f "tokens=1-3 delims=:." %%a in ("%time%") do (
    set "HH=%%a" & set "NN=%%b"
)
set "STAMP=%DD%_%MM%_%YY%_%HH%_%NN%"
set "BASE=%saveDrive%\resultadoAutomatizacion_volatil\%STAMP%"
md "%BASE%" 2>nul

:: --------- Carpetas por sección 5.3 -----------------------------
for %%# in (01_fecha_hora 02_memoria 03_procesos 04_red 05_registro ^
            06_passwords 07_cache 08_arboles 09_hist_cmd 10_screenshot ^
            11_portapapeles 12_hist_internet 13_busquedas 14_cookies ^
            15_bitlocker 16_unidades_mapeadas 17_compartidas 18_grabaciones) do (
    md "%BASE%\%%#" 2>nul
)

:: === 5.3.1 Fecha y hora ==========================================
echo COMENZANDO FECHA/HORA 5.3.1 - 01_fecha_hora
(
  echo ==== FECHA/HORA INICIO ====
  date /t
  time /t
) >"%BASE%\01_fecha_hora\inicio.txt"
echo FIN FECHA/HORA 5.3.1 - 01_fecha_hora

:: === 5.3.5 Contraseñas ===========================================
echo COMENZANDO PASSWORDS 5.3.5 - 06_passwords
:: Va primero por lanzar una interfaz de usuario y exportar las contraseñas manualmente
if exist "%BIN%\netpass-x64\netpass.exe" (
  "%BIN%\netpass-x64\netpass.exe" /stext "%BASE%\06_passwords\passwords.txt" /quit
) else (
  echo netpass.exe ausente o bloqueado por el AV >"%BASE%\06_passwords\_NO_EJECUTADO.txt"
)
echo FIN PASSWORDS 5.3.5 - 06_passwords

:: === 5.3.2 Volcado de memoria & procesos =========================
echo COMENZANDO MEMORIA 5.3.2 - 02_memoria
"%currentDrive%\Windows10\pendriveAutomatizacion\Comae-Toolkit-v20230117\x64\DumpIt.exe" /OUTPUT "%BASE%\02_memoria\memoria.raw" /QUIET /NOLYTICS
echo FIN MEMORIA 5.3.2 - 02_memoria

echo COMENZANDO PROCESOS 5.3.2 - 03_procesos
"%BIN%\System32\tasklist.exe"   /v  >"%BASE%\03_procesos\procesos.txt"
"%BIN%\System32\sc.exe"         query >"%BASE%\03_procesos\servicios.txt"
"%BIN%\System32\query.exe"      user  >"%BASE%\03_procesos\usuarios_sesion.txt"
"%BIN%\System32\net.exe"        user  >"%BASE%\03_procesos\cuentas_locales.txt"
echo FIN PROCESOS 5.3.2 - 03_procesos

:: === 5.3.3 Red ===================================================
echo COMENZANDO RED 5.3.3 - 04_red
"%BIN%\System32\ipconfig.exe" /all              >"%BASE%\04_red\ipconfig_all.txt"
"%BIN%\System32\nbtstat.exe"  -S               >"%BASE%\04_red\nbtstat_sesiones.txt"
"%BIN%\System32\net.exe"      file             >"%BASE%\04_red\net_file.txt"
"%BIN%\System32\netstat.exe"  -ano             >"%BASE%\04_red\netstat_ano.txt"
"%BIN%\System32\netstat.exe"  -anob            >"%BASE%\04_red\netstat_anob.txt"
"%BIN%\System32\ipconfig.exe" /displaydns      >"%BASE%\04_red\dns_cache.txt"
"%BIN%\System32\arp.exe"      -a               >"%BASE%\04_red\arp_cache.txt"
::"%BIN%\tshark.exe" -i "Ethernet" -a duration:60   -w "%BASE%\04_red\captura.pcap"
set "IFLIST="
for /f "tokens=1 delims=." %%I in ('"%BIN%\tshark.exe" -D') do (
    set "IFLIST=!IFLIST! -i %%I"
)
"%BIN%\tshark.exe" !IFLIST! -a duration:60 ^ -w "%BASE%\04_red\captura.pcap"
echo FIN RED 5.3.3 - 04_red

:: === 5.3.4 Registro ==============================================
echo COMENZANDO REGISTRO 5.3.4 - 05_registro
for %%H in (HKCR HKCU HKLM HKU HKCC) do (
  "%BIN%\reg.exe" export %%H "%BASE%\05_registro\%%H.reg" /y
)
"%BIN%\reg.exe"  query "HKLM\SYSTEM\CurrentControlSet\Enum\USBSTOR" /s ^
  >"%BASE%\05_registro\usbstor.txt"
"%BIN%\netsh.exe" wlan show profiles ^
  >"%BASE%\05_registro\wifi_perfiles.txt"
"%BIN%\reg.exe"  query "HKLM\SOFTWARE\Microsoft\Security Center" /s ^
  >"%BASE%\05_registro\security_center.txt"
"%BIN%\netsh.exe" advfirewall show allprofiles ^
  >"%BASE%\05_registro\firewall_cfg.txt"
"%BIN%\reg.exe"  query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"  >"%BASE%\05_registro\run_hklm.txt"
"%BIN%\reg.exe"  query "HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"  >"%BASE%\05_registro\run_hkcu.txt"
"%BIN%\reg.exe"  query "HKCR\*\shell" /s                                     >"%BASE%\05_registro\ext_shell.txt"
"%BIN%\reg.exe"  query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Browser Helper Objects" /s ^
  >"%BASE%\05_registro\bho.txt"
"%BIN%\reg.exe"  query "HKCU\Software\Microsoft\Windows\Shell\MuiCache" /s ^
  >"%BASE%\05_registro\muicache.txt"
"%BIN%\reg.exe"  query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\OpenSavePidlMRU" /s ^
  >"%BASE%\05_registro\opensavemru.txt"
"%BIN%\reg.exe"  query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs" /s ^
  >"%BASE%\05_registro\recentdocs.txt"
"%BIN%\wmic.exe" product get name,version /format:table ^
  >"%BASE%\05_registro\software_instalado.txt"
echo FIN REGISTRO 5.3.4 - 05_registro

:: === 5.3.6 Caché navegadores =====================================
echo COMENZANDO CACHE 5.3.6 - 07_cache
"%BIN%\robocopy.exe" "%LocalAppData%\Microsoft\Edge\User Data\Default\Cache"  "%BASE%\07_cache\edge"   /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
"%BIN%\robocopy.exe" "%LocalAppData%\Google\Chrome\User Data\Default\Cache"   "%BASE%\07_cache\chrome" /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
echo FIN CACHE 5.3.6 - 07_cache

:: === 5.3.7 Árbol directorios =====================================
echo COMENZANDO ARBOL 5.3.7 - 08_arboles
dir C:\ /a /s >"%BASE%\08_arboles\arbol_c.txt"
echo FIN ARBOL 5.3.7 - 08_arboles

:: === 5.3.8 Historial CMD =========================================
echo COMENZANDO HISTORIAL CMD 5.3.8 - 09_hist_cmd
"%BIN%\doskey" /history >"%BASE%\09_hist_cmd\historial_cmd.txt"
echo FIN HISTORIAL CMD 5.3.8 - 09_hist_cmd

:: === 5.3.9 Captura de pantalla ===================================
echo COMENZANDO SCREENSHOT 5.3.9 - 10_screenshot
"%BIN%\powershell.exe" -NoLogo -WindowStyle Hidden -Command ^
 "Add-Type -AssemblyName System.Windows.Forms;Add-Type -AssemblyName System.Drawing;$b=[System.Drawing.Bitmap]::new([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width,[System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height);$g=[System.Drawing.Graphics]::FromImage($b);$g.CopyFromScreen(0,0,0,0,$b.Size);$b.Save('%BASE%\10_screenshot\screenshot.png');"
echo FIN SCREENSHOT 5.3.9 - 10_screenshot

:: === 5.3.10 Portapapeles =========================================
echo COMENZANDO PORTAPAPELES 5.3.10 - 11_portapapeles
"%BIN%\powershell.exe" -NoLogo -Command "Get-Clipboard -Raw" >"%BASE%\11_portapapeles\clipboard.txt" 2>nul
echo FIN PORTAPAPELES 5.3.10 - 11_portapapeles

:: === 5.3.11 Historial Internet ===================================
echo COMENZANDO HISTORIAL INTERNET 5.3.11 - 12_hist_internet
for /d %%U in ("%USERS_ROOT%\*") do (
    set "USR=%%~nU"
    echo Carpeta encontrada:  %%U
    echo Nombre de usuario:   !USR!

    if /I "!USR!"=="Public" (
        echo   · Omitiendo Public
    ) else (
        "%BIN%\robocopy.exe" "%%U\AppData\Local\Microsoft\Edge\User Data\Default"  "%BASE%\12_hist_internet\%%~nU" "History" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
        "%BIN%\robocopy.exe" "%%U\AppData\Local\Google\Chrome\User Data\Default"   "%BASE%\12_hist_internet\%%~nU" "History" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
    )
)
::"%BIN%\robocopy.exe" "%LocalAppData%\Microsoft\Edge\User Data\Default"  "%BASE%\12_hist_internet" "History" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
::"%BIN%\robocopy.exe" "%LocalAppData%\Google\Chrome\User Data\Default"   "%BASE%\12_hist_internet" "History" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
echo FIN HISTORIAL INTERNET 5.3.11 - 12_hist_internet

:: === 5.3.12 Últimas búsquedas ====================================
echo COMENZANDO BUSQUEDAS 5.3.12 - 13_busquedas
"%BIN%\robocopy.exe" "%AppData%\Microsoft\Windows\Recent\CustomDestinations" ^
  "%BASE%\13_busquedas" /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
echo FIN BUSQUEDAS 5.3.12 - 13_busquedas

:: === 5.3.13 Cookies ==============================================
echo COMENZANDO COOKIES 5.3.13 - 14_cookies
for /d %%U in ("%USERS_ROOT%\*") do (
    set "USR=%%~nU"
    echo Carpeta encontrada:  %%U
    echo Nombre de usuario:   !USR!

    if /I "!USR!"=="Public" (
        echo   · Omitiendo Public
    ) else (
        "%BIN%\robocopy.exe" "%%U\AppData\Local\Microsoft\Edge\User Data\Default\Network"  "%BASE%\14_cookies\%%~nU" "Cookies" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
        "%BIN%\robocopy.exe" "%%U\AppData\Local\Google\Chrome\User Data\Default\Network"   "%BASE%\14_cookies\%%~nU" "Cookies" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
    )
)
echo FIN COOKIES 5.3.13 - 14_cookies

:: === 5.3.14 BitLocker ============================================
echo COMENZANDO BITLOCKER 5.3.14 - 15_bitlocker
"%BIN%\manage-bde.exe" -status >"%BASE%\15_bitlocker\bitlocker_status.txt"
echo FIN BITLOCKER 5.3.14 - 15_bitlocker

:: === 5.3.15 Unidades mapeadas ====================================
echo COMENZANDO UNIDADES MAPEADAS 5.3.15 - 16_unidades_mapeadas
"%BIN%\System32\net.exe" use   >"%BASE%\16_unidades_mapeadas\unidades_mapeadas.txt"
echo FIN UNIDADES MAPEADAS 5.3.15 - 16_unidades_mapeadas

:: === 5.3.16 Carpetas compartidas =================================
echo COMENZANDO CARPETAS COMPARTIDAS 5.3.16 - 17_compartidas
"%BIN%\System32\net.exe" share >"%BASE%\17_compartidas\carpetas_compartidas.txt"
echo FIN CARPETAS COMPARTIDAS 5.3.16 - 17_compartidas

:: === 5.3.17 Grabaciones pendientes ===============================
echo COMENZANDO GRABACIONES 5.3.17 - 18_grabaciones
dir "%UserProfile%\AppData\Local\Microsoft\Windows\Burn" >"%BASE%\18_grabaciones\grabaciones_pendientes.txt"
echo FIN GRABACIONES 5.3.17 - 18_grabaciones

:: --------- Cierre: fecha y hora ----------------------------------
echo COMENZANDO FECHA/HORA FIN 5.3.1 - 01_fecha_hora
(
  echo ==== FECHA/HORA FIN ====
  date /t
  time /t
) >"%BASE%\01_fecha_hora\fin.txt"
echo FIN FECHA/HORA FIN 5.3.1 - 01_fecha_hora

echo.
echo Recolección 5.3 completada. Resultado en: %BASE%
pause
endlocal
exit /b 0
