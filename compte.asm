; compte.asm : lit toute l'entrée standard et affiche sur une ligne
; le nombre d'octets, de lignes et de mots, séparés par un espace.
; Un mot est une suite de caractères autres que l'espace, la tabulation
; et le saut de ligne.

TAILLE  equ 4096                ; taille d'un bloc de lecture
LONGUEUR equ 63                 ; 3 nombres de 20 chiffres, 2 espaces, 1 saut de ligne

section .data
compteurs dq 0, 0, 0            ; octets, lignes, mots (8 octets chacun)

section .bss
tampon  resb TAILLE             ; le bloc en cours de lecture
sortie  resb LONGUEUR           ; la ligne à afficher, remplie par la fin

section .text
global _start

_start:
    xor r8, r8                  ; r8 = 1 si on est dans un mot, 0 sinon

    ; Lire un bloc : read(0, tampon, TAILLE)
.lire:
    mov rax, 0
    mov rdi, 0
    mov rsi, tampon
    mov rdx, TAILLE
    syscall
    cmp rax, 0
    jle .afficher               ; 0 : plus rien à lire (négatif : erreur)
    mov rbx, rax                ; rbx = nombre d'octets lus
    add [compteurs], rbx        ; total des octets

    ; Examiner le bloc, un octet à la fois
    xor rcx, rcx                ; rcx = position dans le tampon
.examiner:
    movzx eax, byte [tampon + rcx]  ; eax = octet en cours
    cmp eax, 10
    je .ligne
    cmp eax, ' '
    je .separateur
    cmp eax, 9                  ; tabulation
    je .separateur

    ; Ni espace, ni tabulation, ni saut de ligne : on est dans un mot
    cmp r8, 1
    je .suivant                 ; mot déjà compté à sa première lettre
    inc qword [compteurs + 16]  ; un mot de plus
    mov r8, 1
    jmp .suivant

.ligne:
    inc qword [compteurs + 8]   ; une ligne de plus
.separateur:
    xor r8, r8                  ; le mot est fini
.suivant:
    inc rcx
    cmp rcx, rbx
    jb .examiner
    jmp .lire                   ; r8 est gardé : un mot coupé ne compte qu'une fois

    ; Préparer la ligne en partant de la fin : mots, puis lignes, puis octets
    ; (bloc écrit avec l'aide d'une IA)
.afficher:
    lea rsi, [sortie + LONGUEUR - 1]    ; rsi = dernier octet écrit
    mov byte [rsi], 10
    mov rbx, 2                  ; rbx = numéro du compteur (2, 1, 0)
    mov rcx, 10                 ; rcx = diviseur
.nombre:
    mov rax, [compteurs + rbx*8]
.chiffre:
    xor rdx, rdx
    div rcx                     ; rdx = dernier chiffre, rax = le reste du nombre
    add dl, '0'                 ; chiffre -> caractère
    dec rsi
    mov [rsi], dl
    cmp rax, 0
    jne .chiffre

    cmp rbx, 0
    je .ecrire                  ; les trois nombres sont prêts
    dec rsi
    mov byte [rsi], ' '
    dec rbx
    jmp .nombre

    ; Écrire la ligne : write(1, rsi, longueur)
.ecrire:
    mov rax, 1
    mov rdi, 1
    mov rdx, sortie + LONGUEUR
    sub rdx, rsi                ; longueur = fin du tampon - premier caractère
    syscall

    ; Terminer : exit(0)
    mov rax, 60
    xor rdi, rdi
    syscall
