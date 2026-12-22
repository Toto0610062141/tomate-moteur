@echo off
rem Compilation du moteur TOM (necessite tomc 2.0.0 dans le PATH)
cd /d "%~dp0"
tomc build src\tomate.tom --link src\aide.c -o tomate.exe
echo binaire : tomate.exe
