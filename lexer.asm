default rel
extern CreateFileA, ReadFile, CloseHandle

section .data
    GENERIC_READ equ 0x80000000
    FILE_SHARE_READ equ 1
    OPEN_EXISTING equ 3
    FILE_ATTRIBUTE_NORMAL equ 0x80

section .bss
    file_handle resq 1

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
        mov edx, GENERIC_READ
        mov r8d, FILE_SHARE_READ
        mov r9d, 0
        mov dword [rsp + 32], OPEN_EXISTING
        mov dword [rsp + 40], FILE_ATTRIBUTE_NORMAL
        mov qword [rsp + 48], 0
        call CreateFileA
        mov qword [file_handle], rax