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
    ascii_string_nextFree resq 1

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
    ; dl = size of each item in bytes
    ; returns length in rax
    FindLength:
        mov rax, 0
        movzx rdx, dl

        .loop:
            mov r8b, [rcx]
            cmp r8b, 0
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
        lea rdx, [ascii_string_nextFree]
        mov r8b, 1
        call ClearBuffer

        cmp rbx, 0
        jz .zero

        mov rax, rbx
        .loop:
            cmp rax, 0
            jz .end
            mov rcx, 10
            xor rdx, rdx
            div rcx
            ; convert its modulus to ascii then append it to buffer
            add rdx, 48

            lea rcx, [ascii_string]
            mov r8, rdx
            lea rdx, [ascii_string_nextFree]
            mov r9b, 1
            call AppendToBuffer

            jmp .loop
        
        .zero:
            mov byte [ascii_string], 48
            jmp .end

        .end:
            lea rcx, [ascii_string]
            mov rdx, [ascii_string_nextFree]
            mov r8b, 1
            call ReverseBuffer

            add rsp, 32
            pop rbx
            ret

    ; procedure - appends a specific item to a buffer and updates its nextFree pointer
    ; rcx = pointer to the buffer
    ; rdx = pointer to the buffer's nextFree pointer
    ; r8 = item to be appended
    ; r9b = size of each item in bytes
    AppendToBuffer:
        mov rax, [rdx]
        add rcx, rax
        movzx r9, r9b
        add rax, r9
        mov qword [rdx], rax

        cmp r9, 1
        jz .byte
        cmp r9, 2
        jz .word
        cmp r9, 4
        jz .dword
        cmp r9, 8
        jz .qword

        .byte:
            mov byte [rcx], r8
            jmp .end

        .word:
            mov word [rcx], r8
            jmp .end
        
        .dword:
            mov dword [rcx], r8
            jmp .end
        
        .qword:
            mov qword [rcx], r8
            jmp .end

        .end:
            ret
    
    ; procedure - reverses a provided buffer and saves it to memory
    ; rcx = pointer to a buffer to be reversed
    ; rdx = pointer to the buffer's nextFree pointer
    ; r8b = size of each item in bytes
    ReverseBuffer:
        push rbx
        push rbp
        push r12
        push r13

        mov rbx, rcx
        movzx r8, r8b
        mov rbp, r8
        mov r12, 0 ; left offset pointer
        mov r13, [rdx] ; right offset pointer
        sub r13, rbp
        sub rsp, 40

        .loop:
            cmp r12, r13
            jae .end

            mov rcx, [rbx + r12] ; left item
            mov rdx, rbx
            add rdx, r12 ; left item pointer
            mov r8, [rbx + r13] ; right item
            mov r9, rbx
            add r9, r13 ; right item pointer
            mov qword [rsp + 32], rbp

            call SwapItems

            add r12, rbp
            sub r13, rbp
            jmp .loop

        .end:
            add rsp, 40
            pop r13
            pop r12
            pop rbp
            pop rbx
            ret
    
    ; procedure - swaps two items
    ; rcx = left item (or ecx, cx, cl)
    ; rdx = pointer to left item
    ; r8 = right item (or r8d, r8w, r8b)
    ; r9 = pointer to right item
    ; [rsp + 32] = size of items in bytes
    SwapItems:
        cmp [rsp + 32], 1
        jz .byte
        cmp [rsp + 32], 2
        jz .word
        cmp [rsp + 32], 4
        jz .dword
        cmp [rsp + 32], 8
        jz .qword

        .byte:
            mov byte [rdx], r8b
            mov byte [r9], cl
            jmp .end
                
        .word:
            mov word [rdx], r8w
            mov word [r9], cx
            jmp .end
                
        .dword:
            mov dword [rdx], r8d
            mov dword [r9], ecx
            jmp .end

        .qword:
            mov qword [rdx], r8
            mov qword [r9], rcx
            jmp .end

        .end:
            ret

    ; procedure - fills a buffer with 0s and resets its nextFree pointer
    ; rcx = pointer to the buffer
    ; rdx = pointer to its nextFree pointer
    ; r8b = size of each item in bytes
    ClearBuffer:
        push r12
        push r13
        push r14
        mov r12, rcx
        mov r14b, r8b
        sub rsp, 32

        mov qword [rdx], 0
        mov rcx, r12
        mov dl, r14b
        call FindLength
        mov r13, rax

        cmp r14b, 1
        jz .byte
        cmp r14b, 2
        jz .word
        cmp r14b, 4
        jz .dword
        cmp r14b, 8
        jz .qword

        .byte:
            .loop:
                cmp rax, r13
                jz .end
                mov byte [r12 + rax], 0
                inc rax
                jmp .loop
        
        .word:
            mov rax, r13
            mov rcx, 2
            mul rcx
            mov r13, rax
            mov rax, 0
            .loop:
                cmp rax, r13
                jz .end
                mov word [r12 + rax], 0
                add rax, 2
                jmp .loop
        
        .dword:
            mov rax, r13
            mov rcx, 4
            mul rcx
            mov r13, rax
            mov rax, 0
            .loop:
                cmp rax, r13
                jz .end
                mov dword [r12 + rax], 0
                add rax, 4
                jmp .loop
        
        .qword:
            mov rax, r13
            mov rcx, 8
            mul rcx
            mov r13, rax
            mov rax, 0
            .loop:
                cmp rax, r13
                jz .end
                mov qword [r12 + rax], 0
                add rax, 8
                jmp .loop
            
        .end:
            add rsp, 32
            pop r14
            pop r13
            pop r12
            ret

    
    ; procedure - prints something to console
    ; rcx = pointer to the string to be printed
    Print:
        ret