; future: define everything here and pass pointers
; remove fixed limits, make memory dynamically allocated

; error codes:
; -1 = invalid path
; -2 = could not read file
; -11 = doubledot syntax error
; -12 = unclosed string syntax error
; -13 = unexpected token
; -14 = unclosed bracket
; -100 = lexer error

default rel
extern GetCommandLineA
extern GetStdHandle
extern WriteFile
extern TokeniseSourceCode
extern ExitProcess
extern Sleep
extern GetLastError
extern ParseTokens
extern Compile
extern Execute

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .pointer: resq 1 ; start pointer of the token relative to the file
    .length: resd 1 ; length of the token
endstruc

struc Node
    .opcode: resq 1 ; type of node e.g. a number, plus, minus, print
    .value: resq 1 ; pointer to value of node
    .left: resq 1 ; pointer to left child node
    .right: resq 1 ; pointer to right child node
endstruc

section .data
    TOKEN_NONE db "[TOKEN_NONE]", 32, 0
    TOKEN_IDENTIFIER db "[TOKEN_IDENTIFIER]", 32, 0
    TOKEN_STRING db "[TOKEN_STRING]", 32, 0
    TOKEN_INTEGER db "[TOKEN_INTEGER]", 32, 0
    TOKEN_FLOAT db "[TOKEN_FLOAT]", 32, 0
    TOKEN_NEWLINE db "[TOKEN_NEWLINE]", 32, 0
    TOKEN_SYMBOL db "[TOKEN_SYMBOL]", 32, 0
    TOKEN_COMMENT db "[TOKEN_COMMENT]", 32, 0
    TOKEN_ENDOFFILE db "[TOKEN_ENDOFFILE]", 32, 0
    invalid_path db "FileError: File not found", 13, 10, 0
    could_not_read_file db "FileError: Could not open file; another program may be using it.", 13, 10, 0
    doubledot db "SyntaxError: Float defined with two consecutive decimal points at line [tbc]"
    ; add line tracker in lexer later maybe
    unclosed_string db "SyntaxError: Unclosed string at line [tbc]", 13, 10, 0
    lexer_error db "ERLError: Fatal lexer error"
    unclosed_bracket db "SyntaxError: Unclosed bracket at line [tbc]", 13, 10, 0
    unexpected_token db "SyntaxError: Unexpected token [tbc] at line [tbc]", 13, 10, 0
    maxTokens equ 4096
    NODE_STR db "[NODE_STR]", 32, 0
    NODE_INT db "[NODE_INT]", 32, 0
    NODE_FLO db "[NODE_FLO]", 32, 0
    NODE_VAR db "[NODE_VAR]", 32, 0
    NODE_ADD db "[NODE_ADD]", 32, 0
    NODE_SUB db "[NODE_SUB]", 32, 0
    NODE_MUL db "[NODE_MUL]", 32, 0
    NODE_DIV db "[NODE_DIV]", 32, 0
    NODE_QUO db "[NODE_QUO]", 32, 0
    NODE_MOD db "[NODE_MOD]", 32, 0
    NODE_EXP db "[NODE_EXP]", 32, 0
    NODE_CALL db "[NODE_CALL]", 32, 0
    newline db 13, 10, 0
    PUSH_INT db "[PUSH_INT]", 32, 0
    PUSH_STR db "[PUSH_STR]", 32, 0
    PUSH_FLO db "[PUSH_FLO]", 32, 0
    PUSH_VAR db "[PUSH_VAR]", 32, 0
    GENERIC_POP db "[GENERIC_POP]", 32, 0
    ADD_INT db "[ADD_INT]", 32, 0
    SUB_INT db "[SUB_INT]", 32, 0
    MUL_INT db "[MUL_INT]", 32, 0
    QUO_INT db "[QUO_INT]", 32, 0
    DIV_INT db "[DIV_INT]", 32, 0
    MOD_INT db "[MOD_INT]", 32, 0
    EXP_INT db "[EXP_INT]", 32, 0
    ADD_FLO db "[ADD_FLO]", 32, 0
    SUB_FLO db "[SUB_FLO]", 32, 0
    MUL_FLO db "[MUL_FLO]", 32, 0
    DIV_FLO db "[DIV_FLO]", 32, 0
    EXP_FLO db "[EXP_FLO]", 32, 0
    CALL_FUNC db "[CALL_FUNC]", 32, 0
    HLT_PRGM db "[HLT_PRGM]", 32, 0

