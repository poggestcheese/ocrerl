default rel
extern Print

struc Paper
    .type: resb 1
    .value: resq 1
endstruc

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

    integer equ 0x01
    string equ 0x02
    float equ 0x03

section .bss
    stack resb 4096
    var_value resq 1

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

        .opcode:
            cmp rbx, rsi
            ; identify opcode and branch appropriately
            movzx rcx, byte [rbx]

        .end:
            pop rsi
            pop rbp ; stack pointer (top 8 bytes)
            pop rbx ; instruction pointer
            ret
        
        .opcode_lookup:
            dq .push_int, .push_str, .push_flo, .push_var, .generic_pop, .add_int, .sub_int, .mul_int, .quo_int, .div_int, .mod_int, .exp_int, .add_flo, .sub_flo, .mul_flo, .div_flo, .exp_flo, .call_func, .hlt_prgm
        
        .opcodes:
            .push_int:
                inc rbx
                mov rax, qword [rbx]

                add rbp, 8
                mov byte [rbp + Paper.type], integer
                mov qword [rbp + Paper.value], rax

                add rbx, 8
                jmp .opcode
                
            .push_str:
                inc rbx
                mov rax, qword [rbx]

                add rbp, 8
                mov byte [rbp + Paper.type], string
                mov qword [rbp + Paper.value], rax

                add rbx, 8
                jmp .opcode
                
            .push_flo:
                inc rbx
                mov xmm0, qword [rbx]

                add rbp, 8
                mov byte [rbp + Paper.type], float
                movsd qword [rbp + Paper.value], xmm0

                add rbx, 8
                jmp .opcode

            .push_var:
                ; look up the variable value then push that
                inc rbx
                mov rax, qword [rbx] ; variable identifier

                ; look up the variable value

                add rbx, 8
                jmp .opcode

            .generic_pop:
                mov qword [rbp], 0

                inc rbx
                jmp .opcode

            .add_int:
                inc rbx
                jmp .opcode
                
            .sub_int:
                inc rbx
                jmp .opcode
                
            .mul_int:
                inc rbx
                jmp .opcode

            .quo_int:
                inc rbx
                jmp .opcode

            .div_int:
                inc rbx
                jmp .opcode
                
            .mod_int:
                inc rbx
                jmp .opcode
                
            .exp_int:
                inc rbx
                jmp .opcode
                
            .add_flo:
                inc rbx
                jmp .opcode

            .sub_flo:
                inc rbx
                jmp .opcode
                
            .mul_flo:
                inc rbx
                jmp .opcode

            .div_flo:
                inc rbx
                jmp .opcode

            .exp_flo:
                inc rbx
                jmp .opcode
                
            .call_func:
                inc rbx
                jmp .operand
                
            .hlt_prgm:
                jmp .end
    
    ; procedure - fetches the value of a variable and places it in var_value
    ; rcx = pointer to variable name
    ; returns the data type in rax
    FetchVariableValue: