@echo off
rem Lance le jeu LIFE - Grande Place avec Godot 4.7.2.
set "GODOT=%LOCALAPPDATA%\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%~dp0..\outils\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" echo Godot 4.7.2 est introuvable sur ce PC.
if not exist "%GODOT%" pause
if exist "%GODOT%" start "" "%GODOT%" --path "%~dp0."
