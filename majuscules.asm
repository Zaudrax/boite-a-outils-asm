; majuscules.asm : recopie l'entrée standard sur la sortie standard
; en remplaçant les lettres minuscules (a à z) par des majuscules.
; Les autres octets ne changent pas.
; Avec un argument, lit le fichier qu'il nomme au lieu de l'entrée standard.

TAILLE  equ 4096                ; taille d'un bloc de lecture

extern ouvrir_entree            ; lib.asm
extern en_majuscules

section .bss
tampon  resb TAILLE             ; le bloc en cours de traitement

section .text
global _start

_start:
    ; Choisir l'entrée : ouvrir_entree(argc, argv)
    mov rdi, [rsp]              ; rdi = argc, en haut de la pile
    lea rsi, [rsp + 8]          ; rsi = argv, l'adresse de argv[0] juste au-dessus
    call ouvrir_entree
    mov r15, rax                ; r15 = descripteur à lire (0 : entrée standard)

    ; Lire un bloc : read(r15, tampon, TAILLE)
.lire:
    mov rax, 0
    mov rdi, r15
    mov rsi, tampon
    mov rdx, TAILLE
    syscall
    cmp rax, 0
    jle .fin                    ; 0 : plus rien à lire (négatif : erreur)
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
    jmp .lire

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
