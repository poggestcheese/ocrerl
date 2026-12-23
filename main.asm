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
        call Print

        add rsp, 40
        call ExitProcess

    ; function - finds the length of a null-terminated buffer
    ; rcx = pointer to buffer
    ; rdx = number of bytes each item occupies in memory
    ; returns length in rax
    FindLength:
        mov rax, 0
        .loop:
            mov r8, [rcx]
            cmp r8, 0
            jz .end_loop
            inc rax
            add rcx, rdx
            jmp .loop
        .end_loop:
            ret

    ; procedure - converts an integer to ascii, saves it to ascii_string variable in memory
    ; rcx = integer
    ConvertIntegerToASCII:
        push rbx
        mov rbx, rcx
        sub rsp, 32

        lea rcx, [ascii_string]
        call ClearBuffer

        mov rax, rbx
        .loop:
            cmp rax, 0
            jz .end_loop
            mov rcx, 10
            xor rdx, rdx
            div rcx
            ; convert its modulus to ascii then append it to buffer
            add rdx, 48
            lea rcx, [ascii_string]
            call AppendToBuffer

        .end_loop:
            lea rcx, [ascii_string]
            call ReverseBuffer

            add rsp, 32
            pop rbx
            ret

    ; procedure - appends a specific item to a buffer and updates its end pointer
    AppendToBuffer:

    
    ; procedure - reverses a provided buffer and saves it to memory
    ; rcx = pointer to a buffer to be reversed
    ReverseBuffer:
        ret
    
    ; procedure - prints something to console
    ; rcx = pointer to the string to be printed
    Print:
        ret