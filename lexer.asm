default rel
extern CreateFileA, ReadFile, CloseHandle, GetLastError

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .length: resd 1 ; length of the token
    .pointer: resq 1 ; start pointer relative to file_buffer of the token
endstruc

section .data
    GENERIC_READ equ 0x80000000
    FILE_SHARE_READ equ 1
    OPEN_EXISTING equ 3
    FILE_ATTRIBUTE_NORMAL equ 0x80
    bytesToRead equ 4096

section .bss
    file_handle resq 1
    file_buffer resb bytesToRead
    bytesRead resd 1

section .text
    global TokeniseSourceCode

    ; function - tokenises the source code (duh), with the symbol table 
    ; rcx = pointer to filepath
    TokeniseSourceCode:
        sub rsp, 40

        call OpenFile
        cmp rax, -1
        jz .generalError

        .parse:
            call ReadChunk
            cmp dword [bytesRead], 0
            jz .end

            cmp eax, 0
            jz .readError

            mov rax, 0 ; current offset from the start of file_buffer
            lea rcx, [file_buffer]

            .tokeniseChunk:
                cmp rax, dword [bytesRead]
                jz .parse

                ; symbol table?

                jmp .tokeniseChunk
        
        .generalError:
            call IdentifyError
            push rbx
            mov rbx, rax
            call CloseFile
            mov rax, rbx
            pop rbx

            add rsp, 40
            ret

        .readError:
            call CloseFile
            mov rax, -2
            add rsp, 40
            ret

        .end:
            call CloseFile
            mov rax, 0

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