@echo off
rem Compilation du moteur TOM (necessite tomc 2.0.0 dans le PATH)
cd /d "%~dp0"
tomc build src\moteur.tom --link src\aide.c -o moteur.exe
echo binaire : moteur.exe
