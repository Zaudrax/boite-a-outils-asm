# Boîte à outils en assembleur

Trois petits filtres de texte écrits en assembleur x86-64 (NASM) pour Linux, sans bibliothèque C. Chacun lit l'entrée standard, ou le fichier donné en argument, et écrit sur la sortie standard. Leurs fonctions communes sont dans `lib.asm`.

| Filtre | Rôle | Commande équivalente |
|---|---|---|
| `majuscules` | met les lettres de a à z en majuscules | `tr a-z A-Z` |
| `compte` | affiche le nombre d'octets, de lignes et de mots | `wc` |
| `inverse` | écrit une ligne à l'envers (256 caractères au plus) | `rev` |

## Installer les outils

Sur Debian ou Ubuntu :

```bash
sudo apt install nasm binutils make gdb gawk util-linux strace
```

Sur un poste arm64, il faut en plus `binutils-x86-64-linux-gnu`, `qemu-user` et `gdb-multiarch`. Le Makefile choisit les bonnes commandes selon la machine. La dernière partie explique comment lancer les filtres, les tracer et les suivre avec GDB sur ce poste.

## Construire

```bash
make
```

`make clean` supprime les fichiers fabriqués.

## Utiliser les filtres

```
./majuscules [FICHIER]
./compte [FICHIER]
./inverse [FICHIER]
```

Sans argument, le filtre lit l'entrée standard. Avec un argument, il lit le fichier nommé. Le résultat est le même dans les deux cas et va sur la sortie standard.

```console
$ echo 'Le Lab 42' | ./majuscules
LE LAB 42
$ printf 'un deux trois\n' | ./compte
14 1 3
$ echo 'bonjour' | ./inverse
ruojnob
$ printf 'le lab 42\n' > entree.txt
$ ./compte entree.txt
10 1 3
$ ./inverse entree.txt
24 bal el
```

Le code de sortie vaut 0 si tout s'est bien passé, 1 en cas d'échec. Dans ce cas, le filtre écrit une seule ligne sur la sortie d'erreur, qui commence par son nom, et rien de plus sur la sortie standard.

