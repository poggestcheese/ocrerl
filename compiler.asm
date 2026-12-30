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

section .bss
    node_pointer resq 1 ; points to current node in ast

section .text
    global Compile

    ; procedure - spits out bytecode from an ast
    ; rcx = pointer to ast buffer
    ; rdx = pointer to ast_nextfree
    ; r8 = pointer to ast_data
    ; r9 = pointer to ast_data_nextfree
    ; [rsp + 32] = pointer to bytecode buffer
    ; [rsp + 40] = pointer to bytecode_nextFree
    Compile:
        mov qword [node_pointer], rcx