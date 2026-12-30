default rel
extern ast
extern ast_nextFree
extern ast_data
extern ast_data_nextFree
extern ReadFile
extern SetFilePointerEx
extern OpenFile
extern ClearBuffer
extern CloseFile

; [[0,0,0,0], [2,1,0,0], [2,2,0,0], [7,0,32,64], [2,2,0,0], [2,3,0,0], [2,4,0,0], [7,0,160,192]]

; future: include support for if, else if not just functions and maths
; future: in each parse function, if calling each other check if errored is selected (set to 1)

struc Token
    .type: resd 1 ; hex value of the token (identifier, etc)
    .pointer: resq 1 ; start pointer of the token relative to the file
    .length: resd 1 ; length of the token
endstruc

struc Node
    .opcode: resq 1 ; type of node e.g. a number, plus, minus, print
    .value: resq 1 ; pointer to value of node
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

    FILE_BEGIN equ 0x00

    NODE_STR equ 0x01
    NODE_INT equ 0x02
    NODE_FLO equ 0x03
    NODE_VAR equ 0x04
    NODE_ADD equ 0x05
    NODE_SUB equ 0x06
    NODE_MUL equ 0x07
    NODE_DIV equ 0x08
    NODE_QUO equ 0x09
    NODE_MOD equ 0x0A
    NODE_EXP equ 0x0B
    NODE_CALL equ 0x0C

section .bss
    file_handle resq 1
    token_value resb 4096
    token_value_nextFree resq 1
    token_pointer resq 1
    errored resb 1

