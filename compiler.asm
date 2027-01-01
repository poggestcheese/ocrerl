default rel
extern AppendToBuffer, ClearBuffer

struc Node
    .opcode: resq 1 ; type of node e.g. a number, plus, minus, print
    .value: resq 1 ; pointer to value of node
    .left: resq 1 ; pointer to left child node
    .right: resq 1 ; pointer to right child node
endstruc

struc Symbol
    .name: resq 1 ; pointer to variable name
    .value: resq 1 ; the value itself, or a pointer to it relative to the strings buffer if a string
    .type: resb 1 ; data type
    .length: resb 1 ; length of variable name
    .id: resq 1 ; a unique id used to identify the symbol in bytecode
endstruc

section .data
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

section .bss
    opcode resb 1
    operand resq 1
    data resb 4096
    data_nextFree resq 1

;   0         32        64        96          128       160
; [[0,0,0, 0],[2,1,0,0],[2,2,0,0],[5,0,32,64],[2,3,0,0],[5,0,96,128]]

section .text
    global Compile

    ; procedure - spits out bytecode from an ast
    ; rcx = pointer to node to visit
    ; rdx = pointer to ast_data
    ; r8 = pointer to bytecode buffer
    ; r9 = pointer to bytecode_nextFree
    ; [rsp + 32] = pointer to symbol table
    ; [rsp + 40] = pointer to start of ast
    ; [rsp + 48] = pointer to variable names buffer ;
    ; [rsp + 56] = pointer to variable names nextfree ;
    ; [rsp + 64] = pointer to strings buffer ;
    ; [rsp + 72] = pointer to strings nextfree ;
    Compile:
        push rbx ; pointing to current node
        push rbp ; pointing to the start of bytecode buffer
        push rsi ; pointing to the start of ast_data buffer
        push rdi ; pointing to bytecode_nextFree
        push r12 ; pointing to symbol table
        push r13 ; pointing to start of ast buffer
        push r14 ; pointing to start of variable names buffer
        push r15 ; pointing to variable_names_nextFree

        mov rbx, rcx ; on the third call, rbx is being corrupted somehow
        mov rbp, r8
        mov rsi, rdx
        mov rdi, r9
        mov r12, [rsp + 32 + 64 + 8]
        mov r13, [rsp + 40 + 64 + 8]
        mov r14, [rsp + 48 + 64 + 8]
        mov r15, [rsp + 56 + 64 + 8]
        sub rsp, 104

        mov rax, qword [rsp + 64 + 64 + 8 + 88]
        mov qword [rsp + 80], rax ; strings buffer
        mov rax, qword [rsp + 72 + 64 + 8 + 88]
        mov qword [rsp + 88], rax ; strings nextfree

        .left_child:
            ; check if current node has children
            mov rcx, [rbx + Node.left] ; value of current node's left (the pointer to the left node)
            cmp rcx, 0
            jz .right_child

            add rcx, r13
            mov rdx, rsi
            mov r8, rbp
            mov r9, rdi
            mov qword [rsp + 32], r12
            mov qword [rsp + 40], r13
            mov qword [rsp + 48], r14
            mov qword [rsp + 56], r15
            mov rax, qword [rsp + 80]
            mov qword [rsp + 64], rax
            mov rax, qword [rsp + 88]
            mov qword [rsp + 72], rax
            call Compile
            jmp .right_child

        .right_child:
            mov rcx, [rbx + Node.right]
            cmp rcx, 0
            jz .generateBytecode

            add rcx, r13
            mov rdx, rsi
            mov r8, rbp
            mov r9, rdi
            mov qword [rsp + 32], r12
            mov qword [rsp + 40], r13
            mov qword [rsp + 48], r14
            mov qword [rsp + 56], r15
            mov rax, qword [rsp + 80]
            mov qword [rsp + 64], rax
            mov rax, qword [rsp + 88]
            mov qword [rsp + 72], rax
            call Compile
            jmp .generateBytecode
        
        .generateBytecode:
            ; append opcode, and if applicable operand
            ; first find the opcode appropriate for the node type
            ; then depending on the node type, load the node value as operand
            ; then append to bytecode buffer
            mov rcx, [rbx + Node.opcode]
            mov rdx, [rbx + Node.value]
            lea r8, [opcode]
            lea r9, [operand]
            mov qword [rsp + 32], r12
            mov qword [rsp + 40], rsi
            mov qword [rsp + 48], r14
            mov qword [rsp + 56], r15
            mov rax, qword [rsp + 80]
            mov qword [rsp + 64], rax
            mov rax, qword [rsp + 88]
            mov qword [rsp + 72], rax
            call BuildBytecode

            mov bl, al

            mov rcx, rbp
            mov rdx, rdi
            mov r8b, byte [opcode]
            mov r9b, 1
            call AppendToBuffer

            mov rcx, rbp
            mov rdx, rdi
            mov r8, [operand]
            mov r9b, bl
            call AppendToBuffer

        add rsp, 104
        pop r15
        pop r14
        pop r13
        pop r12
        pop rdi
        pop rsi
        pop rbp
        pop rbx
        ret
    
    ; function - identifies the opcode from a node type (integers only for now, what do we do with functions?)
    ; rcx = node type
    ; returns opcode in rax
    IdentifyOpcode:
        lea rax, [.lookup]
        add rax, rcx
        movzx rax, byte [rax]
        ret
        .lookup:
            db 0xff, PUSH_STR, PUSH_INT, PUSH_FLO, PUSH_VAR, ADD_INT, SUB_INT, MUL_INT, DIV_INT, QUO_INT, MOD_INT, EXP_INT, CALL_FUNC

    ; function - determines whether specific opcode requires an operand
    ; rcx = opcode
    ; returns 0 if not, 1 if it should in rax
    CheckOperand:
        mov rax, 1

        cmp rcx, GENERIC_POP
        jb .end
        cmp rcx, CALL_FUNC
        jz .end

        mov rax, 0
        .end:
            ret

    ; procedure - fetches something from ast_data buffer using its pointer
    ; rcx = pointer into astdata
    ; rdx = start pointer for ast_data
    ; r8 = pointer to the buffer you want the data in
    ; r9 = pointer to buffer nextFree pointer
    FetchFromASTData:
        push rbx
        push rbp
        push rsi
        push rdi
        mov rbx, rcx
        mov rbp, rdx
        mov rsi, r8
        mov rdi, r9
        sub rsp, 40

        mov rcx, rsi
        mov rdx, rdi
        mov r8b, 1
        call ClearBuffer

        mov rax, rbp
        add rax, rbx
        mov rbx, rax
        mov rax, qword [rax] ; bytes left to read

        add rbx, 8 ; pointer to beginning of the data
        .loop:
            cmp rax, 0
            jz .end

            mov rcx, rsi
            mov rdx, rdi
            mov r8b, byte [rbx]
            mov r9b, 1
            call AppendToBuffer

            dec rax
            inc rbx
            jmp .loop

        .end:
            add rsp, 40
            pop rsi
            pop rbp
            pop rbx
            ret

    ; function - finds the symbol id of the corresponding variable, otherwise adds a new entry
    ; rcx = pointer to variable name (null terminated)
    ; rdx = pointer to start of symbol table
    ; r8 = pointer to variable_names buffer
    ; r9 = pointer to variable_names_nextFree
    ; [rsp + 32] = length of variable name
    ; returns the id in rax
    FetchVariableID:
        push rbx
        mov r10, qword [rsp + 40]
        sub rdx, Symbol_size
        ; rdx = pointer to current symbol
        .linear_search:
            ; end loop when end of symbol table reached
            add rdx, Symbol_size
            movzx rax, byte [rdx + Symbol.length]
            cmp rax, r10
            jnz .linear_search
            cmp rax, 0
            jz .createRecord

            mov rax, qword [rdx + Symbol.name] ; rax contains a pointer to the variable name relative to variable_names
            add rax, r8 ; start of the variable name

            mov r11, 0
            .compare_var:
                cmp r11, r10
                jae .fetchID

                mov bl, byte [rax + r11]
                cmp bl, byte [rcx + r11]
                jnz .linear_search

                inc r11
                jmp .compare_var
            
        .fetchID:
            mov rax, qword [rdx + Symbol.id]
            jmp .end

        .createRecord:
            ; add to the symbol table
            ; add variable name to variables buffer
            mov rax, 0
            .add_symbol_name:
                cmp rax, [rsp + 40]
                jz .add_other_fields

                movzx r10, byte [rcx + rax]

                mov r11, [r9]
                mov byte [r8 + r11], r10b

                inc rax
                jmp .add_symbol_name
            
            .add_other_fields:
                mov rax, [rsp + 32]
                mov byte [rdx + Symbol.length], al
                add qword [r9], rax

                ; value, type, id, name pointer
                ; to do later
                jmp .end
        
        .end:
            pop rbx
            ret

    ; function - builds opcode and operand from a node type and value
    ; rcx = node type
    ; rdx = node value
    ; r8 = pointer to buffer to write opcode to
    ; r9 = pointer to buffer to write operand to
    ; [rsp + 32] = pointer to symbol table
    ; [rsp + 40] = pointer to start of ast_data
    ; [rsp + 48] = pointer to start of variable_names
    ; [rsp + 56] = pointer to variable_names_nextFree
    ; [rsp + 64] = pointer to start of strings buffer
    ; [rsp + 72] = pointer to strings_nextfree
    ; returns size of operand in rax (0 or 8)
    ; bytecode buffer not being populated?
    BuildBytecode:
        push rsi
        push rdi
        push rbx
        push rbp
        push r12
        push r13
        push r14
        push r15
        mov rbp, rcx
        mov rsi, rdx
        mov rdi, r8
        mov rbx, r9
        mov r12, qword [rsp + 32 + 64 + 8]
        mov r13, qword [rsp + 40 + 64 + 8]
        mov r14, qword [rsp + 48 + 64 + 8]
        mov r15, qword [rsp + 56 + 64 + 8]
        sub rsp, 56
        mov rax, qword [rsp + 64 + 64 + 8 + 56]
        mov qword [rsp + 32], rax
        mov rax, qword [rsp + 72 + 64 + 8 + 56]
        mov qword [rsp + 40], rax

        mov rcx, rbp
        call IdentifyOpcode
        mov byte [rdi], al

        mov rcx, rax
        call CheckOperand

        cmp rax, 0
        jz .end

        ; node values can be pointers for NODE_VAR, NODE_STR
        cmp rbp, NODE_VAR
        jz .variable
        cmp rbp, NODE_STR
        jz .string
        
        mov qword [rbx], rsi
        mov rax, 8
        jmp .end

        .variable:
            ; begin building a symbol table
            ; fetch the value from ast_data
            ; then search symbol table
            ; use the rax as operand
            mov rcx, rsi
            mov rdx, r13
            lea r8, [data]
            lea r9, [data_nextFree]
            call FetchFromASTData

            ; data now has the string or identifier name
            ; add separate handlers for strings!

            lea rcx, [data]
            mov rdx, r12
            mov r8, r14
            mov r9, r15
            mov rax, [data_nextFree]
            mov [rsp + 32], rax
            call FetchVariableID
            mov qword [rbx], rax

            mov rax, 8
        
        .string:
            ; stuff here
            ; put the string in a strings buffer, and store the as pointer relative to the start of the buffer

        .end:
            add rsp, 56
            pop r15
            pop r14
            pop r13
            pop r12
            pop rbp
            pop rbx
            pop rdi
            pop rsi
            ret