default rel
extern ast
extern ast_nextFree
extern ast_data
extern ast_data_nextFree
extern AppendToBuffer
extern ClearBuffer

struc Node
    .opcode: resq 1 ; type of node e.g. a number, plus, minus, print
    .value: resq 1 ; pointer to value of node
    .left: resq 1 ; pointer to left child node
    .right: resq 1 ; pointer to right child node
endstruc

section .data

section .bss
    bytecode resb 4096
    bytecode_nextFree resq 1
    node_pointer resq 1


section .text
    global Compile

    Compile:
        ; 