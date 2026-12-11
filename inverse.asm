; inverse.asm : lit une ligne de 256 caractères au plus et l'écrit à l'envers,
; suivie d'un saut de ligne. Une entrée vide n'affiche rien.
; Avec un argument, lit le fichier qu'il nomme au lieu de l'entrée standard.
; En cas d'échec : un message sur la sortie d'erreur et le code de sortie 1.

TAILLE  equ 257                 ; 256 caractères et le saut de ligne

extern ouvrir_entree            ; lib.asm
extern ecrire_chaine

section .rodata
msg_usage      db "inverse : trop d'arguments (usage : inverse [FICHIER])", 10, 0
msg_ouverture  db "inverse : impossible d'ouvrir le fichier", 10, 0
msg_lecture    db "inverse : impossible de lire l'entrée", 10, 0
msg_ecriture   db "inverse : impossible d'écrire la sortie", 10, 0

section .bss
ligne   resb TAILLE             ; la ligne lue
envers  resb TAILLE + 2         ; la ligne retournée, son saut de ligne et l'octet nul

section .text
global _start

_start:
    ; Vérifier les arguments : un fichier au plus
    mov rdi, [rsp]              ; rdi = argc, en haut de la pile
    xor r14, r14                ; r14 = code de sortie, 0 tant que tout va bien
    xor r15, r15                ; r15 = descripteur à lire, 0 tant que rien n'est ouvert
    cmp rdi, 2
    jg .usage                   ; argc > 2 : plus d'un argument

    ; Choisir l'entrée : ouvrir_entree(argc, argv)
    lea rsi, [rsp + 8]          ; rsi = argv, l'adresse de argv[0] juste au-dessus
    call ouvrir_entree
    cmp rax, 0
    jl .erreur_ouverture        ; négatif : open a échoué (-errno)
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
    jl .erreur_lecture          ; négatif : read a échoué (-errno)
    je .lu                      ; 0 : plus rien à lire, ou plus de place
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
    cmp rax, 0
    jl .erreur_ecriture         ; négatif : write a échoué (-errno)

    ; Fermer le fichier s'il y en a un : close(r15)
.fin:
    cmp r15, 0
    je .termine                 ; entrée standard : rien à fermer
    mov rax, 3
    mov rdi, r15
    syscall

    ; Terminer : exit(r14)
.termine:
    mov rax, 60
    mov rdi, r14
    syscall

    ; Échecs : le message sur la sortie d'erreur, puis fermeture et code 1
.usage:
    mov rsi, msg_usage
    jmp .echec
.erreur_ouverture:
    mov rsi, msg_ouverture
    jmp .echec
.erreur_lecture:
    mov rsi, msg_lecture
    jmp .echec
.erreur_ecriture:
    mov rsi, msg_ecriture
.echec:
    mov edi, 2
    call ecrire_chaine          ; ecrire_chaine(2, message)
    mov r14, 1
    jmp .fin
