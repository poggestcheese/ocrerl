default rel
extern CreateFileA, ReadFile, CloseHandle, GetLastError

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .length: resd 1 ; length of the token
    .pointer: resq 1 ; start pointer relative to the file of the token
endstruc

section .rdata
    ascii_lookup:
        db 11, 11, 11, 11, 11, 11, 11, 11, 11, 12, 8, 11, 11, 7, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 0, 3, 4, 3, 3, 3, 3, 5, 3, 3, 3, 3, 3, 3, 6, 9, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 10, 3, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 11      

section .data
    GENERIC_READ equ 0x80000000
    FILE_SHARE_READ equ 1
    OPEN_EXISTING equ 3
    FILE_ATTRIBUTE_NORMAL equ 0x80
    bytesToRead equ 4096
    TOKEN_NONE equ 0x00
    TOKEN_IDENTIFIER equ 0x01
    TOKEN_STRING equ 0x02
    TOKEN_INTEGER equ 0x03
    TOKEN_FLOAT equ 0x04
    TOKEN_NEWLINE equ 0x05
    TOKEN_OTHERSYMBOL equ 0x06
    TOKEN_COMMENT equ 0x07
    TOKEN_INDENT equ 0x08
    TOKEN_DEDENT equ 0x09
    TOKEN_ENDOFFILE equ 0x0A

section .bss
    file_handle resq 1
    file_buffer resb bytesToRead
    bytesRead resd 1
    tokens resb Token_size * 4096
    tokens_nextFree resq 1

