default rel
extern bytecode
extern bytecode_nextFree

section .data
    PUSH_INT equ 0x00
    PUSH_STR equ 0x01
    PUSH_FLO equ 0x02
    PUSH_VAR equ 0x03
    GENERIC_POP equ 0x04
    ADD_INT equ 0x05
    SUB_INT equ 0x06
    MUL_INT equ 0x07
    QUO_INT equ 0x08
    DIV_INT equ 0x09
    MOD_INT equ 0x0A
    EXP_INT equ 0x0B
    ADD_FLO equ 0x0C
    SUB_FLO equ 0x0D
    MUL_FLO equ 0x0E
    DIV_FLO equ 0x0F
    EXP_FLO equ 0x10
    CALL_FUNC equ 0x11
    HLT_PRGM equ 0x12

section .bss
    stack resq 4096

section .text
    global Execute

    ; procedure - executes bytecode
    ; rcx = pointer to start of bytecode buffer
    ; rdx = length of bytecode buffer
    Execute:
        push rbx ; instruction pointer
        push rbp ; stack pointer
        push rsi ; bytecode nextFree pointer

        mov rbx, rcx
        mov rsi, rcx
        add rsi, rdx

        .loop:
            cmp rbx, rsi
            ; identify opcode and branch appropriately
            movzx rcx, byte [rbx]
            jmp .loop

        .end:
            pop rsi
            pop rbp ; stack pointer
            pop rbx ; instruction pointer
            ret