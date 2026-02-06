@echo off
setlocal enabledelayedexpansion

REM Obtener la unidad actual del script
set "currentDrive=%~d0"
echo Unidad de ejecución actual: %currentDrive%
echo.

set "BIN=%currentDrive%\Windows10\pendriveAutomatizacion\tools"

REM Comprobar privilegios de administrador
%BIN%\net session >nul 2>&1
if errorlevel 1 (
    echo Este script requiere privilegios de Administrador.
    echo Haga clic derecho sobre el .bat y seleccione "Ejecutar como administrador".
    pause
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

REM Crear timestamp y carpeta base
for /f "tokens=1-4 delims=/.- " %%a in ("%date%") do (
    set "DD=%%a" & set "MM=%%b" & set "YY=%%c"
)
for /f "tokens=1-3 delims=:." %%a in ("%time%") do (
    set "HH=%%a" & set "NN=%%b"
)
set "STAMP=%DD%_%MM%_%YY%_%HH%_%NN%"
set "BASE=%saveDrive%\resultadoAutomatizacion_no_volatil\volcado_de_disco_%STAMP%"

REM Crear directorio para el volcado
md "%BASE%" 2>nul

echo Listando discos disponibles...
echo.
echo ===================================================
echo INFORMACIÓN DETALLADA DE DISCOS
echo ===================================================
echo.
%BIN%\System32\wbem\wmic.exe diskdrive get DeviceID,Model,Manufacturer,Size,SerialNumber,InterfaceType /format:list
echo ===================================================
echo.

:askDisk
set /p "diskNumber=Ingrese el número del disco a copiar (0, 1, 2, etc.) o 'exit' para salir: "

REM Verificar si el usuario quiere salir
if /i "!diskNumber!"=="exit" (
    echo Saliendo del script...
    pause
    exit /b 0
)

REM Validar que la entrada sea un número
set "isNumber=0"
for /f "tokens=*" %%a in ('echo !diskNumber! ^| %BIN%\findstr /r "^[0-9]*$"') do set "isNumber=1"
if "!isNumber!"=="0" (
    echo Error: Por favor ingrese solo números o 'exit' para salir
    goto askDisk
)

echo.
echo Iniciando copia del disco !diskNumber!...
echo.

if exist "%BIN%\dc3dd\dd.exe" (
    "%BIN%\dc3dd\dd.exe" if=\\.\PhysicalDrive!diskNumber! of="%BASE%\disk!diskNumber!.img" verb=on log="%BASE%\disk!diskNumber!_log.txt"
) else (
    echo dd.exe ausente >"%BASE%\_NO_IMG.txt"
)

echo.
echo Proceso completado.
echo Resultado guardado en: %BASE%
pause
exit /b 0 