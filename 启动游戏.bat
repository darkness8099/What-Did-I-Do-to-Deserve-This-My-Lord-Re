@echo off
rem The fixed test entry (task DEV-001 in TASKS.md). Double-click it: Godot runs the scene
rem under test, scenes/eco_lab.tscn, from the files that are in this folder right now.
rem GDScript is not built beforehand, so after any change to the project the next start is
rem the new version. This file stays the same from version to version.
rem
rem Options for the scene may follow the file name and are passed on as they are, e.g.
rem     --map=small     the fixed 17 x 9 test map
rem     --dungeon=4     start in the long dungeon
rem
rem What a run prints (script errors, and the scene's own event lines) is kept in
rem .godot\last_run.log; the few runs before it stand beside it under dated names. That
rem folder is not under version control.
rem
rem Godot is looked for in this order: the GODOT environment variable, the path below,
rem godot.exe on PATH. If Godot moves, change the path below.
setlocal
set "HERE=%~dp0"
if defined GODOT if exist "%GODOT%" goto run
set "GODOT=D:\Game Developer Tools\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if exist "%GODOT%" goto run
set "GODOT="
for %%G in (godot.exe) do set "GODOT=%%~$PATH:G"
if defined GODOT goto run
echo.
echo Godot 4.7.2 was not found.
echo Open this file in a text editor and put the path of the Godot executable
echo in the line that begins with:  set "GODOT=
echo.
pause
exit /b 1

:run
if exist "%HERE%.godot\" goto start
echo.
echo This project has not been imported yet: its .godot folder is missing.
echo Open the project once in the Godot editor, close it, then start this file again.
echo.
pause
exit /b 1

:start
start "" "%GODOT%" --path "%HERE%." --log-file "%HERE%.godot\last_run.log" res://scenes/eco_lab.tscn -- --log %*
