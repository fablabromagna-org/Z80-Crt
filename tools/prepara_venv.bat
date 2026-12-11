@echo off
rem ===========================================================================
rem  Z80-Crt - prepara l'ambiente Python privato in Z80-Crt\.venv
rem  Il Python di sistema non viene toccato: pyserial finisce solo in .venv.
rem  Per togliere tutto basta cancellare la cartella .venv.
rem ===========================================================================
cd /d "%~dp0.."

if exist ".venv\Scripts\python.exe" (
    echo L'ambiente .venv esiste gia'. Aggiorno soltanto pyserial.
    goto pip
)

where py >nul 2>nul
if %errorlevel%==0 (
    py -3 -m venv .venv
) else (
    python -m venv .venv
)
if not exist ".venv\Scripts\python.exe" (
    echo.
    echo ERRORE: non sono riuscito a creare .venv.
    echo Serve Python 3.8 o successivo da https://www.python.org/downloads/
    echo durante l'installazione spunta "Add python.exe to PATH".
    pause
    exit /b 1
)

:pip
".venv\Scripts\python.exe" -m pip install --upgrade pip pyserial
echo.
echo Fatto. VS Code usera' Z80-Crt\.venv\Scripts\python.exe
pause