section .text
    global ParseTokens
    global ParseSingle

    ; function - parses tokens and returns an ast
    ; rcx = pointer to filepath
    ; rdx = pointer to tokens buffer
    ; r8 = pointer to tokens_nextFree
    ; returns an error code in rax upon failure or syntax error etc
    ParseTokens:
        ; idk this is pretty hard, ill list how i would parse the example
        ; print(2*(1+1)) ([TOKEN_IDENTIFIER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_INTEGER] [TOKEN_SYMBOL] [TOKEN_SYMBOL])
        ; parsemaths handles anything to do with maths, logic or things in brackets (excl functions), calls parsesingle for each identifier/number
        ; parsesingle handles any single numbers or identifiers, calls parsefunction for any functions by peeking ahead
        ; parsefunction handles any functions

        ; so so this is just a wrapper function to make sure things keep on going
        ; and also to skip any newlines and other useless stuff

        push rbx ; filepath
        push rbp ; tokens buffer
        push rsi ; nextfree
        mov rbx, rcx
        mov rbp, rdx
        mov rsi, r8
        sub rsp, 32

        lea rcx, [ast_data]
        lea rdx, [ast_data_nextFree]
        mov r8b, 1
        call ClearBuffer

        lea rcx, [ast]
        lea rdx, [ast_nextFree]
        mov r8b, 1
        call ClearBuffer

        mov qword [ast_nextFree], Node_size

        ; initialise the memory variables here
        mov qword [token_pointer], 0

        .loop:
            ; check if token pointer points to the end of the buffer
            mov rax, qword [rsi]
            cmp qword [token_pointer], rax
            jae .epilogue

            ; check token type, skip if its a comment or newline etc
            mov rax, [token_pointer]
            add rax, rbp
            mov eax, dword [rax + Token.type]

            lea rcx, [.token_lookup]
            jmp [rcx + rax * 8]
        
        .proceed:
            mov rcx, rbx
            mov rdx, rbp
            mov r8, rsi
            mov r9, 1
            call ParseMaths

            cmp byte [errored], 1
            jz .error

            jmp .loop
        
        .skip:
            mov rax, qword [token_pointer]
            add rax, Token_size
            mov qword [token_pointer], rax
            jmp .loop

        .token_lookup:
            dq .skip, .proceed, .proceed, .proceed, .proceed, .skip, .proceed, .skip, .skip
        
        .error:
            mov rax, -13
            jmp .epilogue

        .epilogue:
            add rsp, 32
            pop rsi
            pop rbp
            pop rbx
            ret
    
    ; function - returns the value of the next token and stores it in token_value (ascii)
    ; rcx = current token pointer
    ; rdx = filepath
    ; r8 = pointer to tokens
    ; r9 = pointer to tokens_nextFree
    ; returns error code if failed (-1 = no next token), 0 on success
    PeekToken:
        sub rsp, 40

        add rcx, Token_size ; next token pointer (offset)
        mov rax, -1
        cmp [r9], rcx
        jbe .epilogue

        add r8, rcx
        mov rcx, [r8 + Token.pointer]
        mov r9, rdx
        mov edx, [r8 + Token.length]
        mov r8, r9
        call ReadTokenValue

        .epilogue:
            add rsp, 40
            ret
    
    ; function - fetches the value of a token, and stores it in token_value (ascii)
    ; rcx = start pointer of token
    ; edx = length of token
    ; r8 = pointer to filepath
    ; returns error code if failed (wip, add better error handling here), 0 on success
    ReadTokenValue:
        push rbx ; start pointer
        push rbp ; length
        push rsi ; filepath
        mov rbx, rcx
        mov ebp, edx
        mov rsi, r8
        sub rsp, 48

        lea rcx, [token_value]
        lea rdx, [token_value_nextFree]
        mov r8b, 1
        call ClearBuffer

        mov rcx, rsi
        lea rdx, [file_handle]
        call OpenFile

        cmp rax, -2
        jz .epilogue

        ; move the pointer to start pointer
        mov rcx, [file_handle]
        mov rdx, rbx
        mov r8, 0
        mov r9d, FILE_BEGIN
        call SetFilePointerEx

        mov rcx, [file_handle]
        lea rdx, [token_value]
        mov r8d, ebp
        lea r9, dword [token_value_nextFree]
        mov qword [rsp + 32], 0
        call ReadFile

        lea rcx, [file_handle]
        call CloseFile
        mov rax, 0

        .epilogue:
            add rsp, 48
            pop rsi
            pop rbp
            pop rbx
            ret

    ; function - adds a node to the ast buffer, returns pointer to where it is
    ; rcx = node type
    ; rdx = left pointer
    ; r8 = right pointer
    ; r9 = node value pointer (integer), pass -1 to turn on float mode
    ; xmm4 = node value pointer (float)
    ; returns pointer to the location of new node in rax
    AddNode:
        cmp r9, -1
        ; remmeber to deal with nextfree
        mov rax, [ast_nextFree]
        lea r10, [ast]
        add r10, rax
        mov qword [r10 + Node.opcode], rcx
        mov qword [r10 + Node.left], rdx
        mov qword [r10 + Node.right], r8
        cmp r9, -1
        jz .float
        mov qword [r10 + Node.value], r9

        .end:
            add rax, Node_size
            mov qword [ast_nextFree], rax

            sub rax, Node_size
            ret
        
        .float:
            movsd [r10 + Node.value], xmm4
            jmp .end
    
    ; function - adds something to ast data
    ; rcx = pointer to the thing
    ; rdx = size of item in bytes
    ; returns the pointer of it in ast data
    AddToASTData:
        ; add it byte by byte, incrementing the location starting with nextfree
        ; update nextfree accorindgly
        mov rax, [ast_data_nextFree]
        lea r8, [ast_data]
        add r8, rax

        ; add a marker at the start of the data that says how big it is
        mov qword [r8], rdx
        add r8, 8 ; position where we can start writing data

        add rax, rdx
        add rax, 8
        ; round rax up so its in neat 8 bytes?
        add rax, 7 ; move numbers 1-7 to the next multiple of 8
        and rax, -8 ; set the bottom three bits to be 0
        mov qword [ast_data_nextFree], rax

        mov rax, 0 ; number of bytes written so far

        .loop:
            cmp rax, rdx
            jz .end

            mov r9b, byte [rcx + rax]
            mov byte [r8 + rax], r9b

            inc rax
            jmp .loop

        .end:
            mov rax, r8
            sub rax, 8
            ret

    ; function - converts a mathematical or logical operation into nodes including the numbers inside, using the existing memory counters
    ; future: need to implement some sort of loop or recursion thing so it can do multi-op maths
    ; rcx = filepath pointer
    ; rdx = tokens pointer
    ; r8 = tokens_nextfree pointer
    ; r9 = minimum priority in bodmas (add+sub=1, div+mul+mod=2, exp=3)
    ; returns a pointer to the operation's node in ast e.g. plus in rax
    ParseMaths:
        ; calls parsesingle for left and right
        push rbx ; filepath pointer
        push rbp ; tokens buffer pointer
        push rdi ; tokens_nextfree pointer
        push r14 ; minimum priority
        push rsi ; left pointer
        push r12 ; right pointer
        push r13 ; node type
        mov rbx, rcx
        mov rbp, rdx
        mov rdi, r8
        mov r14, r9
        sub rsp, 32

        mov byte [errored], 1

        ; process first item as itself
        call ParseSingle
        cmp rax, 0
        jle .epilogue
        mov rsi, rax

        ; above is ok

        .loop:
            ; pointer now on next token, check its a valid symbol
            mov rcx, rbx
            mov rdx, rbp
            mov r8, rdi
            call CheckOperator

            cmp rax, 0
            jl .epilogue

            mov r13, rax

            ; return just rsi if its just 1 number (by checking if the number next is not an operator)
            mov byte [errored], 0
            mov rax, rsi
            cmp r13, 0 ; checking if its NOT an operator
            jz .epilogue
            mov byte [errored], 1

            ; the next thing IS an operator, so check if priority level matches or exceeds minimum

            ; check if the priority level of the operation is equal to or exceeds the minimum value passed
            ; if 1 is passed, allow any
            ; if 2 is passed, only allow 2 and 3
            ; if 3 is passed, only allow 3
            ; if 4 is passed, allow nothing
            ; tbc

            ; move the pointer back if we are terminating early and return node in rax (rsi)

            .priorityChecks:
                mov rcx, [token_pointer]
                sub rcx, Token_size
                mov qword [token_pointer], rcx

                cmp r14, 1
                jz .continueProcessing
                cmp r14, 2
                jz .secondPriority
                cmp r14, 3
                jz .thirdPriority
                cmp r14, 4
                jz .epilogue

                .secondPriority:
                    cmp r13, NODE_ADD
                    jz .epilogue
                    cmp r13, NODE_SUB
                    jz .epilogue
                    jmp .continueProcessing
                
                .thirdPriority:
                    cmp r13, NODE_EXP
                    jnz .epilogue
            
            .continueProcessing:
                ; add back
                mov rcx, [token_pointer]
                add rcx, Token_size
                mov qword [token_pointer], rcx

            ; next number
            mov rcx, [token_pointer]
            add rcx, Token_size
            mov qword [token_pointer], rcx

            mov rcx, rbx
            mov rdx, rbp
            mov r8, rdi
            mov r9, r14
            inc r9
            call ParseMaths

            cmp rax, 0
            jle .epilogue
            mov r12, rax

            ; add new node
            mov rcx, r13
            mov rdx, rsi
            mov r8, r12
            mov r9, 0
            call AddNode

            ; pointer is now past the 2nd number, check if its a symbol
            ; if it is we need a higher node with its left pointer to the node we just made and the right pointer to the node of the single other number
            ; so save the current "left pointer"

            ; advance
            mov rcx, [token_pointer]
            add rcx, Token_size
            mov qword [token_pointer], rcx
            
            mov rsi, rax
            jmp .loop

            ; bodmas
            ; the highest priority operator is the highest node, all the other ones are left to right
            ; store current highest priority operator in a register
            ; recursion?
        
        mov byte [errored], 0

        .epilogue:
            add rsp, 32
            pop r13
            pop r12
            pop rsi
            pop r14
            pop rdi
            pop rbp
            pop rbx
            ret
    
    ; function - adds a call node including nodes for the arguments inside, using the existing memory counters
    ; rcx = filepath pointer
    ; rdx = tokens pointer
    ; r8 = tokens_nextfree pointer
    ; returns a pointer to the call node in ast in rax
    ParseFunction:
        ; calls parsemaths for each argument
        push rbx ; filepath pointer
        push rbp ; tokens pointer
        push rdi ; tokens_nextfree pointer
        push rsi ; node value
        push r12 ; current stack pointer
        push r13 ; amount that the stack has been subtracted by
        mov rbx, rcx
        mov rbp, rdx
        mov rdi, r8
        mov r12, 32 ; current stack offset
        sub rsp, 104
        mov r13, 104

        mov byte [errored], 1

        ; currently pointing to the identifier token
        ; manually add it to avoid infinite loop in parsesingle

        mov rax, [token_pointer]
        add rax, rbp
        mov rcx, qword [rax + Token.pointer]
        mov edx, dword [rax + Token.length]
        mov r8, rbx
        call ReadTokenValue

        cmp rax, 0
        jnz .epilogue

        mov rax, [token_pointer]
        add rax, rbp
        mov edx, dword [rax + Token.length]
        lea rcx, [token_value]
        call AddToASTData
        mov rsi, rax

        ; process arguments
        add qword [token_pointer], Token_size
        add qword [token_pointer], Token_size
        ; now pointing to the first argument

        ; keep processing each argument with parsemaths, move forward, if its a comma move forward again, if its a ) end loop
        ; after loop consume another token ready for next function
        ; with each process continue appending to the stack
        ; then add the pointers collected by the stack into ast_data
        ; then get that pointer and put it in right pointer
        .loop:
            .checks:
                mov rax, [token_pointer]
                add rax, rbp

                ; check if its a symbol, and check for unexpected tokens or tokens to skip
                mov ecx, dword [rax + Token.type]
                cmp ecx, TOKEN_NONE
                jz .epilogue
                cmp ecx, TOKEN_NEWLINE
                jz .consumeToken
                cmp ecx, TOKEN_COMMENT
                jz .consumeToken
                cmp ecx, TOKEN_ENDOFFILE
                jz .epilogue
                cmp ecx, TOKEN_SYMBOL
                jnz .processArg
                
                ; check if its a bracket or comma
                mov rcx, qword [rax + Token.pointer]
                mov edx, 1
                mov r8, rbx
                call ReadTokenValue

                cmp rax, 0
                jnz .epilogue

                cmp byte [token_value], 41
                jz .finishArgParsing

                add qword [token_pointer], Token_size
                cmp byte [token_value], 44
                jz .loop
                
                ; other symbol - unexpected token error
                jmp .epilogue
            
            .consumeToken:
                add qword [token_pointer], Token_size
                jmp .loop

            .processArg:
                ; token_pointer is pointing to a string, identifier, int or float
                ; call ParseMaths to parse each arg and add it as a node
                mov rcx, rbx
                mov rdx, rbp
                mov r8, rdi
                mov r9, 1
                call ParseMaths

                cmp rax, 0
                jle .epilogue
                
                ; rax now contains pointer to node
                mov [rsp + r12], rax
                add r12, 8
                jmp .loop

        .finishArgParsing:
            ; all the pointers to the args' nodes are from 32 to r12 - 8 e.g. two args are on rsp + 32, rsp + 40
            ; add them all to ast_data, using rsp + 32 as the start of a buffer

            add qword [token_pointer], Token_size

            mov rcx, rsp
            add rcx, 32
            mov rdx, r12
            sub rdx, 32
            call AddToASTData
            ; rax now has a single pointer to ast data

            mov rcx, NODE_CALL
            mov rdx, 0
            mov r8, rax
            mov r9, rsi
            call AddNode
            mov byte [errored], 0
            jmp .epilogue

        .epilogue:
            add rsp, r13
            pop r13
            pop r12
            pop rsi
            pop rdi
            pop rbp
            pop rbx
            ret
    
    ; function - adds a node for an identifier or integer or sm, using the existing memory counters
    ; rcx = filepath pointer
    ; rdx = tokens pointer
    ; r8 = tokens_nextfree pointer
    ; returns a pointer to the node in ast in rax, or 0 if unexpected token, or a negative error code
    ; future: complete float handling
    ParseSingle:
        ; calls parsefunction if the token is an identifier and when peeked the next token is a bracket
        ; calls parsemaths if the token is (
        push rbx ; filepath pointer
        push rbp ; tokens buffer pointer
        push rdi ; tokens_nextfree pointer
        push rsi ; token type 0x00 0x01
        mov rbx, rcx
        mov rbp, rdx
        mov rdi, r8
        sub rsp, 40

        mov byte [errored], 1

        ; check the token type
        mov rcx, [token_pointer]
        add rcx, rbp
        movzx esi, byte [rcx + Token.type] ; token type 0x00 0x01

        lea rdx, [.additional_checks_lookup]
        mov rax, 0
        jmp [rdx + rsi * 8]

        .proceed:
            lea rdx, [.node_type_lookup]
            add rdx, rsi
            movzx eax, byte [rdx] ; node type
            jmp .add_to_ast

        .function:
            ; check the next token is a symbol
            mov rcx, qword [token_pointer]
            add rcx, rbp
            add rcx, Token_size
            mov ecx, dword [rcx + Token.type]
            cmp ecx, TOKEN_SYMBOL
            jnz .proceed

            ; check ascii is a bracket
            mov rcx, [token_pointer]
            mov rdx, rbx
            mov r8, rbp
            mov r9, rdi
            call PeekToken

            cmp rax, -1
            jz .proceed

            cmp rax, 0
            jnz .epilogue

            cmp byte [token_value], 40
            jz .create_call_node
            jmp .proceed
        
        .checkForBracket:
            ; so token type is symbol
            mov rcx, [token_pointer]
            add rcx, rbp ; pointer to token

            mov rcx, [rcx + Token.pointer]
            mov edx, 1
            mov r8, rbx
            call ReadTokenValue

            cmp rax, 0
            jnz .epilogue

            cmp byte [token_value], 40
            jz .process_maths

            mov rax, 0
            jmp .epilogue

        .additional_checks_lookup:
            dq .epilogue, .function, .proceed, .proceed, .proceed, .epilogue, .checkForBracket, .epilogue, .epilogue

        .node_type_lookup:
            db 0, NODE_VAR, NODE_STR, NODE_INT, NODE_FLO, 0, 0, 0, 0
        
        .astdata_lookup:
            dq .epilogue, .save_identifier, .save_str, .save_int, .save_float

        .add_to_ast:
            ; only token types will be identifier, str, int, float
            ; rsp + 32 is free i think since its used on a different path
            mov qword [rsp + 32], rax ; pointer to the node (relative)

            ; branch string early as it needs special reading
            cmp rsi, TOKEN_STRING
            jz .save_str

            ; first get the data into memory
            mov rax, [token_pointer]
            add rax, rbp
            mov rcx, qword [rax + Token.pointer]
            mov edx, dword [rax + Token.length]
            mov r8, rbx
            call ReadTokenValue

            cmp rax, 0
            jnz .epilogue

            ; token contents is now in [token_value]
            ; check the token type again, branch to different ast data handlers
            lea rax, [.astdata_lookup]
            jmp [rax + rsi * 8]
        
        .save_identifier:
            ; add the data to ast_data
            lea rcx, [token_value]
            mov rax, [token_pointer]
            add rax, rbp
            mov eax, dword [rax + Token.length]
            mov rdx, rax
            call AddToASTData
            jmp .restore
        
        .save_str:
            ; make sure to remove speech marks
            ; no need to check first and last char are speech mark as lexer wouldve done it already
            ; read at Token.pointer + 1 for Token.length - 2 bytes
            mov rax, [token_pointer]
            add rax, rbp
            mov rcx, qword [rax + Token.pointer]
            inc rcx
            mov edx, dword [rax + Token.length]
            sub edx, 2
            mov r8, rbx
            call ReadTokenValue

            cmp rax, 0
            jnz .epilogue

            ; pretty much identical to identifier now
            lea rcx, [token_value]
            mov rax, [token_pointer]
            add rax, rbp
            mov eax, dword [rax + Token.length]
            mov rdx, rax
            sub rdx, 2
            call AddToASTData
            jmp .restore
        
        .save_int:
            ; convert from ascii to actual thing
            lea rcx, [token_value]
            call ConvertASCIIToInteger
            jmp .restore
        
        .save_float:
            ; input = token_value
            ; mission = getting a float into xmm4, move -1 into rax to tell the function to use xmm4

            ; convert the ascii into a floatt
            lea rcx, [token_value]
            call ConvertASCIIToFloat

            movsd xmm4, xmm0

            mov rax, -1
            jmp .restore
        
        .restore:
            mov rcx, qword [rsp + 32]
            mov rdx, 0
            mov r8, 0
            mov r9, rax
            call AddNode
            add qword [token_pointer], Token_size

            mov byte [errored], 0
            jmp .epilogue
        
        .create_call_node:
            mov rcx, rbx
            mov rdx, rbp
            mov r8, rdi
            call ParseFunction
            jmp .epilogue
        
        .process_maths:
            mov rcx, qword [token_pointer]
            add rcx, Token_size
            mov qword [token_pointer], rcx

            mov rcx, rbx
            mov rdx, rbp
            mov r8, rdi
            mov r9, 1
            call ParseMaths
            ; token pointer must be pointing at a number or ident or sm

            cmp rax, 0
            jz .epilogue

            mov qword [rsp + 32], rax

            ; move past closing bracket to avoid unexpectyed token error
            ; first check the token next is )
            mov rcx, qword [token_pointer]
            mov rdx, rbx
            mov r8, rbp
            mov r9, rdi
            call PeekToken

            mov rcx, rax
            mov rax, -14
            cmp rcx, -1
            jz .epilogue

            mov rax, rcx
            cmp rax, 0
            jnz .epilogue

            ; look at token_value
            movzx ecx, byte [token_value]
            mov rax, -14
            cmp ecx, 41
            jnz .epilogue

            ; check the token is a symbol
            mov rcx, qword [token_pointer]
            add rcx, rbp
            mov ecx, dword [rcx + Token.type]
            cmp ecx, TOKEN_SYMBOL
            jnz .epilogue

            mov rax, qword [rsp + 32]

            mov rcx, qword [token_pointer]
            add rcx, Token_size
            mov qword [token_pointer], rcx

            jmp .epilogue

        .epilogue:
            add rsp, 40
            pop rsi
            pop rdi
            pop rbp
            pop rbx
            ret
    
    ; function - checks if the current token is an operator
    ; rcx = filepath poiner
    ; rdx = tokens buffer poitner
    ; r8 = tokens_nextfree pointer
    ; returns 0 if it isn't, the relevant node type if it is, or an error code
    CheckOperator:
        sub rsp, 40

        add rdx, [token_pointer] ; pointer to current token
        mov r9d, dword [rdx + Token.type] ; token type

        ; check if its a symbol
        mov rax, 0
        cmp r9d, TOKEN_SYMBOL
        jz .symbol

        cmp r9d, TOKEN_IDENTIFIER
        jz .identifier

        ; neither means its not operator
        jmp .epilogue

        .symbol:
            ; check for + - * /
            ; function - fetches the value of a token, and stores it in token_value (ascii)
            ; rcx = start pointer of token
            ; edx = length of token
            ; r8 = pointer to filepath
            ; returns error code if failed (wip, add better error handling here)
            mov r8, rcx
            mov rcx, [rdx + Token.pointer]
            mov edx, 1
            call ReadTokenValue

            cmp rax, 0
            jnz .epilogue

            movzx ecx, byte [token_value]
            sub rcx, 42

            mov rax, 0
            cmp rcx, 6
            jae .epilogue
            cmp rcx, 0
            jl .epilogue

            lea rax, [.symbol_lookup]
            add rax, rcx

            movzx eax, byte [rax] ; node value
            jmp .epilogue
        
        .identifier:
            ; check for DIV MOD EXP
            mov rax, 0
            mov r9, [rdx + Token.length]
            cmp r9, 3
            jnz .epilogue

            mov r8, rcx
            mov rcx, [rdx + Token.pointer]
            mov edx, 3
            call ReadTokenValue

            cmp rax, 0
            jnz .epilogue

            movzx ecx, byte [token_value]
            shl ecx, 8
            movzx edx, byte [token_value + 1]
            or ecx, edx
            shl rcx, 8
            movzx edx, byte [token_value + 2]
            or ecx, edx

            ; essentially concatenated the three ascii numbers
            mov rax, NODE_DIV
            cmp rcx, 0b010001000100100101010110
            jz .epilogue

            mov rax, NODE_MOD
            cmp rcx, 0b010011010100111101000100
            jz .epilogue

            mov rax, NODE_EXP
            cmp rcx, 0b010001010101100001010000
            jz .epilogue

            mov rax, 0
            jmp .epilogue
        
        .symbol_lookup:
            db NODE_MUL, NODE_ADD, 0, NODE_SUB, 0, NODE_DIV

        .epilogue:
            add rsp, 40
            ret
    
    ; function - converts ascii buffer (base 10) into a single integer
    ; rcx = pointer to ascii buffer - must be null terminated
    ; returns the integer in eax
    ConvertASCIIToInteger:
        mov r8, 0 ; nth digit
        mov rax, 0 ; value so far

        .loop:
            movzx rdx, byte [rcx + r8]
            cmp rdx, 0
            jz .end

            ; convert ascii to digit
            sub rdx, 48
            ; multiply rax by 10 then add to it (left to right)
            mov r9, rdx
            mov r10, 10
            mul r10
            add rax, r9

            inc r8
            jmp .loop
        
        .end:
            ret
    
    ; function - converts ascii buffer (base 10) into a single float
    ; rcx = pointer to ascii buffer - must be null terminated
    ; returns the float in xmm0
    ConvertASCIIToFloat:
        ; for 12.34:
        ; start with 0
        ; 1: multiply by 10, add 1 (1)
        ; 2: multiply by 10, add 2 (10 + 2)
        ; .: skip, change flag to divide
        ; 3: divide by 10, add to xmm0, multiply xmm3 by 10
        ; 4: divide by 100, add to xmm0

        ; skip the dot
        mov r8, 0 ; nth digit
        xorpd xmm0, xmm0 ; value so far
        mov rdx, 10
        cvtsi2sd xmm2, rdx ; 10.0
        cvtsi2sd xmm3, rdx ; 10.0 (division amount)
        mov rax, 0 ; before dot mode, 1 = after dot mode

        .before_dot:
            movzx rdx, byte [rcx + r8]
            cmp rdx, 0
            jz .end

            inc r8
            cmp rdx, 46
            jz .after_dot
            dec r8

            ; convert ascii to digit
            sub rdx, 48
            cvtsi2sd xmm1, rdx
            ; multiply xmm0 by 10 then add to it (left to right)
            mulsd xmm0, xmm2
            addsd xmm0, xmm1

            inc r8
            jmp .before_dot
        
        .after_dot:
            movzx rdx, byte [rcx + r8]
            cmp rdx, 0
            jz .end

            sub rdx, 48
            cvtsi2sd xmm1, rdx
            divsd xmm1, xmm3
            mulsd xmm3, xmm2

            addsd xmm0, xmm1
            inc r8
            jmp .after_dot
        
        .end:
            ret