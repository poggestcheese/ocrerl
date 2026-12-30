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
    NODE_STR db "[NODE_STR]", 32, 0
    NODE_INT db "[NODE_INT]", 32, 0
    NODE_FLO db "[NODE_FLO]", 32, 0
    NODE_VAR db "[NODE_VAR]", 32, 0
    NODE_ADD db "[NODE_ADD]", 32, 0
    NODE_SUB db "[NODE_SUB]", 32, 0
    NODE_MUL db "[NODE_MUL]", 32, 0
    NODE_DIV db "[NODE_DIV]", 32, 0
    NODE_QUO db "[NODE_QUO]", 32, 0
    NODE_MOD db "[NODE_MOD]", 32, 0
    NODE_EXP db "[NODE_EXP]", 32, 0
    NODE_CALL db "[NODE_CALL]", 32, 0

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
    opcode resb 1
    operand resq 1

section .text
    global Compile

    ; procedure - spits out bytecode from an ast
    ; rcx = pointer to ast buffer (or node to visit)
    ; rdx = pointer to ast_data
    ; r8 = pointer to bytecode buffer
    ; r9 = pointer to bytecode_nextFree
    ; [rsp + 32] = pointer to symbol table
    Compile:
        push rbx ; pointing to current node
        push rbp ; pointing to the start of bytecode buffer
        push rsi ; pointing to the start of ast_data buffer
        push rdi ; pointing to bytecode_nextFree
        push r12 ; pointing to symbol table

        mov rbx, rcx
        mov rbp, r8
        mov rsi, rdx
        mov rdi, r9
        mov r12, [rsp + 32]
        sub rsp, 48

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
            ; then append to bytecode buffer
            mov rcx, [rbx + Node.type]
            mov rdx, [rbx + Node.value]
            lea r8, [opcode]
            lea r9, [operand]
            mov qword [rsp + 32], r12
            call BuildBytecode

            mov rbx, rax

            lea rcx, [bytecode]
            lea rdx, [bytecode_nextFree]
            mov r8b, [opcode]
            mov r9b, 1
            call AppendToBuffer

            lea rcx, [bytecode]
            lea rdx, [bytecode_nextFree]
            mov r8b, [operand]
            mov r9b, rbx
            call AppendToBuffer

        add rsp, 48
        pop r12
        pop rdi
        pop rsi
        pop rbp
        pop rbx
        ret
    
    ; function - identifies the opcode from a node type
    ; rcx = node type
    ; returns opcode in rax
    IdentifyOpcode:


    ; function - determines whether specific opcode requires an operand
    ; rcx = opcode
    ; returns 0 if not, 1 if it should in rax
    CheckOperand:


    ; function - builds opcode and operand from a node type and value
    ; rcx = node type
    ; rdx = node value
    ; r8 = pointer to buffer to write opcode to
    ; r9 = pointer to buffer to write operand to
    ; [rsp + 32] = pointer to symbol table
    ; returns size of operand in rax (0 or 8)
    BuildBytecode:
        push rsi
        push rdi
        push rbx
        push rbp
        push r12
        mov rbp, rcx
        mov rsi, rdx
        mov rdi, r8
        mov rbx, r9
        mov r12, qword [rsp + 32]
        sub rsp, 48

        call IdentifyOpcode
        mov byte [rdi], rax

        mov rcx, rax
        call CheckOperand

        cmp rax, 0
        jz .end

        ; node values can be pointers for NODE_VAR, NODE_STR
        cmp rbp, NODE_VAR
        jz .fetch_from_ASTData
        cmp rbp, NODE_STR
        jz .fetch_from_ASTData
        
        mov qword [r9], rsi
        jmp .end

        .fetch_from_ASTData:
            ; begin building a symbol table
            ; fetch the value from ast_data
            ; then search symbol table
            ; use the rax as operand
            mov rcx, rsi
            call FetchFromASTData

            call SearchSymbolTable
            mov qword [rbx], rax

        .end:
            add rsp, 48
            pop r12
            pop rbp
            pop rbx
            pop rdi
            pop rsi
            ret
    
    ; procedure - fetches something from ast_data buffer using its pointer
    ; rcx = pointer into astdata
    FetchFromASTData:
        

    ; function - finds the address of the corresponding symbol, otherwise adds a new entry
    ; rcx = pointer to symbol
    ; returns the offset in rax
    SearchSymbolTable:
