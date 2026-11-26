@echo off
setlocal enabledelayedexpansion

:: ============================================================================
:: Reset_NUCLEO_F446RE.bat
::
:: Coloca o STM32F446RE da propria NUCLEO-F446RE em um estado "inerte"
:: (equivalente a ficar em reset), para usar o ST-LINK da placa como gravador
:: de outros STM32 pelo conector CN4 (SWD).
::
:: Como funciona:
::   O ST-LINK nao consegue MANTER o NRST em nivel baixo depois que o
::   STM32_Programmer_CLI desconecta. Por isso o script faz um mass erase do
::   F446RE: com a flash apagada, o MCU entra em lockup logo apos o reset
::   (vetor de reset = 0xFFFFFFFF) e todos os GPIOs ficam no estado de reset
::   (entrada / alta impedancia), sem interferir nas linhas SWD nem no NRST.
::   O estado se mantem mesmo apos desligar e religar a placa.
::
:: Procedimento:
::   1. Jumpers CN2 COLOCADOS (ST-LINK ligado ao F446RE da placa).
::   2. Execute este script.
::   3. Retire os jumpers CN2 e ligue o alvo externo no CN4:
::        pino 1 VDD_TARGET, 2 SWCLK, 3 GND, 4 SWDIO, 5 NRST, 6 SWO
::
:: Uso:
::   Reset_NUCLEO_F446RE.bat [caminho para STM32_Programmer_CLI.exe] [/y] [/help]
::
::   /y      nao pede confirmacao antes de apagar.
::   /help   mostra esta ajuda e sai.
::
:: ATENCAO: apaga TODA a flash do F446RE da NUCLEO.
:: ============================================================================

:: set "PROGRAMMER=C:\Program Files\STMicroelectronics\STM32Cube\STM32CubeProgrammer\bin\STM32_Programmer_CLI.exe"
set "PROGRAMMER=C:\ST\STM32CubeIDE_1.13.1\STM32CubeIDE\plugins\com.st.stm32cube.ide.mcu.externaltools.cubeprogrammer.win32_2.1.0.202305091550\tools\bin\STM32_Programmer_CLI.exe"
:: Device ID do STM32F446xx
set "EXPECTED_DEVID=0x421"
set "NOCONFIRM=0"

for %%A in (%*) do (
    if /I "%%~A"=="/y" (
        set "NOCONFIRM=1"
    ) else if /I "%%~A"=="/help" (
        set "SHOWHELP=1"
    ) else (
        set "PROGRAMMER=%%~A"
    )
)

if "%SHOWHELP%"=="1" goto :USAGE

if not exist "%PROGRAMMER%" (
    echo [ERRO] STM32_Programmer_CLI.exe nao encontrado em:
    echo   "%PROGRAMMER%"
    echo.
    echo Informe o caminho correto como parametro:
    echo   %~nx0 "C:\caminho\STM32_Programmer_CLI.exe"
    exit /b 1
)

echo ============================================================
echo   NUCLEO-F446RE: colocar o MCU da placa em modo inerte
echo ============================================================
echo.
echo Programador : "%PROGRAMMER%"
echo.
echo Verifique se os jumpers CN2 estao COLOCADOS.
echo.
echo Conectando ao alvo...

set "TMPFILE=%TEMP%\nucleo_rst_%RANDOM%.txt"
"%PROGRAMMER%" -c port=swd mode=UR -HardRst > "%TMPFILE%" 2>&1
if errorlevel 1 (
    echo [ERRO] Falha ao conectar no alvo via SWD.
    echo.
    type "%TMPFILE%"
    del "%TMPFILE%" >nul 2>&1
    exit /b 1
)

set "DEVID="
set "DEVNAME="
for /f "tokens=1,* delims=:" %%L in ('findstr /I /B /C:"Device ID" "%TMPFILE%"') do (
    for /f "tokens=1" %%W in ("%%M") do set "DEVID=%%W"
)
for /f "tokens=1,* delims=:" %%L in ('findstr /I /B /C:"Device name" "%TMPFILE%"') do (
    for /f "tokens=1" %%W in ("%%M") do set "DEVNAME=%%W"
)
del "%TMPFILE%" >nul 2>&1

echo Dispositivo : !DEVNAME! ^(Device ID !DEVID!^)
echo.
if /I not "!DEVID!"=="%EXPECTED_DEVID%" (
    echo [ERRO] Alvo incorreto. Esperado STM32F446 ^(Device ID %EXPECTED_DEVID%^).
    echo        Este script so deve ser usado no MCU da propria NUCLEO-F446RE.
    echo        Se um alvo externo esta ligado no CN4, desligue-o e recoloque
    echo        os jumpers CN2.
    exit /b 1
)

if "%NOCONFIRM%"=="1" goto :ERASE
echo ATENCAO: toda a flash do STM32F446RE da NUCLEO sera apagada.
set "CONFIRM="
set /p "CONFIRM=Digite S para continuar: "
if /I not "!CONFIRM!"=="S" (
    echo Operacao cancelada. Nada foi apagado.
    exit /b 1
)

:ERASE
echo.
echo Apagando a flash ^(mass erase^)...
"%PROGRAMMER%" -c port=swd mode=UR -HardRst -e all
if errorlevel 1 (
    echo.
    echo [ERRO] Falha no mass erase.
    exit /b 1
)

echo.
echo ============================================================
echo   Concluido. O F446RE da NUCLEO esta com a flash vazia e nao
echo   executa mais nenhum codigo.
echo.
echo   Agora:
echo     1. Retire os jumpers CN2.
echo     2. Ligue o alvo externo no CN4 ^(SWD^).
echo ============================================================
exit /b 0

:USAGE
echo Uso: %~nx0 [caminho para STM32_Programmer_CLI.exe] [/y] [/help]
echo.
echo   /y      nao pede confirmacao antes de apagar.
echo   /help   mostra esta ajuda e sai.
echo.
echo   Apaga a flash do STM32F446RE da NUCLEO para que ele fique inerte e
echo   nao interfira na gravacao de alvos externos pelo CN4.
exit /b 0
