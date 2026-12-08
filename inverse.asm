; inverse.asm : lit une ligne de 256 caractères au plus et l'écrit à l'envers,
; suivie d'un saut de ligne. Une entrée vide n'affiche rien.

TAILLE  equ 257                 ; 256 caractères et le saut de ligne

section .bss
ligne   resb TAILLE             ; la ligne lue
envers  resb TAILLE + 1         ; la ligne retournée et son saut de ligne

section .text
global _start

_start:
    xor rbx, rbx                ; rbx = nombre d'octets déjà lus

    ; Lire jusqu'au saut de ligne, la fin de l'entrée ou le tampon plein
.lire:
    mov rax, 0
    mov rdi, 0
    lea rsi, [ligne + rbx]      ; à la suite de ce qui est déjà lu
    mov rdx, TAILLE
    sub rdx, rbx                ; rdx = place restante
    syscall
    cmp rax, 0
    jle .lu                     ; plus rien à lire, ou plus de place
    add rbx, rax
    cmp byte [ligne + rbx - 1], 10
    jne .lire

.lu:
    cmp rbx, 0
    je .fin                     ; entrée vide : rien à afficher

    ; Chercher la longueur de la ligne, sans le saut de ligne
    xor rcx, rcx                ; rcx = longueur
.mesurer:
    cmp byte [ligne + rcx], 10
    je .retourner
    inc rcx
    cmp rcx, rbx
    jb .mesurer

    ; Copier du dernier caractère au premier
.retourner:
    xor rdx, rdx                ; rdx = position dans envers
.copier:
    cmp rcx, 0
    je .ecrire
    dec rcx                     ; rcx recule dans ligne
    mov al, [ligne + rcx]
    mov [envers + rdx], al
    inc rdx                     ; rdx avance dans envers
    jmp .copier

    ; Écrire la ligne : write(1, envers, rdx)
.ecrire:
    mov byte [envers + rdx], 10
    inc rdx                     ; le saut de ligne compte aussi
    mov rax, 1
    mov rdi, 1
    mov rsi, envers
    syscall

    ; Terminer : exit(0)
.fin:
    mov rax, 60
    xor rdi, rdi
    syscall
