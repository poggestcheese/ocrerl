default rel
extern ast
extern ast_nextFree

struc Node
    .opcode: resq 1 ; type of node e.g. a number, plus, minus, print (can be either opcode or operand)
    .left: resq 1 ; pointer to left child node
    .right: resq 1 ; pointer to right child node
endstruc

section .data
    TOKEN_NONE equ 0x00
    TOKEN_IDENTIFIER equ 0x01
    TOKEN_STRING equ 0x02
    TOKEN_INTEGER equ 0x03
    TOKEN_FLOAT equ 0x04
    TOKEN_NEWLINE equ 0x05
    TOKEN_SYMBOL equ 0x06
    TOKEN_COMMENT equ 0x07
    TOKEN_ENDOFFILE equ 0x08

section .bss

section .text
    global ParseTokens

    ; function 
    ParseTokens:
        ; idk this is pretty hard, ill list how i would parse the example
        ; print(2*(1+1)) ([TOKEN_IDENTIFIER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_SYMBOL])
        
        ; for an identifier followed by a bracket, 
        
    AddNode:
    
    PeekToken: