@echo off
setlocal EnableExtensions

set "SCRIPT_DIR=%~dp0"
set "SWIPL="

where swipl >nul 2>&1
if %ERRORLEVEL%==0 (
    set "SWIPL=swipl"
) else if exist "%LOCALAPPDATA%\Programs\swipl\bin\swipl.exe" (
    set "SWIPL=%LOCALAPPDATA%\Programs\swipl\bin\swipl.exe"
) else if exist "C:\Program Files\swipl\bin\swipl.exe" (
    set "SWIPL=C:\Program Files\swipl\bin\swipl.exe"
) else if exist "C:\Program Files (x86)\swipl\bin\swipl.exe" (
    set "SWIPL=C:\Program Files (x86)\swipl\bin\swipl.exe"
)

if "%SWIPL%"=="" (
    echo [ERRO] SWI-Prolog ^(swipl^) nao encontrado no PATH nem nos diretorios padrao.
    echo Instale o SWI-Prolog em: https://www.swi-prolog.org/download/stable
    exit /b 1
)

if "%~1"=="" goto :menu

if /i "%~1"=="testes" (
    "%SWIPL%" -q -s "%SCRIPT_DIR%testes.pl" -g "executar_testes, halt."
    goto :fim
)

if /i "%~1"=="consultas" (
    "%SWIPL%" -q -s "%SCRIPT_DIR%consultas.pl" -g "executar_consultas, halt."
    goto :fim
)

if /i "%~1"=="cenario" (
    if "%~2"=="" (
        echo Uso: %~nx0 cenario ^<id^>   ^(ex: n01, n03, l02, i04^)
        exit /b 2
    )
    "%SWIPL%" -q -s "%SCRIPT_DIR%main.pl" -g "executar_cenario(%~2), halt."
    goto :fim
)

if /i "%~1"=="repl" (
    "%SWIPL%" -q -s "%SCRIPT_DIR%main.pl" -g "ajuda_repl"
    goto :fim
)

"%SWIPL%" -q -s "%SCRIPT_DIR%main.pl" -g main_cli -- %*
:fim
exit /b %ERRORLEVEL%

:menu
echo.
echo ============================================================
echo   Matchmaking Competitivo - Implementacao Logica [P4-ETAPA-07]
echo ============================================================
echo   1. Rodar relatorio completo (-relatorio ..\testes)
echo   2. Rodar suite de testes automatizados (28 verificacoes)
echo   3. Rodar as 12 consultas da base de conhecimento
echo   4. Executar um cenario especifico (n01..n10, l01..l05, i01..i04)
echo   5. Abrir REPL interativo do Prolog (consultas ao vivo)
echo   0. Sair
echo.
set "OP="
set /p "OP=Escolha uma opcao: " || exit /b 0

if "%OP%"=="1" goto :op_relatorio
if "%OP%"=="2" goto :op_testes
if "%OP%"=="3" goto :op_consultas
if "%OP%"=="4" goto :op_cenario
if "%OP%"=="5" goto :op_repl
if "%OP%"=="0" exit /b 0

echo Opcao invalida.
goto :menu

:op_relatorio
echo.
"%SWIPL%" -q -s "%SCRIPT_DIR%main.pl" -g main_cli -- -relatorio "%SCRIPT_DIR%..\testes"
goto :menu

:op_testes
echo.
"%SWIPL%" -q -s "%SCRIPT_DIR%testes.pl" -g "executar_testes, halt."
goto :menu

:op_consultas
echo.
"%SWIPL%" -q -s "%SCRIPT_DIR%consultas.pl" -g "executar_consultas, halt."
goto :menu

:op_cenario
set "CEN="
set /p "CEN=Digite o cenario (ex: n01, n03, l02, i04): " || exit /b 0
if "%CEN%"=="" (
    echo Nenhum cenario informado.
    goto :menu
)
echo.
"%SWIPL%" -q -s "%SCRIPT_DIR%main.pl" -g "executar_cenario(%CEN%), halt."
goto :menu

:op_repl
"%SWIPL%" -q -s "%SCRIPT_DIR%main.pl" -g "ajuda_repl"
goto :menu
