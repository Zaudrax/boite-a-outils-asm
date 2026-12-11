; majuscules.asm : recopie l'entrée standard sur la sortie standard
; en remplaçant les lettres minuscules (a à z) par des majuscules.
; Les autres octets ne changent pas.
; Avec un argument, lit le fichier qu'il nomme au lieu de l'entrée standard.
; En cas d'échec : un message sur la sortie d'erreur et le code de sortie 1.

TAILLE  equ 4096                ; taille d'un bloc de lecture

extern ouvrir_entree            ; lib.asm
extern en_majuscules
extern ecrire_chaine

section .rodata
msg_usage      db "majuscules : trop d'arguments (usage : majuscules [FICHIER])", 10, 0
msg_ouverture  db "majuscules : impossible d'ouvrir le fichier", 10, 0
msg_lecture    db "majuscules : impossible de lire l'entrée", 10, 0
msg_ecriture   db "majuscules : impossible d'écrire la sortie", 10, 0

section .bss
tampon  resb TAILLE             ; le bloc en cours de traitement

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

    ; Lire un bloc : read(r15, tampon, TAILLE)
.lire:
    mov rax, 0
    mov rdi, r15
    mov rsi, tampon
    mov rdx, TAILLE
    syscall
    cmp rax, 0
    jl .erreur_lecture          ; négatif : read a échoué (-errno)
    je .fin                     ; 0 : plus rien à lire
    mov rbx, rax                ; rbx = nombre d'octets lus, conservé par syscall et call

    ; Convertir le bloc : en_majuscules(tampon, rbx)
    mov rdi, tampon
    mov rsi, rbx
    call en_majuscules

    ; Écrire le bloc : write(1, tampon, rbx), puis lire le suivant
    mov rax, 1
    mov rdi, 1
    mov rsi, tampon
    mov rdx, rbx
    syscall
    cmp rax, 0
    jl .erreur_ecriture         ; négatif : write a échoué (-errno)
    jmp .lire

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
