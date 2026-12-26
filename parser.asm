default rel
extern ast
extern ast_nextFree
extern ast_data
extern ast_data_nextFree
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
    NODE_CALL equ 0x0A

section .bss
    filepath resb 260
    file_handle resq 1
    token_value resb 4096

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
        push r12 ; offset from start of tokens buffer of previous node
        push r13 ; pointer to current token in tokens_buffer
        push r14 ; pointer to next free slot in ast buffer
        push r15
        push rdi ; filepath pointer
        sub rsp, 40
        
        mov rbx, rdx
        mov rbp, r8
        .loop:
            ; go through each token, and check what type it is
            cmp rsi, qword [rbp]
            jz .epilogue

            mov r13, rbx
            add r13, rsi
            mov rax, [r13 + Token.type] ; hex number up to 0x08

            ; make a proper node for it
            ; check which type to assign it - for data, assign 1:1, for symbols analyse its content, for identifiers check for brackets
            ; ignore newline, comment (continue loop)
            ; if its end of file then stop the loop
            mov r14, [ast]
            add r14, [ast_nextFree]

            cmp rax, 0x01
            jz .checkForBrackets
            cmp rax, 0x06
            jz .symbolToken
            cmp rax, 0x07
            jz .continue_loop
            cmp rax, 0x05
            jz .continue_loop
            cmp rax, 0x00
            jz .continue_loop
            cmp rax, 0x08
            jz .epilogue ; likely needs to change and add checks or sm idk
            
            jmp .mapTypeAndAddNode

        .mapType:
            lea rcx, [.node_lookup]
            add rcx, rax
            movzx ecx, byte [rcx]
            ; add the rest (left pointer, right pointer stuff)

            call AddNode
        
        .symbolToken:
            mov rcx, [r13 + Token.pointer]
            call AnalyseSymbolToken

            ; then add the correct symbol node (plus, minus etc)

        .checkForBrackets:
            ; check if the next token is a symbol that is a bracket
            mov rcx, rsi
            call PeekToken

            mov rax, 1
            cmp byte [token_value], 40
            jnz .mapType
            jmp .addCallNode
        
        .addCallNode:
            ; add call node and stuff

            ; save the identifier to ast_data
            ; first get the value of the identifier into the memory
            mov rcx, [r13 + Token.pointer]
            mov edx, dword [r13 + Token.length]
            call ReadTokenValue

            lea rcx, [token_value]
            mov edx, dword [r13 + Token.length]
            call AddToASTData

            ; rax now contains the left pointer
            mov [rsp + 32], rax

            ; then put the arguments into the right pointer
            ; do that somehow

            mov rcx, NODE_CALL
            mov rdx, [rsp + 32]
            mov r8, rax
            call AddNode

        .continue_loop:
            add rsi, Token_size
            jmp .loop

        .epilogue:
            add rsp, 40
            pop rdi
            pop r15
            pop r14
            pop r13
            pop r12
            pop rsi
            pop rbp
            pop rbx
            ret
        
        .node_lookup:
            db 0, NODE_VAR, NODE_STR, NODE_INT, NODE_FLO, NODE_ADD, NODE_SUB, NODE_MUL, NODE_DIV, NODE_MOD
    
    ; function - returns the value of the next token and stores it in token_value (ascii)
    ; rcx = offset from tokens buffer of current token
    ; returns error code if failed
    PeekToken:
        ret
    
    ; function - fetches the value of a token, and stores it in token_value (ascii)
    ; rcx = start pointer of token
    ; rdx = length of token
    ; returns error code if failed
    ReadTokenValue:
        ret
    
    ; function - finds the symbol type of a token and returns the value used in the node lookup table for it
    ; rcx = start pointer of token
    ; returns error code if failed
    AnalyseSymbolToken:
        ret

    ; procedure - adds a node to the ast buffer
    ; rcx = node type
    ; rdx = left pointer
    ; r8 = right pointer
    AddNode:
        ; remmeber to deal with nextfree
        ret
    
    ; function - adds something to ast data
    ; rcx = pointer to the thing
    ; rdx = size of item in bytes
    ; returns the pointer of it in ast
    AddToASTData:
        ; add it byte by byte, incrementing the location starting with nextfree
        ; update nextfree accorindgly
        ret