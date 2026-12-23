@echo off

nasm -f win64 main.asm -o main.obj
gcc main.obj -o main.exe

main.exe
del main.obj 2>nul
del main.exe 2>nul