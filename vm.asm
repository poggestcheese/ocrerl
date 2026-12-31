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

    instruction_pointer resq 1
    stack_pointer resq 1

section .text
    global Execute

    ; procedure - executes bytecode
    ; rcx = pointer to start of bytecode buffer
    ; rdx = length of bytecode buffer
    Execute:
        push rsi ; bytecode nextFree value
        sub rsp, 32

        mov rsi, rcx
        add rsi, rdx

        mov qword [instruction_pointer], rcx
        lea rax, [stack]
        mov qword [stack_pointer], rax

        .loop:
            cmp qword [instruction_pointer], rsi
            jae .end

            ; identify opcode and branch appropriately
            movzx rcx, byte [instruction_pointer]
            lea rdx, [.opcode_lookup]
            add rdx, rcx
            mov r11, rdx

            call [r11]
            jmp .loop

        .end:
            add rsp, 32
            pop rsi
            ret
        
        .opcode_lookup:
            dq PushInt, PushStr, PushFlo, PushVar, GenericPop, AddInt, SubInt, MulInt, QuoInt, DivInt, ModInt, ExpInt, AddFlo, SubFlo, MulFlo, DivFlo, ExpFlo, CallFunc, Hlt
    
    ; procedure - fetches the value of a variable and places it in var_value
    ; rcx = pointer to variable name
    ; returns the data type in rax
    FetchVariableValue:
    
    ; procedure - pushes an integer to the stack, adjusts the pointers as necessary
    PushInt:
        ret
                
    PushStr:
        ; tbd: 
        ret
                
    PushFlo:
        ; tbd
        ret

    PushVar:
        ; tbd
        ret

    GenericPop:
        ; tbd
        ret

    AddInt:
        ; tbd
        ret
                
    SubInt:
        ; tbd
        ret
                
    MulInt:
        ; tbd
        ret

    QuoInt:
        ; tbd
        ret

    DivInt:
        ; tbd
        ret
                
    ModInt:
        ; tbd
        ret
                
    ExpInt:
        ; tbd
        ret
                
    AddFlo:
        ; tbd
        ret

    SubFlo:
        ; tbd
        ret
                
    MulFlo:
        ; tbd
        ret

    DivFlo:
        ; tbd
        ret

    ExpFlo:
        ; tbd
        ret
                
    CallFunc:
        ; tbd
        ret
                
    HltPrgm:
        mov qword [instruction_pointer], -1
        ret