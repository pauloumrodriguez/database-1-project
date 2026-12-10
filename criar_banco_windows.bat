@echo off
chcp 65001 >nul
set PGCLIENTENCODING=UTF8

set "PSQL="
for /d %%v in ("%ProgramFiles%\PostgreSQL\*") do (
    if exist "%%v\bin\psql.exe" set "PSQL=%%v\bin\psql.exe"
)
if not defined PSQL (
    where psql >nul 2>nul && set "PSQL=psql"
)
if not defined PSQL (
    echo Nao encontrei o psql. Instale o PostgreSQL ou rode os scripts pelo pgAdmin.
    pause
    exit /b 1
)

cd /d "%~dp0sql"
echo Usando: %PSQL%
echo.
echo Digite a senha do usuario postgres quando for pedida.
echo (Nada aparece na tela enquanto voce digita; isso e normal.)
echo.
"%PSQL%" -U postgres -h localhost -d postgres -f 00_executar_tudo.sql
if errorlevel 1 (
    echo.
    echo *** Algo deu errado. Leia a mensagem de erro acima. ***
) else (
    echo.
    echo *** Pronto: banco xadrez_ep3 criado e testado. ***
)
echo.
pause
