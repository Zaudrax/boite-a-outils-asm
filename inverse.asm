; inverse.asm : lit une ligne de 256 caractères au plus et l'écrit à l'envers,
; suivie d'un saut de ligne. Une entrée vide n'affiche rien.
; Avec un argument, lit le fichier qu'il nomme au lieu de l'entrée standard.

TAILLE  equ 257                 ; 256 caractères et le saut de ligne

extern ouvrir_entree            ; lib.asm
extern ecrire_chaine

section .bss
ligne   resb TAILLE             ; la ligne lue
envers  resb TAILLE + 2         ; la ligne retournée, son saut de ligne et l'octet nul

section .text
global _start

_start:
    ; Choisir l'entrée : ouvrir_entree(argc, argv)
    mov rdi, [rsp]              ; rdi = argc, en haut de la pile
    lea rsi, [rsp + 8]          ; rsi = argv, l'adresse de argv[0] juste au-dessus
    call ouvrir_entree
    mov r15, rax                ; r15 = descripteur à lire (0 : entrée standard)

    xor rbx, rbx                ; rbx = nombre d'octets déjà lus

    ; Lire jusqu'au saut de ligne, la fin de l'entrée ou le tampon plein
.lire:
    mov rax, 0
    mov rdi, r15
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

       ; Écrire la ligne : ecrire_chaine(1, envers)
.ecrire:
    mov byte [envers + rdx], 10
    mov byte [envers + rdx + 1], 0
    mov edi, 1
    mov rsi, envers
    call ecrire_chaine

    ; Fermer le fichier s'il y en a un : close(r15)
.fin:
    cmp r15, 0
    jle .termine                ; 0 : entrée standard, rien à fermer (négatif : échec de open)
    mov rax, 3
    mov rdi, r15
    syscall

    ; Terminer : exit(0)
.termine:
    mov rax, 60
    xor rdi, rdi
    syscall
