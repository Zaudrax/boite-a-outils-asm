; lib.asm : fonctions communes aux filtres, en convention System V AMD64.
; Arguments dans rdi, rsi, rdx, rcx, r8, r9 ; retour dans rax.
; rax, rcx, rdx, rsi, rdi et r8 à r11 peuvent être modifiés.
; rbx, rbp, r12 à r15 et rsp doivent être rendus intacts.

SYS_WRITE equ 1
SYS_OPEN  equ 2
O_RDONLY  equ 0

section .text
global longueur
global ecrire_chaine
global entier_vers_decimal
global en_majuscules
global compter_lignes
global ouvrir_entree

; longueur
; Rôle    : compte les octets d'une chaîne avant son octet nul.
; Entrée  : rdi = adresse de la chaîne
; Retour  : rax = nombre d'octets
; Modifie : rax
; En C    : size_t longueur(const char *chaine);
longueur:
    xor eax, eax                ; rax = nombre d'octets comptés
.boucle:
    cmp byte [rdi + rax], 0
    je .fin
    inc rax
    jmp .boucle
.fin:
    ret

; ecrire_chaine
; Rôle    : écrit une chaîne sans son octet nul, avec
;           write(fd, chaine, longueur(chaine)).
; Entrées : edi = descripteur, rsi = adresse de la chaîne
; Retour  : rax = octets écrits, ou -errno
; Modifie : rax, rcx, rdx, rsi, rdi, r11 (rcx et r11 par syscall)
;           rbx et r12 servent, mais sont sauvegardés puis restaurés
; En C    : long ecrire_chaine(int fd, const char *chaine);
ecrire_chaine:
    push rbx                    ; on sauvegarde rbx et r12 
    push r12
    sub rsp, 8                  ; alignée sur 16 octets avant le call
    mov ebx, edi                ; ebx = fd, gardé pendant l'appel à longueur
    mov r12, rsi                ; r12 = chaîne, idem
    mov rdi, rsi
    call longueur               ; rax = nombre d'octets à écrire
    mov edi, ebx
    mov rsi, r12
    mov rdx, rax
    mov eax, SYS_WRITE
    syscall                     ; rax = octets écrits ou -errno
    add rsp, 8
    pop r12
    pop rbx
    ret

; entier_vers_decimal
; Rôle    : écrit un entier non signé en décimal, suivi d'un octet nul.
; Entrées : rdi = valeur, rsi = tampon d'au moins 21 octets
;           (20 chiffres au plus, et l'octet nul)
; Retour  : rax = nombre de chiffres écrits
; Modifie : rax, rcx, rdx, r8, r9
; En C    : size_t entier_vers_decimal(unsigned long valeur, char *tampon);
entier_vers_decimal:
    mov r8, 10                  ; r8 = diviseur

    ; Compter les chiffres : diviser par 10 jusqu'à tomber à 0
    mov rax, rdi
    xor ecx, ecx                ; rcx = nombre de chiffres
.compter:
    xor edx, edx
    div r8                      ; rax = quotient, rdx = reste
    inc rcx
    test rax, rax
    jnz .compter                ; pour 0, un seul tour : 1 chiffre

    ; Écrire l'octet nul, puis les chiffres de droite à gauche
    mov byte [rsi + rcx], 0
    mov rax, rdi
    mov r9, rcx                 ; r9 = position juste après le chiffre à écrire
.chiffre:
    xor edx, edx
    div r8                      ; rdx = dernier chiffre
    add dl, '0'                 ; chiffre -> caractère
    dec r9
    mov [rsi + r9], dl
    test rax, rax
    jnz .chiffre

    mov rax, rcx
    ret

; en_majuscules
; Rôle    : remplace sur place les lettres de a à z par des majuscules.
; Entrées : rdi = adresse du tampon, rsi = nombre d'octets
; Retour  : aucun
; Modifie : rax, rcx
; En C    : void en_majuscules(char *tampon, size_t n);
en_majuscules:
    xor ecx, ecx                ; rcx = position dans le tampon
.boucle:
    cmp rcx, rsi
    jae .fin                    ; fin du tampon (si n = 0, on sort tout de suite)
    movzx eax, byte [rdi + rcx]
    cmp eax, 'a'
    jb .suivant                 ; avant 'a' : pas une minuscule
    cmp eax, 'z'
    ja .suivant                 ; après 'z' : pas une minuscule
    sub eax, 32                 ; 'a' vaut 97 et 'A' vaut 65 : 32 d'écart
    mov [rdi + rcx], al
.suivant:
    inc rcx
    jmp .boucle
.fin:
    ret

; compter_lignes
; Rôle    : compte les sauts de ligne (octet 10) dans un tampon.
; Entrées : rdi = adresse du tampon, rsi = nombre d'octets
; Retour  : rax = nombre de sauts de ligne
; Modifie : rax, rcx
; En C    : size_t compter_lignes(const char *tampon, size_t n);
compter_lignes:
    xor eax, eax                ; rax = sauts de ligne trouvés
    xor ecx, ecx                ; rcx = position dans le tampon
.boucle:
    cmp rcx, rsi
    jae .fin
    cmp byte [rdi + rcx], 10
    jne .suivant
    inc rax
.suivant:
    inc rcx
    jmp .boucle
.fin:
    ret

; ouvrir_entree
; Rôle    : choisit l'entrée d'un filtre : l'entrée standard s'il n'y a
;           pas d'argument, sinon le fichier argv[1] ouvert en lecture.
; Entrées : rdi = argc, rsi = adresse de argv[0]
; Retour  : rax = 0 sans argument, sinon un descripteur ou -errno
; Modifie : rax ; avec un argument, aussi rcx, rdx, rsi, rdi, r11
; En C    : long ouvrir_entree(long argc, char **argv);
ouvrir_entree:
    xor eax, eax                ; rax = 0 : l'entrée standard
    cmp rdi, 2
    jl .fin                     ; argc < 2 : seulement le nom du programme
    mov rdi, [rsi + 8]          ; rdi = argv[1], 8 octets après argv[0]
    mov esi, O_RDONLY
    xor edx, edx                ; mode : sert seulement à la création
    mov eax, SYS_OPEN
    syscall
.fin:
    ret
