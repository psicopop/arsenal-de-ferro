@echo off
for /d %%d in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine*") do set "G=%%d\Godot_v4.8-stable_win64.exe"
if not exist "%G%" (echo Godot 4.8 nao encontrado. & pause & exit /b 1)
start "" "%G%" -e --path "%~dp0."
