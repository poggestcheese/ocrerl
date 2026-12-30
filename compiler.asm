default rel
extern AppendToBuffer
extern ClearBuffer

struc Node
    .opcode: resq 1 ; type of node e.g. a number, plus, minus, print
    .value: resq 1 ; pointer to value of node
    .left: resq 1 ; pointer to left child node
    .right: resq 1 ; pointer to right child node
endstruc

section .data
    STACK_PUSH equ 0x00
    STACK_POP equ 0x01
    STACK_ADD equ 0x02
    STACK_SUB equ 0x03
    STACK_MUL equ 0x04
    STACK_QUO equ 0x05
    STACK_DIV equ 0x06
    STACK_MOD equ 0x07
    STACK_HLT equ 0x08

section .bss
    instruction resb 9

section .text
    global Compile

    ; procedure - spits out bytecode from an ast
    ; rcx = pointer to ast buffer (or node to visit)
    ; rdx = pointer to ast_data
    ; r8 = pointer to bytecode buffer
    ; r9 = pointer to bytecode_nextFree
    Compile:
        push rbx ; pointing to current node
        push rbp ; pointing to the start of bytecode buffer
        push rsi ; pointing to the start of ast_data buffer
        push rdi ; pointing to bytecode_nextFree

        mov rbx, rcx
        mov rbp, r8
        mov rsi, rdx
        mov rdi, r9
        sub rsp, 40

        .left_child:
            ; check if current node has children
            mov rcx, [rbx + Node.left]
            cmp rcx, 0
            jz .right_child

            mov rdx, rsi
            mov r8, rbp
            mov r9, rdi
            call Compile
            jmp .right_child

        .right_child:
            mov rcx, [rbx + Node.right]
            cmp rcx, 0
            jz .generateBytecode

            mov rdx, rsi
            mov r8, rbp
            mov r9, rdi
            call Compile
            jmp .generateBytecode
        
        .generateBytecode:
            ; append opcode, and if applicable operand
            ; first find the opcode appropriate for the node type
            ; then depending on the node type, load the node value as operand
            ; then append

        add rsp, 40
        pop rdi
        pop rsi
        pop rbp
        pop rbx
        ret