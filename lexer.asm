default rel
extern CreateFileA, ReadFile, CloseHandle

section .data
    GENERIC_READ equ 0x80000000
    FILE_SHARE_READ equ 1
    OPEN_EXISTING equ 3
    FILE_ATTRIBUTE_NORMAL equ 0x80
    bytesToRead equ 4096

section .bss
    file_handle resq 1
    file_buffer resb bytesToRead

section .text
    global TokeniseSourceCode

    ; function 
    TokeniseSourceCode:
        .parse:
        
        .end:
            ret
    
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
    ; returns 0 if the operation fails (usually when there is nothing left to read)
    ReadChunk:
        sub rsp, 40

        mov rcx, [file_handle]
        lea rdx, [file_buffer]
        mov r8d, bytesToRead
        mov r9, 0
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