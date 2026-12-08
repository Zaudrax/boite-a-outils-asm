; majuscules.asm : recopie l'entrée standard sur la sortie standard
; en remplaçant les lettres minuscules (a à z) par des majuscules.
; Les autres octets ne changent pas.

TAILLE  equ 4096                ; taille d'un bloc de lecture

section .bss
tampon  resb TAILLE             ; le bloc en cours de traitement

section .text
global _start

_start:
    ; Lire un bloc : read(0, tampon, TAILLE)
.lire:
    mov rax, 0
    mov rdi, 0
    mov rsi, tampon
    mov rdx, TAILLE
    syscall
    cmp rax, 0
    jle .fin                    ; 0 : plus rien à lire (négatif : erreur)
    mov rbx, rax                ; rbx = nombre d'octets lus, conservé par syscall

    ; Convertir le bloc, un octet à la fois
    xor rcx, rcx                ; rcx = position dans le tampon
.convertir:
    movzx eax, byte [tampon + rcx]  ; eax = octet en cours
    cmp eax, 'a'
    jb .suivant                 ; avant 'a' : pas une minuscule
    cmp eax, 'z'
    ja .suivant                 ; après 'z' : pas une minuscule
    sub eax, 32                 ; 'a' vaut 97 et 'A' vaut 65 : 32 d'écart
    mov [tampon + rcx], al
.suivant:
    inc rcx
    cmp rcx, rbx
    jb .convertir

    ; Écrire le bloc : write(1, tampon, rbx), puis lire le suivant
    mov rax, 1
    mov rdi, 1
    mov rsi, tampon
    mov rdx, rbx
    syscall
    jmp .lire

    ; Terminer : exit(0)
.fin:
    mov rax, 60
    xor rdi, rdi
    syscall