section .text
    global TokeniseSourceCode

    ; function - tokenises the source code (duh), with the symbol table 
    ; rcx = pointer to filepath
    TokeniseSourceCode:
        push rbx ; error code
        push r12 ; token type
        push r13 ; token length
        push r14 ; token start pointer
        push r15 ; current offset pointer from the start of file_buffer
        push rbp ; start of file_buffer pointer
        push rsi ; current offset pointer from the start of the file itself
        push rdi ; for strings, the type of speech mark used
        sub rsp, 40

        xor rbx, rbx
        xor r12, r12
        xor r13, r13
        xor r14, r14
        xor r15, r15
        xor rbp, rbp
        xor rsi, rsi
        xor rdi, rdi

        mov rax, 0
        mov qword [tokens_nextFree], rax

        call OpenFile
        cmp rax, -1
        jz .generalError

        .parse:
            call ReadChunk
            cmp eax, 0
            jz .readError

            cmp dword [bytesRead], 0
            jz .end

            lea rbp, [file_buffer] ; pointer to the start of file_buffer
            mov r15d, 0

            .checkChunk:
                cmp r15d, dword [bytesRead]
                jz .parse

                ; move the pointer to the end of each token
                ; save type of token to r12
                ; save length of token to r13, to be incremented with each increment of r15d and reset with the setting of a new token
                ; save start pointer of token to r14
                ; if r12 = closing symbol (save specific symbol ascii) e.g. speech marks, move pointer by 1 until the same symbol is found then increment by 1 again
                ; if r12 = any other symbol, move pointer by 1
                ; if r12 = number, move pointer by 1 until non number reached, then change r12 to new type
                ; if r12 = letter, move pointer by 1 until non letter/number/underscore reached, then change r12 to new type
                ; whitespace = move until not whitespace
                ; if it ends mid token call .parse again, shld pick up again since used non volatile registers

                ; save to rcx the value of the character (ascii)
                ; check the ascii's type
                mov cl, byte [rbp + r15]
                movzx ecx, cl
                call GetASCIIType

                ; now check the current token type in r12, and decide whether to end the token or to continue on the same one
                mov rcx, rax
                mov rdx, r12
                call DecideToken

                ; rdx still has the result from GetASCIIType
                ; at the start of a file, .endToken is jumped to so need to fix that

                cmp rax, 0
                jz .endToken
                cmp rax, 1
                jz .continueToken

                .startToken:
                    mov r12, ; whatever token_type was i forgot
                    mov r13, 1
                    mov r14, rsi
                    jmp .checkChunk

                .continueToken:
                    ; increment the stuff, check if its a dot then change to float
                    inc r15
                    inc r13
                    inc rsi
                    cmp rcx, 6
                    mov r12, 0x04
                    jmp .checkChunk

                .endToken:
                    ; the current value at the pointer doesn't match the token type
                    ; add all the fields to the tokens buffer
                    lea rcx, [tokens]
                    mov r8, [tokens_nextFree]
                    add rcx, r8

                    ; add to tokens buffer
                    mov rax, r12
                    mov dword [rcx + Token.type], eax
                    mov rax, r13
                    mov dword [rcx + Token.length], eax
                    mov rax, r14
                    mov qword [rcx + Token.pointer], rax

                    ; increment nextFree
                    mov rax, [tokens_nextFree]
                    add rax, Token_size
                    mov qword [tokens_nextFree], rax

                    ; reset all token-related variables
                    xor r12, r12
                    xor r13, r13
                    xor r14, r14

                    jmp .startToken
        
        .generalError:
            call IdentifyError

            mov rbx, rax
            call CloseFile
            mov rax, rbx

            jmp .endFunction

        .readError:
            call CloseFile
            mov rax, -2
            jmp .endFunction

        .end:
            ; check if token type is a string, if so throw a syntax error (since it is unclosed)
            ; otherwise, add an EOF token
            call CloseFile
            mov rax, 0
            jmp .endFunction
        
        .endFunction:
            pop rdi
            pop rsi
            pop rbp
            pop r15
            pop r14
            pop r13
            pop r12
            pop rbx
            add rsp, 40
            ret
    
    ; function - identifies the specific error after one occurs and sends a specific code to be branched and sent to main.asm later
    ; future: add all the error codes
    IdentifyError:
        sub rsp, 40
        call GetLastError
        cmp eax, 2
        jz .file_not_found
        cmp eax, 3
        jz .file_not_found

        .end:
            add rsp, 40
            ret

        .file_not_found:
            mov rax, -2
            jmp .end

    ; function - opens a file and saves the file handle to memory
    ; rcx = file path
    ; returns -1 if the operation fails
    OpenFile:
        sub rsp, 56

        mov edx, GENERIC_READ
        mov r8d, FILE_SHARE_READ
        mov r9d, 0
        mov dword [rsp + 32], OPEN_EXISTING
        mov dword [rsp + 40], FILE_ATTRIBUTE_NORMAL
        mov qword [rsp + 48], 0
        call CreateFileA
        mov qword [file_handle], rax

        add rsp, 56
        ret
    
    ; function - reads a chunk of the file
    ; returns 0 if the operation fails, fills file_buffer with bytes, sets bytesRead to the number of bytes read
    ReadChunk:
        sub rsp, 40

        mov rcx, [file_handle]
        lea rdx, [file_buffer]
        mov r8d, bytesToRead
        lea r9, bytesRead
        mov qword [rsp + 32], 0
        call ReadFile

        add rsp, 40
        ret

    ; procedure - closes file handle
    CloseFile:
        sub rsp, 40

        mov rcx, [file_handle]
        call CloseHandle

        add rsp, 40
        ret
    
    ; function - returns a number corresponding to the type of character it is
    ; rcx = ascii number
    ; returns 0 for space, 1 for digit, 2 for letter, 3 for other symbol, 4 for double speech marks, 5 for single speech marks, 6 for dot, 7 for carriage return, 8 for line feed, 9 for slash, 10 for underscore, 11 for invalid character in rax, 12 for tab
    GetASCIIType:
        cmp rcx, 127
        ja .invalid

        lea rdx, [ascii_lookup]
        movzx eax, byte [rcx + rdx]
        jmp .end

        .invalid:
            mov rax, 11
        
        .end:
            ret
    
    ; function - decides whether to continue or end a token
    ; rcx = ASCII type (from GetASCIIType)
    ; rdx = current token type
    ; r8 = if current token is a string, the start speech mark type (1 for single, 2 for double)
    ; returns 0 if you should end, 1 if you should continue in rax
    DecideToken:
        ; TOKEN_NONE, TOKEN_IDENTIFIER, TOKEN_STRING, TOKEN_INTEGER, TOKEN_FLOAT, TOKEN_NEWLINE, TOKEN_OTHERSYMBOL, TOKEN_COMMENT, TOKEN_INDENT, TOKEN_DEDENT, TOKEN_ENDOFFILE equ 0x0A
        mov rax, rdx
        mov r9, 8
        mul r9
        lea r9, [.lookupTable]
        add r9, rax
        jmp [r9]

        .none:
            ; advance: space
            cmp rcx, 0
            jz .continueToken
            
            jmp .endToken
        
        .ident:
            ; advance: letters, numbers, underscores
            cmp rcx, 1
            jz .continueToken
            cmp rcx, 2
            jz .continueToken
            cmp rcx, 10
            jz .continueToken

            jmp .endToken
        
        .str:
            ; advance: everything except for cr and lf and the start type of speech mark
            cmp rcx, 7
            jz .endToken
            cmp rcx, 8
            jz .endToken

            cmp r8, 2
            jz .compareDoubleQuote

            .compareSingleQuote:
                cmp rcx, 5
                jz .endToken
                jmp .continueToken
            
            .compareDoubleQuote:
                cmp rcx, 4
                jz .endToken
                jmp .continueToken
        
        .int:
            ; advance: numbers
            cmp rcx, 1
            jz .continueToken
            jmp .endToken

        .float:
            ; advance: numbers
            cmp rcx, 1
            jz .continueToken
            jmp .endToken
        
        .newl:
            ; advance: lf
            cmp rcx, 8
            jz .continueToken
            jmp .endToken
        
        .symb:
            ; advance: none
            jmp .endToken

        .comm:
            ; advance: any, except for cr
            cmp rcx, 7
            jz .endToken
            jmp .continueToken
        
        .eof:
            ; advance: none
            jmp .endToken
            
        .lookupTable:
            dq .none, .ident, .str, .int, .float, .newl, .symb, .comm, .indent, .dedent, .eof

        .endToken:
            mov rax, 0
            ret
        
        .continueToken:
            mov rax, 1
            ret