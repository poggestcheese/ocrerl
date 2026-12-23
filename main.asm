; lexical analysis
; symbol table
; syntax analysis
; semantic analysis
; code generation

default rel
extern GetStdHandle
extern WriteConsoleA
extern TokeniseSourceCode
extern ExitProcess

section .data
    test_data db "print('hello')"

section .bss
    stdout_handle resq 1
    tokens resb 4096
    token_pointers resd 4096
    token_lengths resb 4096
    ascii_string resb 4096

section .text
    main:
        sub rsp, 40

        mov ecx, -11
        call GetStdHandle
        mov qword [stdout_handle], rax

        mov rcx, test_data
        lea rdx, [tokens]
        lea r8, [token_pointers]
        lea r9, [token_lengths]
        call TokeniseSourceCode

        lea rcx, [tokens]
        add rsp, 40
        call ExitProcess

    ; function - finds the length of a null-terminated buffer
    ; rcx = pointer to buffer
    find_length:

    ; procedure - converts an integer to ascii, saves it to ascii_string variable in memory
    ; rcx = integer
    convert_integer_to_ascii:
    
    ; procedure - prints something to console
    ; rcx = pointer to the string to be printed
    print:
