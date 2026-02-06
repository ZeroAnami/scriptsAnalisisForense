@echo off
setlocal EnableDelayedExpansion
:: ——————————————————————————————————————————————
:: Exportar procesos
:: ——————————————————————————————————————————————

:: 1) Comprobar parámetros
if "%~1"=="" (
    echo ERROR: falta parametro 1: Unidad donde estan las herramientas (p.ej. E:)
)

if "%~1"=="" goto usage

if "%~2"=="" (
    echo ERROR: falta parametro 2: Unidad o ruta destino de los resultados (p.ej. D:)
)

if "%~2"=="" goto usage

:: 2) Asignar rutas basadas en parámetros
set "DRIVE_TOOLS=%~1"
set "DRIVE_OUTPUT=%~2"

:: La herramienta se situará en la siguiente carpeta
set "TOOL_PATH=%DRIVE_TOOLS%\pendriveAutomatizacion\tools"
::  Guardará el resultado en la siguiente carpeta en subcarpeta \resultadoAutomatizacion\historial_comandos
set "OUTPUT_DIR=%DRIVE_OUTPUT%\resultadoAutomatizacion\topologia_red"
:: Guardará los logs en la siguiente carpeta en subcarpeta \resultadoAutomatizacion\logs.txt
set "LOG_OUTPUT=%DRIVE_OUTPUT%\resultadoAutomatizacion\logs.txt"

:: 3) Comprobar privilegios de administrador
%TOOL_PATH%\net session >nul 2>&1
if errorlevel 1 (
    echo Este script requiere privilegios de Administrador. >> "%LOG_OUTPUT%"
    echo Haga clic derecho sobre el .bat y seleccione "Ejecutar como administrador". >> "%LOG_OUTPUT%"
    exit /b
)

:: 4) Formatear fecha y hora para el nombre del fichero
for /f "tokens=2-4 delims=/ " %%a in ("%date%") do (
    set "YYYY=%%c"
    set "MM=%%a"
    set "DD=%%b"
)
for /f "tokens=1-3 delims=:., " %%a in ("%time%") do (
    set "HH=%%a"
    set "NN=%%b"
    set "SS=%%c"
)
if 1%HH% LSS 20 set "HH=0%HH%"
set "DATETIME=%YYYY%-%MM%-%DD%_%HH%%NN%%SS%"
set "OUTPUT_FILE=topologia_red_dump_%DATETIME%.txt"

:: 5) Crear carpeta de salida si no existe
if not exist "%OUTPUT_DIR%" (
    mkdir "%OUTPUT_DIR%"
    if errorlevel 1 (
        echo ERROR creando carpeta "%OUTPUT_DIR%". >> "%LOG_OUTPUT%"
        exit /b
    )
)

:: 6) Ejecutar la herramienta
if not exist "%TOOL_PATH%\route.exe" (
    echo ERROR: No se encontro route.exe en "%TOOL_PATH%" >> "%LOG_OUTPUT%"
    popd
    exit /b
)
C:\Windows\System32\ipconfig /all > "%OUTPUT_DIR%\ipconfig_%OUTPUT_FILE%"
%TOOL_PATH%\route print > "%OUTPUT_DIR%\route_%OUTPUT_FILE%"
C:\Windows\System32\netsh interface ipv4 show int  > "%OUTPUT_DIR%\netsh_%OUTPUT_FILE%"


if errorlevel 1 (
    (
        echo.
        echo ERROR al ejecutar ipconfig, netstat o route. Compruebe:
        echo  - Que route.exe exista en "%TOOL_PATH%"
        echo  - Que ipconfig.exe y netstat.exe exista en C:\Windows\System32\
        echo  - Que la ruta de salida "%OUTPUT_DIR%" sea accesible y tenga permisos de escritura.
        echo  - Que tenga privilegios de Administrador.
    ) >> "%LOG_OUTPUT%"
    popd
    exit /b
)

popd
(
    echo.
    echo ---------------------------------
    echo Topologia de red guardados en:
    echo   "%OUTPUT_DIR%\"
    echo ---------------------------------
) >> "%LOG_OUTPUT%"
endlocal
goto :eof

:usage
echo.
echo Uso correcto:
echo   %~nx0 ^<UnidadHerramientas^> ^<UnidadSalida^>
echo Ejemplo:
echo   %~nx0 E: D:
endlocal
exit /b