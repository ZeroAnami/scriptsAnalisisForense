@echo off
REM ————————————————————————————
REM 1) Obtener la unidad actual del script
REM ————————————————————————————
set "currentDrive=%~d0"
echo Unidad de ejecución actual: %currentDrive%
echo.

REM ————————————————————————————
REM 2) Pedir la letra y limpiarla
REM ————————————————————————————
:askDrive
set /p "saveLetter=¿En qué unidad quieres guardar el resultado? (solo letra, ej: D) "
echo.

REM Eliminar cualquier caracter que no sea letra A–Z (por si incluyen “:” o “\”)
for /f "tokens=1 delims=:.\\" %%L in ("%saveLetter%") do set "saveLetter=%%L"

REM Forzar mayúscula (opcional, pero ayuda con la validación)
for %%L in (%saveLetter%) do set "saveLetter=%%~L"
set "saveLetter=%saveLetter:A=a%"
set "saveLetter=%saveLetter:B=b%"
REM …repite para C, D, E… o quita si no crees que meta minúsculas.

REM ————————————————————————————
REM 3) Formar la unidad con “:” y validar existencia
REM ————————————————————————————
set "saveDrive=%saveLetter%:"
echo Comprobando existencia de %saveDrive%\ ...
if not exist "%saveDrive%\" (
    echo Error: la unidad "%saveDrive%" no existe o no está montada. Inténtalo de nuevo.
    echo.
    goto askDrive
)

echo ✔ Unidad válida: %saveDrive%\
echo %currentDrive%\
echo.

REM ————————————————————————————
REM 4) Ejecutar todos los scripts .bat en el directorio actual
REM ————————————————————————————
for %%F in (*.bat) do (
    if not "%%~nxF"=="script.bat" (
        echo Ejecutando %%F...
        call "%%F" "%currentDrive%\Windows10" "%saveDrive%"
    )
)

echo.
echo Todos los scripts han sido ejecutados.
pause
exit /b