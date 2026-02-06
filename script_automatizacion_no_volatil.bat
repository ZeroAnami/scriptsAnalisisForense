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
set "BASE=%saveDrive%\resultadoAutomatizacion_no_volatil\%STAMP%"
md "%BASE%" 2>nul

:: --------- Carpetas por sección 5.3 -----------------------------
for %%# in (01_fecha_hora 02_volcado_disco 03_mbr 04_mft 05_sistinfo ^
            06_tareas 07_impresos 08_variables 09_logs 10_pst_ost ^
            11_prefetch 12_papelera 13_hosts 14_unsigned 15_lnk) do (
    md "%BASE%\%%#" 2>nul
)

:: === 5.3.1 Fecha y hora ==========================================
(
  echo ==== FECHA/HORA INICIO ====
  date /t
  time /t
) >"%BASE%\01_fecha_hora\inicio.txt"
echo COMENZANDO MBR 5.4.2 - 03_mbr
:: 4. 5.4.2 MBR (sector 0)
if exist "%BIN%\MBRUtil\MBRutil.exe" (
  "%BIN%\MBRUtil\MBRutil.exe" /S="%BASE%\03_mbr\mbr.dat"
) else if exist "%BIN%\dd.exe" (
  "%BIN%\dd.exe" if=\\.\PhysicalDrive0 of="%BASE%\03_mbr\mbr.dat" bs=512 count=1
) else (
  echo Sin mbrutil ni dd >"%BASE%\03_mbr\_NO_MBR.txt"
)
echo FIN MBR 5.4.2 - 03_mbr
echo COMENZANDO MFT 5.4.3 - 04_mft
:: 5. 5.4.3 MFT
if exist "%BIN%\MFTECmd\MFTECmd.exe" (
  "%BIN%\dotnet\dotnet.exe" "%BIN%\MFTECmd\MFTECmd.dll" -f C:\$MFT --csv "%BASE%\04_mft"
) else (
    echo Sin MFTECmd.exe >"%BASE%\04_mft\_NO_MFT.txt"
)
echo FIN MFT 5.4.3 - 04_mft
echo COMENZANDO SISTINFO 5.4.4 - 05_sistinfo
:: 6. 5.4.4 Información del sistema
"%BIN%\System32\systeminfo.exe"          > "%BASE%\05_sistinfo\systeminfo.txt"
"%BIN%\System32\wbem\wmic.exe" qfe get HotFixID,InstalledOn /format:table > "%BASE%\05_sistinfo\hotfixes.txt"
"%BIN%\dxdiag.exe" /t "%BASE%\05_sistinfo\dxdiag.txt"
echo FIN SISTINFO 5.4.4 - 05_sistinfo
echo COMENZANDO TAREAS 5.4.5 - 06_tareas
:: 7. 5.4.5 Tareas programadas
"%BIN%\System32\schtasks.exe"   >"%BASE%\06_tareas\tareas.txt"
if exist "%WinDir%\Tasks" (
  "%BIN%\robocopy.exe" "%WinDir%\Tasks" "%BASE%\06_tareas\tasks_xml" /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
)
if exist "%WinDir%\schedlgu.txt" (
  "%BIN%\robocopy.exe" "%WinDir%" "%BASE%\06_tareas" "schedlgu.txt" /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
)
echo FIN TAREAS 5.4.5 - 06_tareas
echo COMENZANDO IMPRESOS 5.4.6 - 07_impresos

:: 8. 5.4.6 Ficheros impresos (.SPL/.SHD)
if exist "%SystemRoot%\System32\spool\printers" (
  "%BIN%\robocopy.exe" "%SystemRoot%\System32\spool\printers" "%BASE%\07_impresos" /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
) else (
  echo Sin carpeta spool >"%BASE%\07_impresos\_SIN_SPOOL.txt"
)
echo FIN IMPRESOS 5.4.6 - 07_impresos
echo COMENZANDO VARIABLES 5.4.7 - 08_variables

:: 9. 5.4.7 Variables de entorno
set >"%BASE%\08_variables\env_all.txt"
path >"%BASE%\08_variables\path.txt"
echo FIN VARIABLES 5.4.7 - 08_variables
echo COMENZANDO LOGS 5.4.8 - 09_logs

:: 10. 5.4.8 Logs del sistema
"%BIN%\wevtutil.exe" el >"%BASE%\09_logs\lista_logs.txt"
for /f "delims=" %%L in ('"%BIN%\wevtutil.exe" el') do "%BIN%\wevtutil.exe" epl "%%L" "%BASE%\09_logs\%%L.evtx" 2>nul
if exist "%WinDir%\WindowsUpdate.log"  %BIN%\System32\copy.exe "%WinDir%\WindowsUpdate.log"  "%BASE%\09_logs\" >nul
if exist "%SystemRoot%\System32\LogFiles\Firewall\pfirewall.log" %BIN%\System32\copy.exe "%SystemRoot%\System32\LogFiles\Firewall\pfirewall.log" "%BASE%\09_logs\" >nul
echo FIN LOGS 5.4.8 - 09_logs
echo COMENZANDO PST/OST 5.4.9 - 10_pst_ost

