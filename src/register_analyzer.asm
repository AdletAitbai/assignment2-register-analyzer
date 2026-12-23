default rel
global main

section .data
    value_a   dq 100
    value_b   dq 250
    value_c   dq 500
    byte_data db 0x3A
    word_data dw 0x1234

section .bss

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

    ; Exit program
    xor eax, eax
    pop rbp
    ret