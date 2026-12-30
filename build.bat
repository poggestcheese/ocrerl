@echo off

nasm -f win64 main.asm -o main.obj
nasm -f win64 lexer.asm -o lexer.obj
nasm -f win64 parser.asm -o parser.obj
nasm -f win64 compiler.asm -o compiler.obj
nasm -f win64 vm.asm -o vm.obj
gcc main.obj lexer.obj parser.obj compiler.obj vm.obj -o main.exe

main.exe short-sample.erl
del main.obj 2>nul
del lexer.obj 2>nul
del parser.obj 2>nul
del compiler.obj 2>nul
del vm.obj 2>nul
del main.exe 2>nul