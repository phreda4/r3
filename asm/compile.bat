@echo off
rem WIN build: asm\code.asm asm\data.asm asm\set.asm -> executable
rem usage (from the r3 root):  asm\compile.bat [container] [output]
rem   container: asm file with the PE container   default asm\r3fasm.asm
rem   output   : executable to make in the r3 root  default r3fasm.exe
rem the output of fasm is in mem\bin.log ; the exit code is 0 only if the executable was made
set cont=%~1
if "%cont%"=="" set cont=asm\r3fasm.asm
set out=%~2
if "%out%"=="" set out=r3fasm.exe
if exist "%out%" del "%out%"
asm\fasm.exe "%cont%" "%out%" > mem\bin.log 2>&1
type mem\bin.log
if not exist "%out%" exit /b 1
