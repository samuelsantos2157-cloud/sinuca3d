@echo off
set GODOT=D:\ferramentas\godot\Godot_v4.8-stable_win64.exe
if not exist "%GODOT%" set GODOT=godot
start "" "%GODOT%" --path "%~dp0."