:: 11. 5.4.9 Archivos PST/OST
if exist "%UserProfile%\AppData\Local\Microsoft\Outlook" (
    "%BIN%\robocopy.exe" "%UserProfile%\AppData\Local\Microsoft\Outlook" "%BASE%\10_pst_ost" *.pst *.ost /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
) else (
    echo No se encontró la carpeta de Outlook en %UserProfile%\AppData\Local\Microsoft\Outlook >"%BASE%\10_pst_ost\_NO_OUTLOOK.txt"
)
echo FIN PST/OST 5.4.9 - 10_pst_ost
echo COMENZANDO PREFETCH 5.4.10 - 11_prefetch

:: 12. 5.4.10 Prefetch
"%BIN%\robocopy.exe" "%WinDir%\Prefetch" "%BASE%\11_prefetch" *.pf /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
echo FIN PREFETCH 5.4.10 - 11_prefetch
echo COMENZANDO PAPELERA 5.4.11 - 12_papelera

:: 13. 5.4.11 Papelera de reciclaje
"%BIN%\robocopy.exe" "%SystemDrive%\$Recycle.Bin" "%BASE%\12_papelera" /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP
echo FIN PAPELERA 5.4.11 - 12_papelera
echo COMENZANDO HOSTS 5.4.12 - 13_hosts

:: 14. 5.4.12 Fichero hosts
type "%SystemRoot%\System32\drivers\etc\hosts" >"%BASE%\13_hosts\hosts.txt"
echo FIN HOSTS 5.4.12 - 13_hosts
echo COMENZANDO EJECUTABLES NO FIRMADOS 5.4.13 - 14_unsigned

:: 15. 5.4.13 Ejecutables NO firmados (sigcheck)
if exist "%BIN%\sigcheck.exe" (
  "%BIN%\sigcheck.exe" -ct -h "%SystemRoot%"          >"%BASE%\14_unsigned\unsigned_win.txt"
  "%BIN%\sigcheck.exe" -ct -h "%SystemRoot%\System32" >"%BASE%\14_unsigned\unsigned_sys32.txt"
) else (
  echo sigcheck.exe ausente >"%BASE%\14_unsigned\_NO_SIGCHECK.txt"
)
echo FIN EJECUTABLES NO FIRMADOS 5.4.13 - 14_unsigned
echo COMENZANDO LNK 5.4.14 - 15_lnk

:: 16. 5.4.14 Ficheros LNK
:: CODIGO LENTO
::if exist "%BIN%\LECmd\LECmd.exe" (
::    "%BIN%\LECmd\LECmd.exe" -d C:\ --csv "%BASE%\15_lnk" -q
::) else (
::    echo LECmd.exe ausente >"%BASE%\15_lnk\_NO_LNK.txt"
::)
set "USERS_ROOT=%SystemDrive%\Users"

echo Verificando rutas:
echo BIN=%BIN%
echo BASE=%BASE%
echo USERS_ROOT=%USERS_ROOT%
echo.

for /d %%U in ("%USERS_ROOT%\*") do (
    set "UserProfileDir=%%U"
    set "UserName=%%~nxU"

    if /I "!UserName!" neq "Public" (
        REM Jump Lists
        set "JumpListAutoDir=!UserProfileDir!\AppData\Roaming\Microsoft\Windows\Recent\AutomaticDestinations"
        set "JumpListCustomDir=!UserProfileDir!\AppData\Roaming\Microsoft\Windows\Recent\CustomDestinations"

        if exist "!JumpListAutoDir!" (
            mkdir "%BASE%\15_lnk\!UserName!_AutomaticDestinations" >nul 2>&1
            %BIN%\robocopy "!JumpListAutoDir!" "%BASE%\15_lnk\!UserName!_AutomaticDestinations" /E /COPYALL /R:0 /W:0 /NP /NFL /NDL /NJH /NJS
        )
        if exist "!JumpListCustomDir!" (
            mkdir "%BASE%\15_lnk\!UserName!_CustomDestinations" >nul 2>&1
            %BIN%\robocopy "!JumpListCustomDir!" "%BASE%\15_lnk\!UserName!_CustomDestinations" /E /COPYALL /R:0 /W:0 /NP /NFL /NDL /NJH /NJS
        )

        REM LNK files in Recent folder
        set "RecentDir=!UserProfileDir!\AppData\Roaming\Microsoft\Windows\Recent"
        if exist "!RecentDir!" (
            mkdir "%BASE%\15_lnk\!UserName!_RecentLNKs" >nul 2>&1
            %BIN%\robocopy "!RecentDir!" "%BASE%\15_lnk\!UserName!_RecentLNKs" *.lnk /COPYALL /R:0 /W:0 /NP /NFL /NDL /NJH /NJS
        )

        REM LNK files on Desktop
        set "DesktopDir=!UserProfileDir!\Desktop"
        if exist "!DesktopDir!" (
            mkdir "%BASE%\15_lnk\!UserName!_DesktopLNKs" >nul 2>&1
            %BIN%\robocopy "!DesktopDir!" "%BASE%\15_lnk\!UserName!_DesktopLNKs" *.lnk /COPYALL /R:0 /W:0 /NP /NFL /NDL /NJH /NJS
        )
    )
)
echo FIN LNK 5.4.14 - 15_lnk

:: 17. Marcas de tiempo
(
  echo ==== FECHA/HORA FIN ====
  date /t & time /t
) >"%BASE%\01_fecha_hora\fin.txt"

echo.
echo Recolección 5.4 finalizada → %BASE%
endlocal
exit /b 0