section .bss
    filepath resb 260
    filepath_nextFree resq 1
    stdout_handle resq 1
    ascii_string resb maxTokens
    ascii_string_nextFree resq 1
    charsWritten resd 1
    errorCode resb 1
    tokens resb Token_size * maxTokens
    tokens_nextFree resq 1
    ast resb Node_size * maxTokens
    ast_nextFree resq 1
    ast_data resb 32 * maxTokens
    ast_data_nextFree resq 1
    bytecode resb 4096
    bytecode_nextFree resq 1
    symbol_table resb 4096
    variable_names resb 4096
    variable_names_nextFree resq 1
    strings resb 4096
    strings_nextFree resq 1
    rootnodes resq 4096
    rootnodes_nextFree resq 1

section .text
    global main
    global main.Breakpoint
    global AppendToBuffer
    global ClearBuffer
    global tokens
    global tokens_nextFree
    global ast
    global ast_data
    global ast_nextFree
    global ast_data_nextFree
    global ConvertIntegerToASCII
    global ConvertASCIIToInteger
    global ConvertFloatToASCII
    global ConvertASCIIToFloat
    global PrintBytecode
    global bytecode
    global Print
    global main.endloop

    main:
        push rbx
        push rbp
        sub rsp, 88

        mov ecx, -11
        call GetStdHandle
        mov qword [stdout_handle], rax

        call GetCommandLineA
        ; pointer to full command is now in rax

        mov rcx, rax
        lea rdx, [filepath]
        call ParseConsoleArgument

        lea rcx, [filepath]
        call TokeniseSourceCode

        mov rcx, rax
        call CheckErrors

        lea rcx, [filepath]
        lea rdx, [tokens]
        lea r8, [tokens_nextFree]
        lea r9, [rootnodes]
        lea rax, [rootnodes_nextFree]
        mov qword [rsp + 32], rax
        call ParseTokens

        call PrintAST
    
        mov rcx, rax
        call CheckErrors

        lea rbx, [rootnodes]
        mov rbp, rbx
        add rbp, qword [rootnodes_nextFree]

        .loop:
            cmp rbx, rbp
            jae .endloop

            mov rcx, rbx
            lea rdx, [ast_data]
            lea r8, [bytecode]
            lea r9, [bytecode_nextFree]
            lea rax, [symbol_table]
            mov qword [rsp + 32], rax
            lea rax, [ast]
            mov qword [rsp + 40], rax
            lea rax, [variable_names]
            mov qword [rsp + 48], rax
            lea rax, [variable_names_nextFree]
            mov qword [rsp + 56], rax
            lea rax, [strings]
            mov qword [rsp + 64], rax
            lea rax, [strings_nextFree]
            mov qword [rsp + 72], rax
            call Compile

            mov rcx, rax
            call CheckErrors

            add rbx, 8
            jmp .loop

        .endloop:
            call PrintBytecode

        lea rcx, [newline]
        call Print

        lea rcx, [bytecode]
        mov rdx, [bytecode_nextFree]
        mov r8, [strings]
        call Execute

        mov rcx, rax
        call ConvertIntegerToASCII

        lea rcx, [ascii_string]
        call Print

        call ExitProcess
        add rsp, 88
        pop rbp
        pop rbx
        ret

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
            cmp rbx, 0
            jz .end
            mov rax, rbx
            mov rcx, 10
            xor rdx, rdx
            div rcx
            ; convert its modulus to ascii then append it to buffer
            add rdx, 48
            mov rbx, rax

            lea rcx, [ascii_string]
            mov r8, rdx
            lea rdx, [ascii_string_nextFree]
            mov r9b, 1
            call AppendToBuffer

            jmp .loop
        
        .zero:
            mov byte [ascii_string], 48
            mov byte [ascii_string_nextFree], 1
            jmp .end

        .end:
            lea rcx, [ascii_string]
            lea rdx, [ascii_string_nextFree]
            mov r8b, 1
            call ReverseBuffer

            add rsp, 32
            pop rbx
            ret

    ; function - converts ascii buffer (base 10) into a single integer
    ; rcx = pointer to ascii buffer - must be null terminated
    ; returns the integer in eax
    ConvertASCIIToInteger:
        mov r8, 0 ; nth digit
        mov rax, 0 ; value so far

        .loop:
            movzx rdx, byte [rcx + r8]
            cmp rdx, 0
            jz .end

            ; convert ascii to digit
            sub rdx, 48
            ; multiply rax by 10 then add to it (left to right)
            mov r9, rdx
            mov r10, 10
            mul r10
            add rax, r9

            inc r8
            jmp .loop
        
        .end:
            ret
    
    ; function - converts ascii buffer (base 10) into a single float
    ; rcx = pointer to ascii buffer - must be null terminated
    ; returns the float in xmm0
    ConvertASCIIToFloat:
        ; for 12.34:
        ; start with 0
        ; 1: multiply by 10, add 1 (1)
        ; 2: multiply by 10, add 2 (10 + 2)
        ; .: skip, change flag to divide
        ; 3: divide by 10, add to xmm0, multiply xmm3 by 10
        ; 4: divide by 100, add to xmm0

        ; skip the dot
        mov r8, 0 ; nth digit
        xorpd xmm0, xmm0 ; value so far
        mov rdx, 10
        cvtsi2sd xmm2, rdx ; 10.0
        cvtsi2sd xmm3, rdx ; 10.0 (division amount)
        mov rax, 0 ; before dot mode, 1 = after dot mode

        .before_dot:
            movzx rdx, byte [rcx + r8]
            cmp rdx, 0
            jz .end

            inc r8
            cmp rdx, 46
            jz .after_dot
            dec r8

            ; convert ascii to digit
            sub rdx, 48
            cvtsi2sd xmm1, rdx
            ; multiply xmm0 by 10 then add to it (left to right)
            mulsd xmm0, xmm2
            addsd xmm0, xmm1

            inc r8
            jmp .before_dot
        
        .after_dot:
            movzx rdx, byte [rcx + r8]
            cmp rdx, 0
            jz .end

            sub rdx, 48
            cvtsi2sd xmm1, rdx
            divsd xmm1, xmm3
            mulsd xmm3, xmm2

            addsd xmm0, xmm1
            inc r8
            jmp .after_dot
        
        .end:
            ret

    ; procedure - converts an float to ascii, saves it to ascii_string variable in memory
    ; xmm1 = integer
    ConvertFloatToASCII:
        sub rsp, 56
        movdqu [rsp + 32], xmm6
        movups xmm6, xmm1

        lea rcx, [ascii_string]
        lea rdx, [ascii_string_nextFree]
        mov r8b, 1
        call ClearBuffer

        ; here
        ; to do (not strictly ig nice to have)

        .end:
            lea rcx, [ascii_string]
            lea rdx, [ascii_string_nextFree]
            mov r8b, 1
            call ReverseBuffer

            add rsp, 56
            movdqu xmm6, [rsp + 32]
            ret

    ; procedure - appends a specific item to a buffer and updates its nextFree pointer
    ; rcx = pointer to the buffer
    ; rdx = pointer to the buffer's nextFree pointer
    ; r8 = item to be appended (in correct register for size)
    ; r9b = size of each item in bytes
    AppendToBuffer:
        mov rax, [rdx]
        add rcx, rax
        movzx r9, r9b

        cmp r9, 0
        jz .end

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
            mov byte [rcx], r8b
            jmp .end

        .word:
            mov word [rcx], r8w
            jmp .end
        
        .dword:
            mov dword [rcx], r8d
            jmp .end
        
        .qword:
            mov qword [rcx], r8
            jmp .end

        .end:
            ret
    
    ; procedure - reverses a provided buffer and saves it to memory
    ; future - add branching for diff sizes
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
        cmp [rsp + 40], 1
        jz .byte
        cmp [rsp + 40], 2
        jz .word
        cmp [rsp + 40], 4
        jz .dword
        cmp [rsp + 40], 8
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

        mov r13, [rdx]
        mov qword [rdx], 0
        mov rax, 0

        cmp r14b, 1
        jz .byte
        cmp r14b, 2
        jz .word
        cmp r14b, 4
        jz .dword
        cmp r14b, 8
        jz .qword

        .byte:
            cmp rax, r13
            jz .end
            mov byte [r12 + rax], 0
            inc rax
            jmp .byte
        
        .word:
            cmp rax, r13
            jz .end
            mov word [r12 + rax], 0
            add rax, 2
            jmp .word
        
        .dword:
            cmp rax, r13
            jz .end
            mov dword [r12 + rax], 0
            add rax, 4
            jmp .dword
        
        .qword:
            cmp rax, r13
            jz .end
            mov qword [r12 + rax], 0
            add rax, 8
            jmp .qword
            
        .end:
            add rsp, 32
            pop r14
            pop r13
            pop r12
            ret
    
    ; procedure - prints something to console
    ; rcx = pointer to the string to be printed
    Print:
        push r12
        mov r12, rcx
        sub rsp, 48

        mov rcx, r12
        mov dl, 1
        call FindLength

        mov rcx, [stdout_handle]
        mov rdx, r12
        mov r8d, eax
        lea r9, [charsWritten]
        mov qword [rsp + 32], 0
        call WriteFile

        .end:
            add rsp, 48
            pop r12
            ret
    
    ; procedure - parses an argument passed in the console and saves it to memory
    ; rcx = pointer to the start of a null terminated string
    ; rdx = pointer to the start of a buffer to store the argument in
    ParseConsoleArgument:
        push rbx
        sub rsp, 32

        ; if the first character is a speech mark, skip until speech mark
        ; if not, skip until space
        mov al, byte [rcx]
        cmp al, 34
        jz .speechMark
        jnz .notSpeechMark

        .speechMark:
            inc rcx
            mov al, [rcx]

            cmp al, 34
            jz .skipArgsWhitespace

            jmp .speechMark
        
        .notSpeechMark:
            inc rcx
            mov al, [rcx]

            cmp al, 32
            jz .skipArgsWhitespace
            cmp al, 9
            jz .skipArgsWhitespace

            jmp .notSpeechMark

        .skipArgsWhitespace:
            inc rcx

        .skipWhitespace:
            mov al, [rcx]
            cmp al, 32
            jz .advanceWhitespace
            cmp al, 9
            jz .advanceWhitespace
            jmp .parseArgs

        .advanceWhitespace:
            inc rcx
            jmp .skipWhitespace
        
        .parseArgs:
            mov rbx, rcx
            ; rbx contains mem location of start of args
            ; go through each character until space is reached
            .loop:
                mov al, byte [rbx]
                cmp al, 32
                jz .filterSpeechMarks
                cmp al, 0
                jz .filterSpeechMarks

                lea rcx, [filepath]
                lea rdx, [filepath_nextFree]
                mov r8b, al
                mov r9b, 1
                call AppendToBuffer

                inc rbx
                jmp .loop
        
        .filterSpeechMarks:
            lea rax, [filepath]
            movzx rcx, byte [rax]

            cmp rcx, 34
            jnz .end

            ; move all letters to the left by 1 then delete the last one and move the nextFree pointer to the left by 2
            .shiftLoop:
                lea rcx, [filepath]
                sub rcx, rax
                neg rcx
                cmp rcx, [filepath_nextFree]
                jz .moveNextFree

                inc rax
                mov cl, [rax]
                dec rax
                mov byte [rax], cl
                inc rax
                jmp .shiftLoop
            
        .moveNextFree:
            ; next free now points to the 2nd free slot
            mov rcx, [filepath_nextFree]
            sub rcx, 2
            mov qword [filepath_nextFree], rcx

            ; now delete the speech mark in the place the nextfree will pont to
            lea rax, [filepath]
            add rax, rcx
            mov byte [rax], 0

            jmp .end

        .end:
            lea rcx, [filepath]
            lea rdx, [filepath_nextFree]
            mov r8b, 0
            mov r9, 1
            call AppendToBuffer

            add rsp, 32
            pop rbx
            ret
    
    ; procedure - for debugging purposes
    PrintTokenBuffer:
        push rbx
        sub rsp, 32
        mov rbx, 0
        
        .loop:
            mov rcx, [tokens_nextFree]

            cmp rbx, rcx
            jae .end

            lea rcx, [tokens]
            add rcx, rbx
            add rcx, Token.type
            mov eax, dword [rcx] ; should contain a number between 0x00 and 0x0A

            cmp rax, 0x00
            jz .none
            cmp rax, 0x01
            jz .identifier
            cmp rax, 0x02
            jz .string
            cmp rax, 0x03
            jz .integer
            cmp rax, 0x04
            jz .float
            cmp rax, 0x05
            jz .newline
            cmp rax, 0x06
            jz .symbol
            cmp rax, 0x07
            jz .comment
            cmp rax, 0x08
            jz .endoffile

        .end:
            add rsp, 32
            pop rbx
            ret

        .identifier:
            lea rcx, [TOKEN_IDENTIFIER]
            jmp .print
        
        .none:
            lea rcx, [TOKEN_NONE]
            jmp .print
        
        .string:
            lea rcx, [TOKEN_STRING]
            jmp .print
        
        .integer:
            lea rcx, [TOKEN_INTEGER]
            jmp .print
        
        .float:
            lea rcx, [TOKEN_FLOAT]
            jmp .print
        
        .newline:
            lea rcx, [TOKEN_NEWLINE]
            jmp .print
        
        .symbol:
            lea rcx, [TOKEN_SYMBOL]
            jmp .print

        .comment:
            lea rcx, [TOKEN_COMMENT]
            jmp .print
        
        .endoffile:
            lea rcx, [TOKEN_ENDOFFILE]
            jmp .print
        
        .print:
            call Print
            add rbx, Token_size
            jmp .loop
    
    ; procedure - for debugging purposes
    PrintAST:
        push rbx
        sub rsp, 32
        mov rbx, Node_size
        
        .loop:
            mov rcx, [ast_nextFree]

            cmp rbx, rcx
            jae .end

            lea rcx, [ast]
            add rcx, rbx
            add rcx, Node.opcode
            mov eax, dword [rcx] ; should contain a number between 0x01 and 0x0C

            cmp rax, 0x01
            jz .string
            cmp rax, 0x02
            jz .integer
            cmp rax, 0x03
            jz .float
            cmp rax, 0x04
            jz .variable
            cmp rax, 0x05
            jz .add
            cmp rax, 0x06
            jz .sub
            cmp rax, 0x07
            jz .mul
            cmp rax, 0x08
            jz .div
            cmp rax, 0x09
            jz .quo
            cmp rax, 0x0A
            jz .mod
            cmp rax, 0x0B
            jz .exp
            cmp rax, 0x0C
            jz .call

        .end:
            add rsp, 32
            pop rbx
            ret

        .variable:
            lea rcx, [NODE_VAR]
            jmp .print
        
        .call:
            lea rcx, [NODE_CALL]
            jmp .print
        
        .string:
            lea rcx, [NODE_STR]
            jmp .print
        
        .integer:
            lea rcx, [NODE_INT]
            jmp .print
        
        .float:
            lea rcx, [NODE_FLO]
            jmp .print
        
        .add:
            lea rcx, [NODE_ADD]
            jmp .print
        
        .sub:
            lea rcx, [NODE_SUB]
            jmp .print

        .mul:
            lea rcx, [NODE_MUL]
            jmp .print
        
        .div:
            lea rcx, [NODE_DIV]
            jmp .print
        
        .quo:
            lea rcx, [NODE_QUO]
            jmp .print
        
        .mod:
            lea rcx, [NODE_MOD]
            jmp .print
        
        .exp:
            lea rcx, [NODE_EXP]
            jmp .print
        
        .print:
            call Print
            
            lea rdx, [ast]
            add rdx, rbx

            mov rax, rdx
            add rax, Node.opcode
            mov rax, [rax]

            cmp rdx, [NODE_FLO]
            jz .printFloat

            mov rcx, rdx
            add rcx, Node.value
            mov rcx, [rcx]
            call ConvertIntegerToASCII
            jmp .reloop

            .printFloat:
                mov rcx, rdx
                add rcx, Node.value
                movsd xmm1, [rcx]
                call ConvertFloatToASCII
            
            .reloop:
                lea rcx, [ascii_string]
                call Print
                add rbx, Node_size
                jmp .loop

    ; procedure - for debugging purposes
    PrintBytecode:
        push rbx ; pointer to current byte
        lea rbx, [bytecode]
        sub rsp, 32
        
        .opcode:
            lea rcx, [newline]
            call Print

            mov rax, [bytecode_nextFree]
            lea rcx, [bytecode]
            add rax, rcx
            cmp rbx, rax
            jae .end

            movzx rcx, byte [rbx]
            lea rax, [.lookup_opcode]
            mov rcx, [rax + rcx * 8]
            call Print

            movzx rcx, byte [rbx]
            lea rax, [.lookup_operand]
            movzx rcx, byte [rax + rcx]

            inc rbx

            cmp rcx, 1
            jz .operand

            jmp .opcode
        
        .operand:
            mov rcx, qword [rbx]
            call ConvertIntegerToASCII

            lea rcx, [ascii_string]
            call Print

            add rbx, 8
            jmp .opcode
        
        .lookup_opcode:
            dq PUSH_INT, PUSH_STR, PUSH_FLO, PUSH_VAR, GENERIC_POP, ADD_INT, SUB_INT, MUL_INT, QUO_INT, DIV_INT, MOD_INT, EXP_INT, ADD_FLO, SUB_FLO, MUL_FLO, DIV_FLO, EXP_FLO, CALL_FUNC, HLT_PRGM
        
        .lookup_operand:
            db 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0
        
        .end:
            add rsp, 32
            pop rbx
            ret

    ; procedure - checks if there were any errors, print them and exit, otherwise continue
    ; rcx = error code
    CheckErrors:
        sub rsp, 40
        cmp rcx, -1
        jz .a
        cmp rcx, -2
        jz .b
        cmp rcx, -11
        jz .c
        cmp rcx, -12
        jz .d
        cmp rcx, -101
        jz .e
        cmp rcx, -14
        jz .f
        cmp rcx, -13
        jz .g

        jmp .end

        .a:
            lea rcx, [invalid_path]
            jmp .print
        
        .b:
            lea rcx, [could_not_read_file]
            jmp .print
        
        .c:
            lea rcx, [doubledot]
            jmp .print
        
        .d:
            lea rcx, [unclosed_string]
            jmp .print
        
        .e:
            lea rcx, [lexer_error]
            jmp .print
        
        .f:
            lea rcx, [unclosed_bracket]
            jmp .print
        
        .g:
            lea rcx, [unexpected_token]
            jmp .print
        
        .print:
            call Print

            mov rcx, 0
            call ExitProcess
            
            add rsp, 40
            ret
    
        .end:
            add rsp, 40
            ret