| Situation | Appel système en échec | Message |
|---|---|---|
| fichier inexistant ou interdit en lecture | `open` | `NOM : impossible d'ouvrir le fichier` |
| répertoire en argument | `read` | `NOM : impossible de lire l'entrée` |
| sortie pleine, par exemple `/dev/full` | `write` | `NOM : impossible d'écrire la sortie` |
| plus d'un argument | aucun | `NOM : trop d'arguments (usage : NOM [FICHIER])` |

```console
$ ./compte absent.txt; echo $?
compte : impossible d'ouvrir le fichier
1
$ ./majuscules entree.txt > /dev/full; echo $?
majuscules : impossible d'écrire la sortie
1
```

## Les fonctions de lib.asm

Elles suivent la convention System V AMD64 : les arguments arrivent dans `rdi`, `rsi`, `rdx`, `rcx`, `r8`, `r9`, et le résultat repart dans `rax`. Une fonction a le droit de modifier `rax`, `rcx`, `rdx`, `rsi`, `rdi` et `r8` à `r11`. Elle doit rendre intacts `rbx`, `rbp`, `r12` à `r15` et `rsp`. La colonne « Modifie » donne, parmi ceux-là, les registres que chaque fonction change.

| Fonction | Rôle | Entrées | Retour | Modifie | Utilisée par |
|---|---|---|---|---|---|
| `longueur` | compte les octets d'une chaîne avant son octet nul | `rdi` = chaîne | `rax` = nombre d'octets | `rax` | `ecrire_chaine` |
| `ecrire_chaine` | écrit une chaîne sans son octet nul | `edi` = descripteur, `rsi` = chaîne | `rax` = octets écrits, ou -errno | `rax`, `rcx`, `rdx`, `rsi`, `rdi`, `r11` | les trois filtres |
| `entier_vers_decimal` | écrit un entier non signé en décimal, suivi d'un octet nul | `rdi` = valeur, `rsi` = tampon de 21 octets au moins | `rax` = nombre de chiffres | `rax`, `rcx`, `rdx`, `r8`, `r9` | `compte` |
| `en_majuscules` | met en majuscules, sur place, les lettres de a à z | `rdi` = tampon, `rsi` = nombre d'octets | aucun | `rax`, `rcx` | `majuscules` |
| `compter_lignes` | compte les sauts de ligne (octet 10) | `rdi` = tampon, `rsi` = nombre d'octets | `rax` = nombre de sauts de ligne | `rax`, `rcx` | `compte` |
| `ouvrir_entree` | ouvre `argv[1]` en lecture, ou garde l'entrée standard | `rdi` = argc, `rsi` = adresse de `argv[0]` | `rax` = 0 sans argument, sinon un descripteur ou -errno | `rax` ; avec un argument, aussi `rcx`, `rdx`, `rsi`, `rdi`, `r11` | les trois filtres |

`rcx` et `r11` apparaissent dès qu'il y a un `syscall` : le processeur s'en sert pour revenir au programme. `ecrire_chaine` garde ses arguments dans `rbx` et `r12` pendant l'appel à `longueur`. Elle les sauvegarde sur la pile en entrant et les restaure avant `ret`.

## Tester

```bash
make test
```

La commande lance deux programmes, dans cet ordre :

- `test_lib` vérifie les fonctions de calcul de `lib.asm` sur des cas choisis (chaîne vide, valeur 0, plus grand entier sur 64 bits, caractères voisins des minuscules), puis contrôle que `rbx`, `rbp` et `r12` à `r15` n'ont pas changé. Il sort avec le code 0, ou avec le numéro de la première vérification en échec, que `make` affiche sous la forme `Error N`.
- `tests.sh` compare chaque filtre à `tr`, `wc` et `rev`, par l'entrée standard puis avec le fichier en argument, et provoque les quatre erreurs du tableau ci-dessus pour chaque filtre. Il compte 42 cas, s'arrête au premier écart et affiche le cas fautif.

## Traces strace

`strace` affiche chaque appel système d'un programme : son nom, ses arguments et ce que le noyau renvoie. On suit `majuscules` deux fois, sur un fichier lu avec succès puis sur un fichier inexistant. L'option `-o trace.txt` envoie la trace dans un fichier, pour ne pas la mélanger avec ce qu'écrit le filtre.

Les traces ci-dessous viennent de `strace` 6.13 sur un poste x86-64. Sur un poste arm64, on les obtient avec `qemu-x86_64 -strace`, au format un peu différent (voir la dernière partie). L'adresse affichée après argv change à chaque lancement.

### Fichier lu avec succès

```console
$ printf 'le lab 42\n' > entree.txt
$ strace -o trace.txt ./majuscules entree.txt
LE LAB 42
$ cat trace.txt
execve("./majuscules", ["./majuscules", "entree.txt"], 0x7ffe5c8ea968 /* 93 vars */) = 0
open("entree.txt", O_RDONLY)            = 3
read(3, "le lab 42\n", 4096)            = 10
write(1, "LE LAB 42\n", 10)             = 10
read(3, "", 4096)                       = 0
close(3)                                = 0
exit(0)                                 = ?
+++ exited with 0 +++
```

1. `execve(…) = 0` : le programme démarre. Le noyau charge `majuscules` et place sur la pile argc (2) et argv (`./majuscules`, `entree.txt`), que `_start` lit en premier. `93 vars` désigne les variables d'environnement, dont le filtre ne se sert pas.
2. `open("entree.txt", O_RDONLY) = 3` : `ouvrir_entree`, appelée avec argc = 2, ouvre le fichier en lecture seule. Le noyau renvoie le descripteur 3, le premier libre : 0, 1 et 2 sont déjà l'entrée standard, la sortie standard et la sortie d'erreur.
3. `read(3, "le lab 42\n", 4096) = 10` : `.lire` demande au plus 4096 octets (`TAILLE`) au descripteur 3 et en reçoit 10, tout le fichier. strace montre le contenu du tampon après l'appel.
4. `write(1, "LE LAB 42\n", 10) = 10` : les 10 octets convertis partent sur la sortie standard. L'appel à `en_majuscules` n'apparaît nulle part : il travaille en mémoire, sans appel système.
5. `read(3, "", 4096) = 0` : 0 octet lu, c'est la fin du fichier. `je .fin` sort de la boucle.
6. `close(3) = 0` : `r15` vaut 3 et non 0, il y a donc un fichier à fermer.
7. `exit(0) = ?` : le programme se termine avec le code 0, pris dans `r14`. Le `?` vient de ce qu'`exit` ne revient jamais. Un programme en C ferait plutôt `exit_group` ; celui-ci fait l'appel 60, `exit`.
8. `+++ exited with 0 +++` : cette ligne est ajoutée par strace, ce n'est pas un appel système. Elle donne le code reçu par le shell.

### Fichier inexistant

```console
$ strace -o trace.txt ./majuscules absent.txt
majuscules : impossible d'ouvrir le fichier
$ cat trace.txt
execve("./majuscules", ["./majuscules", "absent.txt"], 0x7ffeadeb6b48 /* 93 vars */) = 0
open("absent.txt", O_RDONLY)            = -1 ENOENT (Aucun fichier ou dossier de ce nom)
write(2, "majuscules : impossible d'ouvrir"..., 44) = 44
exit(1)                                 = ?
+++ exited with 1 +++
```

1. `execve(…) = 0` : même démarrage, avec `absent.txt` dans argv[1].
2. `open("absent.txt", O_RDONLY) = -1 ENOENT (…)` : le fichier n'existe pas. Dans `rax`, le noyau renvoie -2, c'est-à-dire -ENOENT (erreur numéro 2). strace l'affiche à la manière de la bibliothèque C : -1, le nom de l'erreur et sa description dans la langue du poste. Pour le filtre, `rax` est négatif : `jl .erreur_ouverture` est pris.
3. `write(2, "majuscules : impossible d'ouvrir"..., 44) = 44` : `ecrire_chaine` envoie le message sur la sortie d'erreur, le descripteur 2. Les 44 octets, comptés par `longueur`, sont ceux du message et de son saut de ligne. strace coupe les chaînes après 32 caractères et ajoute `...` ; l'option `-s 100` les montre en entier.
4. `exit(1) = ?` : le programme se termine avec le code 1, que `.echec` a mis dans `r14`.
5. `+++ exited with 1 +++` : le shell reçoit le code 1.

Après l'échec de `open`, le filtre ne lit rien et n'écrit rien sur le descripteur 1. Il ne fait pas non plus de `close` : `r15` vaut encore 0, puisqu'aucun fichier n'a été ouvert, et `je .termine` saute la fermeture.

## Session GDB

On suit `majuscules` sur la première lettre du texte `le lab 42`.

```console
$ printf 'le lab 42\n' > entree.txt
$ gdb -q ./majuscules
```

On pose un point d'arrêt au début de la boucle de conversion, puis on lance le programme avec le fichier en entrée.

```console
(gdb) break majuscules.asm:28
Breakpoint 1 at 0x401027: file majuscules.asm, line 28.
(gdb) run < entree.txt
Breakpoint 1, _start.convertir () at majuscules.asm:28
28	    movzx eax, byte [tampon + rcx]  ; eax = octet en cours
```

`rbx` vaut 10, car 10 octets ont été lus, et `rcx` vaut 0, la première position. Le tampon contient encore le texte d'origine.

```console
(gdb) info registers rax rbx rcx
rax            0xa                 10
rbx            0xa                 10
rcx            0x0                 0
(gdb) x/s &tampon
0x402000 <tampon>:	"le lab 42\n"
```

On exécute une instruction : `rax` reçoit 108, le code de la lettre `l`.

```console
(gdb) stepi
29	    cmp eax, 'a'
(gdb) info registers rax
rax            0x6c                108
```

108 est compris entre 97 (`a`) et 122 (`z`), donc aucun des deux sauts n'est pris et on arrive à la soustraction.

```console
(gdb) stepi
30	    jb .suivant                 ; avant 'a' : pas une minuscule
(gdb) stepi
31	    cmp eax, 'z'
(gdb) stepi
32	    ja .suivant                 ; après 'z' : pas une minuscule
(gdb) stepi
33	    sub eax, 32                 ; 'a' vaut 97 et 'A' vaut 65 : 32 d'écart
```

Après la soustraction, `rax` vaut 76, le code de `L`.

```console
(gdb) stepi
34	    mov [tampon + rcx], al
(gdb) info registers rax
rax            0x4c                76
```

L'instruction suivante range la lettre dans le tampon : seul le premier caractère a changé.

```console
(gdb) stepi
_start.suivant () at majuscules.asm:36
36	    inc rcx
(gdb) x/s &tampon
0x402000 <tampon>:	"Le lab 42\n"
```

On s'arrête ensuite juste avant l'écriture : `rcx` a rejoint `rbx`, la boucle est finie et tout le texte est converti.

```console
(gdb) delete 1
(gdb) break majuscules.asm:41
Breakpoint 2 at 0x401049: file majuscules.asm, line 41.
(gdb) continue
Breakpoint 2, _start.suivant () at majuscules.asm:41
41	    mov rax, 1
(gdb) info registers rbx rcx
rbx            0xa                 10
rcx            0xa                 10
(gdb) x/s &tampon
0x402000 <tampon>:	"LE LAB 42\n"
```

Le programme affiche le résultat et se termine avec le code 0.

```console
(gdb) continue
LE LAB 42
[Inferior 1 (process 289565) exited normally]
```

## Sur un poste arm64

Les filtres restent des programmes x86-64 : un processeur arm64 ne sait pas les exécuter. `make` et `make test` s'en occupent seuls. Pour lancer un filtre à la main, on le confie à `qemu-x86_64`, qui traduit ses instructions à la volée :

```console
$ echo 'Le Lab 42' | qemu-x86_64 ./majuscules
LE LAB 42
$ printf 'un deux trois\n' | qemu-x86_64 ./compte
14 1 3
$ echo 'bonjour' | qemu-x86_64 ./inverse
ruojnob
```

### Les traces

Sur ce poste, `strace` suivrait QEMU, pas le filtre. Les traces viennent donc de l'option `-strace` de `qemu-x86_64`, qui affiche chaque appel système du filtre au moment où il le traduit. Voici les deux mêmes cas :

```console
$ qemu-x86_64 -strace ./majuscules entree.txt
398443 open("entree.txt",O_RDONLY) = 3
398443 read(3,0x4030c4,4096) = 10
398443 write(1,0x4030c4,10)LE LAB 42
 = 10
