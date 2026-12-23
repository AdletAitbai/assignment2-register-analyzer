default rel
global main

section .data
    value_a   dq 100
    value_b   dq 250
    value_c   dq 500
    byte_data db 0x3A
    word_data dw 0x1234

    numbers   dq 10, 20, 30, 40, 50

    bit_a     db 0x3C
    bit_b     db 0x0F

section .bss
    addr_direct    resq 1
    addr_indirect  resq 1
    addr_based_idx resq 1
    elem_second    resq 1
    elem_third     resq 1
    elem_fifth     resq 1

    res_and        resb 1
    res_or         resb 1
    res_xor        resb 1
    res_not        resb 1

section .text
main:
    push rbp
    mov rbp, rsp

    ; Part 1, Task 1: load variables into registers
    mov rax, [value_a]
    mov rbx, [value_b]
    mov rcx, [value_c]
    mov al, [byte_data]
    xor rdx, rdx
    mov dx, [word_data]

    ; Part 1, Task 2: sub-register modifications (RAX -> AL -> AX -> EAX)
    mov rax, 0x123456789ABCDEF0
    mov al, 0x55
    mov ax, 0x1122
    mov eax, 0xAABBCCDD

    ; Part 2A: register and immediate addressing
    mov rax, rbx
    mov rcx, 100
    mov rdx, 0x1234

    ; Part 2B, Task 1: direct memory addressing (numbers[0] = 10)
    mov rax, [numbers]
    mov [addr_direct], rax

    ; Part 2B, Task 2: register indirect addressing (numbers[0] = 10)
    lea rbx, [numbers]
    mov rax, [rbx]
    mov [addr_indirect], rax

    ; Part 2B, Task 3: based-indexed addressing (numbers[2] = 30)
    mov rcx, 2
    mov rax, [rbx + rcx*8]
    mov [addr_based_idx], rax

    ; Part 2B, Task 4: displacement and indexed addressing (numbers[1], [2], [4])
    mov rax, [rbx + 8]
    mov [elem_second], rax

    mov rcx, 1
    mov rax, [rbx + rcx*8 + 8]
    mov [elem_third], rax

    mov rcx, 3
    mov rax, [rbx + rcx*8 + 8]
    mov [elem_fifth], rax

    ; Part 3A: Zero Flag (ZF = 1)
    mov rax, 25
    sub rax, 25

    ; Part 3B & 3C: Carry Flag (CF = 1) and Sign Flag (SF = 1)
    xor rax, rax
    mov ax, 3
    sub ax, 5

    ; Part 3D: Overflow Flag (OF = 1, SF = 1)
    xor rax, rax
    mov al, 127
    add al, 1

    ; Part 4A: Bitwise AND (0x3C & 0x0F = 0x0C)
    xor rax, rax
    mov al, [bit_a]
    and al, [bit_b]
    mov [res_and], al

    ; Part 4B: Bitwise OR (0x3C | 0x0F = 0x3F)
    mov al, [bit_a]
    or al, [bit_b]
    mov [res_or], al

    ; Part 4C: Bitwise XOR (0x3C ^ 0x0F = 0x33)
    mov al, [bit_a]
    xor al, [bit_b]
    mov [res_xor], al

    ; Part 4D: Bitwise NOT (~0x3C = 0xC3; flags unchanged)
    mov al, [bit_a]
    not al
    mov [res_not], al

    ; Exit program
    xor eax, eax
    pop rbp
    ret