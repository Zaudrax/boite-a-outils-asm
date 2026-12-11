; test_lib.asm : vérifie les fonctions de calcul de lib.asm.
; rbx, rbp et r12 à r15 reçoivent des valeurs repères, contrôlées à la fin.
; Code de sortie : 0 si tout est juste, sinon le numéro de la première
; vérification en échec (echo $? pour le voir).

extern longueur
extern entier_vers_decimal
extern en_majuscules
extern compter_lignes

section .data
vide        db 0                        ; la chaîne vide
bonjour     db "bonjour", 0
zero        db "0", 0
maximum     db "18446744073709551615", 0    ; 2^64 - 1, 20 chiffres
nombre      times 21 db '?'             ; tampon de entier_vers_decimal (21 octets)
temoin      db '!'                      ; juste après nombre : ne doit pas changer
voisins     db "bonjour", 0
voisins_maj db "BONJOUR", 0
abcd        db "abcd", 0
abcd_2      db "ABcd", 0                ; seuls les 2 premiers octets convertis
lignes      db "a", 10, "b", 10, 10     ; 5 octets, 3 sauts de ligne
trois       db 10, 10, 10

section .text
global _start

_start:
    ; Valeurs repères, contrôlées par les vérifications 14 à 19
    mov rbx, 0x1111111111111111
    mov rbp, 0x2222222222222222
    mov r12, 0x3333333333333333
    mov r13, 0x4444444444444444
    mov r14, 0x5555555555555555
    mov r15, 0x6666666666666666

    ; edi reçoit le numéro de chaque vérification entre le cmp et le saut
    ; (mov ne touche pas aux drapeaux) : c'est le code de sortie en cas d'échec

    ; longueur

    ; 1 : longueur("") = 0
    mov rdi, vide
    call longueur
    cmp rax, 0
    mov edi, 1
    jne .echec

    ; 2 : longueur("bonjour") = 7
    mov rdi, bonjour
    call longueur
    cmp rax, 7
    mov edi, 2
    jne .echec

    ; entier_vers_decimal

    ; 3 : la valeur 0 donne 1 chiffre
    mov rdi, 0
    mov rsi, nombre
    call entier_vers_decimal
    cmp rax, 1
    mov edi, 3
    jne .echec

    ; 4 : le texte écrit est "0"
    mov rdi, nombre
    mov rsi, zero
    call egales
    cmp rax, 1
    mov edi, 4
    jne .echec

    ; 5 : la plus grande valeur donne 20 chiffres
    mov rdi, 18446744073709551615
    mov rsi, nombre
    call entier_vers_decimal
    cmp rax, 20
    mov edi, 5
    jne .echec

    ; 6 : le texte écrit est "18446744073709551615"
    mov rdi, nombre
    mov rsi, maximum
    call egales
    cmp rax, 1
    mov edi, 6
    jne .echec

    ; 7 : l'octet témoin, juste après les 21 octets, n'a pas changé
    cmp byte [temoin], '!'
    mov edi, 7
    jne .echec

    ; en_majuscules

    ; 8 : en_majuscules("bonjour") = "BONJOUR"
    mov rdi, voisins
    mov rsi, 7
    call en_majuscules
    mov rdi, voisins
    mov rsi, voisins_maj
    call egales
    cmp rax, 1
    mov edi, 8
    jne .echec

    ; 9 : n est respecté, les octets suivants ne changent pas
    mov rdi, abcd
    mov rsi, 2
    call en_majuscules
    mov rdi, abcd
    mov rsi, abcd_2
    call egales
    cmp rax, 1
    mov edi, 9
    jne .echec

    ; 10 : avec n = 0, rien ne change
    mov rdi, abcd
    mov rsi, 0
    call en_majuscules
    mov rdi, abcd
    mov rsi, abcd_2
    call egales
    cmp rax, 1
    mov edi, 10
    jne .echec

    ; compter_lignes

    ; 11 : un tampon vide ne contient aucun saut de ligne
    mov rdi, vide
    mov rsi, 0
    call compter_lignes
    cmp rax, 0
    mov edi, 11
    jne .echec

    ; 12 : "a\nb\n\n" contient 3 sauts de ligne
    mov rdi, lignes
    mov rsi, 5
    call compter_lignes
    cmp rax, 3
    mov edi, 12
    jne .echec

    ; 13 : n est respecté, 2 octets lus sur 3
    mov rdi, trois
    mov rsi, 2
    call compter_lignes
    cmp rax, 2
    mov edi, 13
    jne .echec

    ; 14 à 19 : les six registres repères sont intacts
    mov rax, 0x1111111111111111
    cmp rbx, rax
    mov edi, 14
    jne .echec
    mov rax, 0x2222222222222222
    cmp rbp, rax
    mov edi, 15
    jne .echec
    mov rax, 0x3333333333333333
    cmp r12, rax
    mov edi, 16
    jne .echec
    mov rax, 0x4444444444444444
    cmp r13, rax
    mov edi, 17
    jne .echec
    mov rax, 0x5555555555555555
    cmp r14, rax
    mov edi, 18
    jne .echec
    mov rax, 0x6666666666666666
    cmp r15, rax
    mov edi, 19
    jne .echec

    ; Tout est juste : exit(0)
    xor edi, edi

    ; Terminer : exit(edi)
.echec:
    mov rax, 60
    syscall

; egales
; Rôle    : compare deux chaînes terminées par un octet nul.
; Entrées : rdi = première chaîne, rsi = seconde chaîne
; Retour  : rax = 1 si elles sont identiques, 0 sinon
; Modifie : rax, rcx, rdx
egales:
    xor ecx, ecx                ; rcx = position
.boucle:
    movzx eax, byte [rdi + rcx]
    movzx edx, byte [rsi + rcx]
    cmp eax, edx
    jne .differentes
    test eax, eax
    jz .identiques              ; octet nul des deux côtés : fin
    inc rcx
    jmp .boucle
.differentes:
    xor eax, eax
    ret
.identiques:
    mov eax, 1
    ret
