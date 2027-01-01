default rel
extern Print
; future: negative numbers
; future: safeguards on each execution function e.g. addint should expect two integers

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
    floaty equ 0x03

section .bss
    stack resb 4096
    var_value resq 1

    instruction_pointer resq 1
    stack_pointer resq 1

section .text
    global Execute
    global ExpInt

    ; procedure - executes bytecode
    ; rcx = pointer to start of bytecode buffer
    ; rdx = length of bytecode buffer
    ; r8 = pointer to start of strings bfufer
    Execute:
        push rsi ; bytecode nextFree value
        push rdi ; strings buffer pointer
        sub rsp, 40

        mov rsi, rcx
        add rsi, rdx
        mov rdi, r8

        mov qword [instruction_pointer], rcx
        lea rax, [stack]
        sub rax, Paper_size
        mov qword [stack_pointer], rax

        .loop:
            cmp qword [instruction_pointer], rsi
            jae .end

            ; identify opcode and branch appropriately
            mov rax, qword [instruction_pointer]
            movzx rax, byte [rax] ; value of opcode
            lea rdx, [.opcode_lookup]

            mov rcx, rdi
            call [rdx + rax * 8]
            jmp .loop

        .end:
            mov rax, qword [stack_pointer]
            mov rax, qword [rax + Paper.value]

            add rsp, 40
            pop rdi
            pop rsi
            ret
        
        .opcode_lookup:
            dq PushInt, PushStr, PushFlo, PushVar, GenericPop, AddInt, SubInt, MulInt, QuoInt, DivInt, ModInt, ExpInt, AddFlo, SubFlo, MulFlo, DivFlo, ExpFlo, CallFunc, HltPrgm
    
    ; procedure - fetches the value of a variable and places it in var_value
    ; rcx = pointer to variable name
    ; returns the data type in rax
    FetchVariableValue:
    
    ; procedure - pushes an integer to the stack, adjusts the pointers as necessary
    PushInt:
        inc qword [instruction_pointer] ; consume opcode
        add qword [stack_pointer], Paper_size

        mov rax, qword [instruction_pointer]
        add qword [instruction_pointer], 8
        mov rax, [rax]

        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], integer
        mov qword [rcx + Paper.value], rax
        ret
    
    ; procedure - pushes a string to the stack
    ; rcx = pointer to the start of the strings buffer
    PushStr:
        ; tbd: consume opcode, fetch string pointer from operand, turn that into an absolute pointer, put it in the stack
        inc qword [instruction_pointer]
        add qword [stack_pointer], Paper_size

        mov rax, qword [instruction_pointer]
        add qword [instruction_pointer], 8
        mov rax, [rax]

        add rax, rcx
        
        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], string
        mov qword [rcx + Paper.value], rax
        ret
                
    PushFlo:
        ; tbd: consume opcode, fetch float from operand, put it in the stack
        inc qword [instruction_pointer] ; consume opcode
        add qword [stack_pointer], Paper_size

        mov rax, qword [instruction_pointer]
        add qword [instruction_pointer], 8
        movsd xmm0, [rax]

        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], floaty
        movsd qword [rcx + Paper.value], xmm0
        ret

    PushVar:
        ; tbd: consume opcode fetch variable name from operand, fetch variable value, put it in the stack with correct data type
        inc qword [instruction_pointer] ; consume opcode
        add qword [stack_pointer], Paper_size

        mov rax, qword [instruction_pointer]
        add qword [instruction_pointer], 8
        mov rax, [rax] ; variable name

        mov rcx, rax
        call FetchVariableValue
        ; rax = data type, memory = value

        mov rcx, qword [stack_pointer]
        mov rdx, [var_value]
        mov qword [rcx + Paper.type], rax
        mov qword [rcx + Paper.value], rdx
        ret

    GenericPop:
        inc qword [instruction_pointer]
        mov rax, qword [stack_pointer]
        mov qword [rax], 0
        sub qword [stack_pointer], Paper_size
        ret

    AddInt:
        ; tbd: consume opcode, fetch top item, fetch second item, add them together, push result onto stack
        inc qword [instruction_pointer]

        mov rax, qword [stack_pointer]
        mov rax, [rax + Paper.value] ; top item
        
        mov rcx, qword [stack_pointer]
        mov byte [rcx + Paper.type], 0
        mov qword [rcx + Paper.value], 0

        sub qword [stack_pointer], Paper_size
        mov rcx, qword [stack_pointer]
        mov rcx, [rcx + Paper.value] ; second item

        add rax, rcx

        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], integer
        mov qword [rcx + Paper.value], rax
        ret
                
    SubInt:
        ; tbd: consume opcode, fetch top item, fetch second item, subtract them, push result onto stack
        inc qword [instruction_pointer]

        mov rax, qword [stack_pointer]
        mov rax, [rax + Paper.value] ; top item

        mov rcx, qword [stack_pointer]
        mov byte [rcx + Paper.type], 0
        mov qword [rcx + Paper.value], 0

        sub qword [stack_pointer], Paper_size
        mov rcx, qword [stack_pointer]
        mov rcx, [rcx + Paper.value] ; second item

        sub rcx, rax

        mov rax, qword [stack_pointer]
        mov qword [rax + Paper.type], integer
        mov qword [rax + Paper.value], rcx
        ret
                
    MulInt:
        ; tbd: consume opcode, fetch top item, fetch second item, multiply them together, push result onto stack
        inc qword [instruction_pointer]

        mov rax, qword [stack_pointer]
        mov rax, [rax + Paper.value] ; top item

        mov rcx, qword [stack_pointer]
        mov byte [rcx + Paper.type], 0
        mov qword [rcx + Paper.value], 0

        sub qword [stack_pointer], Paper_size
        mov rcx, qword [stack_pointer]
        mov rcx, [rcx + Paper.value] ; second item

        mul rcx

        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], integer
        mov qword [rcx + Paper.value], rax
        ret

    QuoInt:
        ; tbd: consume opcode, fetch top item, fetch second item, divide them, push quotient onto stack
        inc qword [instruction_pointer]

        mov rax, qword [stack_pointer]
        mov rcx, [rax + Paper.value] ; top item

        mov rax, qword [stack_pointer]
        mov byte [rax + Paper.type], 0
        mov qword [rax + Paper.value], 0

        sub qword [stack_pointer], Paper_size
        mov rax, qword [stack_pointer]
        mov rax, [rax + Paper.value] ; second item

        ; dividend = top, divisor = second
        xor rdx, rdx
        div rcx

        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], integer
        mov qword [rcx + Paper.value], rax
        ret

    DivInt:
        ; tbd: consume opcode, fetch top item, fetch second item, cast them into floats, divide them, push result onto stack
        inc qword [instruction_pointer]

        ret
                
    ModInt:
        ; tbd: consume opcode, fetch top item, fetch second item, divide them, push remainder onto stack
        inc qword [instruction_pointer]

        mov rax, qword [stack_pointer]
        mov rcx, [rax + Paper.value] ; top item

        mov rax, qword [stack_pointer]
        mov byte [rax + Paper.type], 0
        mov qword [rax + Paper.value], 0

        sub qword [stack_pointer], Paper_size
        mov rax, qword [stack_pointer]
        mov rax, [rax + Paper.value] ; second item

        ; dividend = top, divisor = second
        xor rdx, rdx
        div rcx

        mov rcx, qword [stack_pointer]
        mov qword [rcx + Paper.type], integer
        mov qword [rcx + Paper.value], rdx
        ret
                
    ExpInt:
        ; tbd: consume opcode, fetch top item, fetch second item, multiply top item by itself for second number number of times, push result onto stack
        inc qword [instruction_pointer]

        mov rax, qword [stack_pointer]
        mov rcx, [rax + Paper.value] ; top item (power)

        mov rax, qword [stack_pointer]
        mov byte [rax + Paper.type], 0
        mov qword [rax + Paper.value], 0

        sub qword [stack_pointer], Paper_size
        mov rax, qword [stack_pointer]
        mov rax, [rax + Paper.value] ; second item

        ; anything to the power of 0 is 1
        mov rdx, rax
        mov rax, 1
        cmp rcx, 0
        jz .end
        mov rax, rdx

        mov r8, rax

        ; power = top, number = second
        .loop:
            dec rcx
            cmp rcx, 0
            jz .end
            xor rdx, rdx
            mul r8
            jmp .loop

        .end:
            mov rcx, qword [stack_pointer]
            mov qword [rcx + Paper.type], integer
            mov qword [rcx + Paper.value], rax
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