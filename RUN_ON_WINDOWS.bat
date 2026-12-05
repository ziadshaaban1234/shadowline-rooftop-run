@echo off
setlocal
where godot >nul 2>nul
if errorlevel 1 (
  where godot4 >nul 2>nul
  if errorlevel 1 (
    echo Godot 4.2 or newer was not found in PATH.
    echo Install Godot, then open this folder's project.godot in Godot Project Manager.
    pause
    exit /b 1
  ) else (
    godot4 --path "%~dp0"
    exit /b %errorlevel%
  )
) else (
  godot --path "%~dp0"
  exit /b %errorlevel%
)
