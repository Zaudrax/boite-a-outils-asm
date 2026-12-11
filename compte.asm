; compte.asm : lit toute l'entrée standard et affiche sur une ligne
; le nombre d'octets, de lignes et de mots, séparés par un espace.
; Un mot est une suite de caractères autres que l'espace, la tabulation
; et le saut de ligne.
; Avec un argument, lit le fichier qu'il nomme au lieu de l'entrée standard.

TAILLE  equ 4096                ; taille d'un bloc de lecture
LONGUEUR equ 64                 ; 3 nombres de 20 chiffres, 2 espaces, 1 saut de ligne, 1 octet nul

extern ouvrir_entree            ; lib.asm
extern compter_lignes
extern entier_vers_decimal
extern ecrire_chaine

section .data
compteurs dq 0, 0, 0            ; octets, lignes, mots (8 octets chacun)

section .bss
tampon  resb TAILLE             ; le bloc en cours de lecture
sortie  resb LONGUEUR           ; la ligne à afficher

section .text
global _start

_start:
    ; Choisir l'entrée : ouvrir_entree(argc, argv)
    mov rdi, [rsp]              ; rdi = argc, en haut de la pile
    lea rsi, [rsp + 8]          ; rsi = argv, l'adresse de argv[0] juste au-dessus
    call ouvrir_entree
    mov r15, rax                ; r15 = descripteur à lire (0 : entrée standard)

    xor r12, r12                ; r12 = 1 si on est dans un mot, 0 sinon

    ; Lire un bloc : read(r15, tampon, TAILLE)
.lire:
    mov rax, 0
    mov rdi, r15
    mov rsi, tampon
    mov rdx, TAILLE
    syscall
    cmp rax, 0
    jle .afficher               ; 0 : plus rien à lire (négatif : erreur)
    mov rbx, rax                ; rbx = nombre d'octets lus
    add [compteurs], rbx        ; total des octets

    ; Compter les lignes du bloc : compter_lignes(tampon, rbx)
    mov rdi, tampon
    mov rsi, rbx
    call compter_lignes
    add [compteurs + 8], rax

    ; Compter les mots, un octet à la fois
    xor rcx, rcx                ; rcx = position dans le tampon
.examiner:
    movzx eax, byte [tampon + rcx]  ; eax = octet en cours
    cmp eax, 10
    je .separateur
    cmp eax, ' '
    je .separateur
    cmp eax, 9                  ; tabulation
    je .separateur

    ; Ni espace, ni tabulation, ni saut de ligne : on est dans un mot
    cmp r12, 1
    je .suivant                 ; mot déjà compté à sa première lettre
    inc qword [compteurs + 16]  ; un mot de plus
    mov r12, 1
    jmp .suivant

.separateur:
    xor r12, r12                ; le mot est fini
.suivant:
    inc rcx
    cmp rcx, rbx
    jb .examiner
    jmp .lire                   ; r12 est gardé : un mot coupé ne compte qu'une fois

    ; Préparer la ligne : chaque nombre suivi d'un espace
.afficher:
    xor r12, r12                ; r12 = numéro du compteur (0, 1, 2)
    xor r13, r13                ; r13 = position dans sortie
.nombre:
    mov rdi, [compteurs + r12*8]
    lea rsi, [sortie + r13]
    call entier_vers_decimal    ; rax = nombre de chiffres écrits
    add r13, rax
    mov byte [sortie + r13], ' '
    inc r13
    inc r12
    cmp r12, 3
    jb .nombre

    ; Le dernier espace devient un saut de ligne, suivi de l'octet nul
    mov byte [sortie + r13 - 1], 10
    mov byte [sortie + r13], 0

    ; Écrire la ligne : ecrire_chaine(1, sortie)
    mov edi, 1
    mov rsi, sortie
    call ecrire_chaine

    ; Fermer le fichier s'il y en a un : close(r15)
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
