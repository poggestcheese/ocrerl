default rel
extern CreateFileA, ReadFile, CloseHandle, GetLastError, tokens, tokens_nextFree, ClearBuffer

; add escaping later?
; integers being absorbed into mod, div, exp as part of the operator

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .pointer: resq 1 ; start pointer of the token relative to the file
    .length: resd 1 ; length of the token
endstruc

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
    TOKEN_SYMBOL equ 0x06
    TOKEN_COMMENT equ 0x07
    TOKEN_ENDOFFILE equ 0x08

section .bss
    file_handle resq 1
    file_buffer resb bytesToRead
    bytesRead resd 1

section .text
    global TokeniseSourceCode
    global OpenFile
    global CloseFile

    ; function - tokenises the source code (duh)
    ; rcx = pointer to filepath
    TokeniseSourceCode:
        ; input = print("hello world" + 1 + 2.01) // comment
        ; output = [TOKEN_IDENTIFIER] [TOKEN_SYMBOL] [TOKEN_STRING] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_FLOAT] [TOKEN_SYMBOL] [TOKEN_COMMENT] [TOKEN_NEWLINE]

        ; open file
        ; read chunk of file, then for each chunk:

        ; set token_type based on the first character:
        ; none = space
        ; identifier = letter or underscore
        ; string = single speech mark or double speech mark
        ; integer = digit
        ; float = dot (if current token type is integer and come across a dot, change token type to dot)
        ; newline = lf (discard cr as whitespace), reset indentation depth register
        ; symbol = any other symbol
        ; comment = slash (only set this as token type if the character before was also a slash, so check if current token type is symbol, then check the character start pointer in file, only change if those parameters met)
        ; eof = no more bytes left to read
        ; throw syntax error if current token is string

        ; FOR slash, 

        push rbx ; current token type
        push rbp ; current token start pointer relative to file offset
        push rsi ; current token length
        push rdi ; current character offset from the start of this chunk
        push r12 ; current char token type
        push r13 ; current chunk, starting from 0
        push r14 ; current character ascii
        push r15 ; type of quotation mark used to open a string (ascii value)

        ; store previous character ascii in [rsp + 32]
        ; 2nd last in [rsp + 40]
        ; 3rd last in [rsp + 48]
        sub rsp, 56

        lea rdx, [file_handle]
        call OpenFile
        cmp rax, -1
        jz .unclosableUnidentifiableError

        xor rbx, rbx
        xor rbp, rbp
        xor rsi, rsi
        xor rdi, rdi
        xor r12, r12
        mov r13, -1
        xor r14, r14
        xor r15, r15

        .processChunk:
            inc r13

            lea rcx, [file_handle]
            lea rdx, [file_buffer]
            call ReadChunk
            cmp rax, 0
            jz .closableUnidentifiableError

            cmp dword [bytesRead], 0
            jz .endOfFile

            xor rdi, rdi
            
            ; loop through each byte in file_buffer
            .loop:
                mov eax, [bytesRead]
                cmp edi, eax
                jz .processChunk

                ; for first char, start a new token
                ; identify the matching token type for this char
                lea rcx, [file_buffer]
                add rcx, rdi
                movzx rcx, byte [rcx]
                mov r14, rcx
                call IdentifyTokenType
                mov r12, rax

                ; compare current token type with the token type that is matched by the current char
                cmp rbx, rax
                jnz .endToken
                ; if they match, make further checks on what to do (e.g. for integer, continue the token but for string check if the character matches the start quote mark then end token)
                ; if mismatch, end current token and start a new one

                ; add indents and dedent supports later

                .tokenMatch:
                    ; for integer, continue token
                    ; for string, check if the character matches the same one in r15, then end token, if not continue token
                    ; for symbol, end and start new token
                    ; for identifier, the start was a underscore or letter, so continue token
                    ; for float, syntax error since you cant have two decimal points on a number
                    ; for newline, end and start new token
                    ; for comment, the slash is part of the token so continue token
                    ; for none, this means double space so you continue
                    ; for eof, wtf
                    cmp rax, TOKEN_INTEGER
                    jz .continueToken
                    cmp rax, TOKEN_STRING
                    jz .stringCheck
                    cmp rax, TOKEN_SYMBOL
                    jz .symbolCheck
                    cmp rax, TOKEN_IDENTIFIER
                    jz .continueToken
                    cmp rax, TOKEN_FLOAT
                    jz .doubleDotSyntaxError
                    cmp rax, TOKEN_NONE
                    jz .continueToken
                    cmp rax, TOKEN_NEWLINE
                    jz .endToken
                    cmp rax, TOKEN_ENDOFFILE
                    jz .lexerError
                    
                    .stringCheck:
                        cmp r14, r15
                        jz .bypassCheck
                        jmp .continueToken
                    
                    .symbolCheck:
                        cmp [rsp + 32], r14
                        jz .commentCheck
                        jmp .endToken
                    
                    .commentCheck:
                        cmp r14, 47
                        ; double slash, convert current token to comment and continue
                        jnz .endToken

                        mov rbx, TOKEN_COMMENT
                        jmp .continueToken
                    
                .startToken:
                    ; if its a string, also initialise r15
                    ; but if we just ended a string then don't
                    cmp rbx, 2
                    jz .continueStartToken
                    cmp r14, 34
                    jz .initialiseR15
                    cmp r14, 39
                    jz .initialiseR15

                    .continueStartToken:
                        mov rax, r13
                    mov rcx, bytesToRead
                    mul rcx
                    add rax, rdi

                    cmp rbx, 2
                    jz .bypassResetTokenType ; we just ended a string, therefore set token type to NONE since string token already processed
                    mov rbx, r12
                    jmp .continueReset

                    .bypassResetTokenType:
                        mov rbx, 0

                    .continueReset:
                        mov rbp, rax
                        mov rsi, 0

                    jmp .continueToken

                    .initialiseR15:
                        mov r15, r14
                        jmp .continueStartToken

                .continueToken:
                    inc rsi
                    inc rdi

                    mov rax, qword [rsp + 40]
                    mov qword [rsp + 48], rax
                    mov rax, qword [rsp + 32]
                    mov qword [rsp + 40], rax
                    mov qword [rsp + 32], r14
                    jmp .loop

                .endToken:
                    cmp rbx, TOKEN_STRING
                    jz .continueToken
                    cmp rbx, TOKEN_NONE
                    jz .firstToken
                    cmp rbx, TOKEN_FLOAT
                    jz .checkInt
                    cmp rbx, TOKEN_IDENTIFIER
                    jz .checkInt
                    cmp rbx, TOKEN_COMMENT
                    jz .checkNewLine
                    cmp rbx, TOKEN_INTEGER
                    jz .checkFloat

                    .bypassCheck:
                        mov r12, rax

                    mov ecx, ebx
                    mov rdx, rbp
                    mov r8d, esi
                    call AddToken

                    cmp rax, -1
                    jz .closableIdentifiableError
                    jmp .startToken

                    .checkInt:
                        cmp r12, TOKEN_INTEGER
                        jz .checkIfOperator
                        jmp .bypassCheck
                    
                    .checkNewLine:
                        cmp r12, TOKEN_NEWLINE
                        jnz .continueToken
                        jmp .bypassCheck
                    
                    .checkFloat:
                        cmp r12, TOKEN_FLOAT
                        jnz .bypassCheck

                        mov rbx, TOKEN_FLOAT
                        jmp .continueToken
                    
                    .checkIfOperator:
                        ; check if the identifier is three characters long before the int
                        ; if so, read three bytes from the start pointer
                        ; if they are mod, exp or div, jmp to bypass check
                        cmp rsi, 3
                        jnz .continueToken

                        cmp qword [rsp + 48], 68
                        jz .checkDiv
                        cmp qword [rsp + 48], 77
                        jz .checkMod
                        cmp qword [rsp + 48], 69
                        jz .checkExp
                        jmp .continueToken
                    
                    .checkDiv:
                        cmp qword [rsp + 40], 73
                        jnz .continueToken
                        cmp qword [rsp + 32], 86
                        jz .bypassCheck
                        jnz .continueToken
                    
                    .checkMod:
                        cmp qword [rsp + 40], 79
                        jnz .continueToken
                        cmp qword [rsp + 32], 68
                        jz .bypassCheck
                        jnz .continueToken
                    
                    .checkExp:
                        cmp qword [rsp + 40], 88
                        jnz .continueToken
                        cmp qword [rsp + 32], 80
                        jz .bypassCheck
                        jnz .continueToken
                
                .firstToken:
                    mov r12, rax
                    jmp .startToken

        .endOfFile:
            ; check for unclosed string
            ; end the existing token
            ; add eof token
            cmp rbx, TOKEN_STRING
            jz .unclosedStringSyntaxError

            ; check first there is a token to be ended
            cmp rbx, TOKEN_NONE
            jz .skipCutscene

            mov ecx, ebx
            mov rdx, rbp
            mov r8d, esi
            call AddToken

            cmp rax, -1
            jz .closableIdentifiableError

            .skipCutscene:
                mov rax, r13
            mov rcx, bytesToRead
            mul rcx
            add rax, rdi

            mov ecx, TOKEN_ENDOFFILE
            mov rdx, rax
            mov r8d, 1
            call AddToken

            cmp rax, -1
            jz .closableIdentifiableError

            lea rcx, [file_handle]
            call CloseFile

            jmp .epilogue
        
        .unclosedStringSyntaxError:
            mov rax, -12
            jmp .closableIdentifiableError
        
        .doubleDotSyntaxError:
            mov rax, -11
            jmp .closableIdentifiableError
                    
        .lexerError:
            mov rax, -101
            jmp .closableIdentifiableError

        .unclosableUnidentifiableError:
            call IdentifyError
            jmp .epilogue
        
        .unclosableIdentifiableError:
            jmp .epilogue

        .closableUnidentifiableError:
            call IdentifyError
            mov rbx, rax

            lea rcx, [file_handle]
            call CloseFile
            mov rax, rbx

            jmp .epilogue

        .closableIdentifiableError:
            mov rbx, rax

            lea rcx, [file_handle]
            call CloseFile
            mov rax, rbx
            jmp .epilogue

        .epilogue:
            add rsp, 56
            pop r15
            pop r14
            pop r13
            pop r12
            pop rdi
            pop rsi
            pop rbp
            pop rbx
            ret
        
    ; function - identifies the specific error after one occurs and sends a specific code to be branched and sent to main.asm later
    ; future: add all the error codes
    ; returns the error code in rax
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
    ; rcx = pointer to file path
    ; rdx = pointer to where handle will be written to
    ; returns -1 if the operation fails (add this later)
    OpenFile:
        push rbx
        mov rbx, rdx
        sub rsp, 64

        mov edx, GENERIC_READ
        mov r8d, FILE_SHARE_READ
        mov r9d, 0
        mov dword [rsp + 32], OPEN_EXISTING
        mov dword [rsp + 40], FILE_ATTRIBUTE_NORMAL
        mov qword [rsp + 48], 0
        call CreateFileA
        cmp rax, -1
        jz .epilogue
        mov qword [rbx], rax

        .epilogue:
            add rsp, 64
            pop rbx
            ret
    
    ; function - reads a chunk of the file
    ; rcx = pointer to file handle
    ; rdx = pointer to file buffer
    ; returns 0 if the operation fails, fills file_buffer with bytes, sets bytesRead to the number of bytes read
    ReadChunk:
        sub rsp, 40

        mov rcx, [rcx]
        mov r8d, bytesToRead
        lea r9, bytesRead
        mov qword [rsp + 32], 0
        call ReadFile

        add rsp, 40
        ret

    ; procedure - closes file handle
    ; rcx = pointer to file handle
    CloseFile:
        sub rsp, 40

        mov rcx, [rcx]
        call CloseHandle

        add rsp, 40
        ret

    ; function - adds a new token to the tokens buffer
    ; ecx = token type
    ; rdx = token start pointer
    ; r8d = token length
    ; returns -1 if buffer is full
    AddToken:
        cmp qword [tokens_nextFree], 4096 * Token_size
        jae .fullError

        lea rax, [tokens]
        add rax, qword [tokens_nextFree]

        mov dword [rax + Token.type], ecx
        mov qword [rax + Token.pointer], rdx
        mov dword [rax + Token.length], r8d

        ; increase token next free
        mov rax, [tokens_nextFree]
        add rax, Token_size
        mov qword [tokens_nextFree], rax
        jmp .end

        .fullError:
            mov rax, -1
            jmp .end
        
        .end:
            ret
    
    ; function - returns the token type a character would belong to
    ; rcx = ascii
    ; returns the hex value of the token type in rax
    IdentifyTokenType:
        lea rax, [.ascii_lookup]
        add rax, rcx
        movzx rax, byte [rax]
        ret

        .ascii_lookup:
            db TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NEWLINE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_NONE, TOKEN_SYMBOL, TOKEN_STRING, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_STRING, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_FLOAT, TOKEN_SYMBOL, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_INTEGER, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_IDENTIFIER, TOKEN_SYMBOL, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_IDENTIFIER, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_SYMBOL, TOKEN_NONE