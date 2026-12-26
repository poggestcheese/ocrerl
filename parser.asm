default rel
extern ast
extern ast_nextFree
extern ReadFile
extern SetFilePointerEx
extern OpenFile

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .pointer: resq 1 ; start pointer of the token relative to the file
    .length: resd 1 ; length of the token
endstruc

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

    NODE_STR equ 0x01
    NODE_INT equ 0x02
    NODE_FLO equ 0x03
    NODE_VAR equ 0x04
    NODE_ADD equ 0x05
    NODE_SUB equ 0x06
    NODE_MUL equ 0x07
    NODE_DIV equ 0x08
    NODE_MOD equ 0x09

section .bss
    filepath resb 260
    file_handle resq 1

section .text
    global ParseTokens

    ; function - parses tokens and returns an ast
    ; rcx = pointer to filepath
    ; rdx = pointer to tokens buffer
    ; r8 = pointer to tokens_nextFree
    ; returns an error code in rax upon failure or syntax error etc
    ParseTokens:
        ; idk this is pretty hard, ill list how i would parse the example
        ; print(2*(1+1)) ([TOKEN_IDENTIFIER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_SYMBOL])
    
        ; for an integer/string/float/identifier by itself, process that as an indiviudal node with left pointer to the data
        ; for an identifier followed by a bracket, add a new node with the type of node being NODE_CALL, left pointer being the identifier name, right pointer to a buffer full of the arguments
        ; for a mathematical operator, add new node with type of node being NODE_[operator here], left pointer to the left int/float/identifier node, right pointer to the right int/float/identifier node

        push rbx ; tokens buffer pointer
        push rbp ; tokens_nextFree pointer
        push rsi ; current offset from start of tokens buffer
        sub rsp, 32
        
        mov rbx, rdx
        mov rbp, r8
        .loop:
            ; go through each token
            cmp rsi, qword [rbp]
            jz .epilogue



            add rsi, Token_size
            jmp .loop

        .epilogue:
            add rsp, 32
            pop rsi
            pop rbp
            pop rbx
            ret
        
    AddNode:
    
    PeekToken:
    
    ReadTokenValue: