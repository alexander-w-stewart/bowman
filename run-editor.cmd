@echo off
rem Opens this project in its own per-project Godot engine.
rem Engine: Godot 4.7.2-stable, Standard (GDScript), Windows 64-bit
rem Download: https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip
rem Extract into .\engine\ and create empty files engine\.gdignore and engine\._sc_ (self-contained mode).
set "GODOT=%~dp0engine\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  echo Godot not found at "%GODOT%". See the comments in this file.
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0." -e
