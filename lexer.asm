default rel
extern CreateFileA, ReadFile, CloseHandle, GetLastError

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .length: resd 1 ; length of the token
    .pointer: resq 1 ; start pointer relative to file_buffer of the token
endstruc

section .rdata
    token_lookup:
        dq .none
        dq .ident
        dq .str
        dq .int
        dq .float
        dq .newl
        dq .op
        dq .symbol
        dq .comment
        dq .eof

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
    TOKEN_OPERATOR equ 0x06
    TOKEN_OTHERSYMBOL equ 0x07
    TOKEN_COMMENT equ 0x08
    TOKEN_ENDOFFILE equ 0x09

section .bss
    file_handle resq 1
    file_buffer resb bytesToRead
    bytesRead resd 1
    tokens resb Token_size * 4096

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
        push rsi
        push rdi
        sub rsp, 40

        xor rbx, rbx
        xor r12, r12
        xor r13, r13
        xor r14, r14
        xor r15, r15
        xor rbp, rbp
        xor rsi, rsi
        xor rdi, rdi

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

            .checkChunk:
                cmp r15, dword [bytesRead]
                jz .parse

                ; move the pointer to the end of each token
                ; save type of token to r12
                ; save length of token to r13, to be incremented with each increment of r15 and reset with the setting of a new token
                ; save start pointer of token to r14
                ; if r12 = closing symbol (save specific symbol ascii) e.g. speech marks, move pointer by 1 until the same symbol is found then increment by 1 again
                ; if r12 = any other symbol, move pointer by 1
                ; if r12 = number, move pointer by 1 until non number reached, then change r12 to new type
                ; if r12 = letter, move pointer by 1 until non letter/number/underscore reached, then change r12 to new type
                ; whitespace = move until not whitespace
                ; if it ends mid token call .parse again, shld pick up again since used non volatile registers

                ; save to rdx the value of the character (ascii)
                ; check the ascii's type, then jump to its corresponding function using lookup table
                mov rdx, r15
                movzx edx, byte [rdx + rbp]
                lea r8, [token_lookup]
                jmp qword [r8 + rdx * 8]
            
            .none:
                ; no current token, assign a new one based on the ascii
                ; call nextchunk
            
            .ident:
                ; current token is an identifier
                ; check ascii is number, letter, or underscore then continue (nextChar)
                ; if it isn't, jump to end current token
                cmp rdx, 48
            
            .str:
                ; current token is a string
                ; check ascii is not a speech mark then continue (nextChar)
                ; if it is a speech mark jump to end current token
            
            .int:
                ; current token is an integer
                ; check ascii is a digit then continue (nextChar)
                ; if it isn't jump to end current token
            
            .float:
                ; current token is a float
                ; this one is complex because of the dot but ill figure it out
            
            .nextChar:
                ; increment length, eax, the works
            
            .endCurrentToken:
                ; add the token struc to the tokens buffer
                ; reset all registers   
        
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