398443 read(3,0x4030c4,4096) = 0
398443 close(3) = 0
398443 exit(0)
$ qemu-x86_64 -strace ./majuscules absent.txt
398447 open("absent.txt",O_RDONLY) = -1 errno=2 (No such file or directory)
398447 write(2,0x40203e,44)majuscules : impossible d'ouvrir le fichier
 = 44
398447 exit(1)
```

Les appels sont les mêmes et dans le même ordre ; seule la présentation change :

- chaque ligne commence par le numéro du processus ;
- il n'y a pas de ligne `execve`, puisque c'est QEMU qui charge le programme ;
- les tampons sont donnés par leur adresse et non par leur contenu : `0x4030c4` est `tampon`, `0x40203e` est `msg_ouverture` (`nm majuscules` le confirme) ;
- l'erreur est notée `errno=2` au lieu de `ENOENT` ;
- la trace part sur la sortie d'erreur, mêlée à ce qu'écrit le filtre : `LE LAB 42` s'intercale dans la ligne `write`, avant son résultat `= 10`. Avec `> /dev/null` à la fin de la commande, il ne reste que la trace.

### GDB

GDB ne peut pas démarrer de lui-même un programme x86-64 sur ce poste, donc `run` ne fonctionne pas. On démarre le programme sous QEMU, qui le bloque sur sa première instruction et attend GDB sur un port réseau. Il faut deux terminaux.

Dans le premier, on lance le programme avec son entrée. Il attend sans rien afficher.

```console
$ qemu-x86_64 -g 1234 ./majuscules < entree.txt
```

Dans le second, on ouvre `gdb-multiarch`, qui comprend le x86-64, et on se connecte au port 1234.

```console
$ gdb-multiarch -q ./majuscules
(gdb) target remote :1234
Remote debugging using :1234
_start () at majuscules.asm:16
16	    mov rax, 0
(gdb) break majuscules.asm:28
Breakpoint 1 at 0x401027: file majuscules.asm, line 28.
(gdb) continue
Breakpoint 1, _start.convertir () at majuscules.asm:28
28	    movzx eax, byte [tampon + rcx]  ; eax = octet en cours
```

La suite est la même que dans la session GDB ci-dessus, à deux différences près : `continue` remplace `run < entree.txt`, et `LE LAB 42` s'affiche dans le premier terminal.
