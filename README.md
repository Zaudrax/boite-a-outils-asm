# Boîte à outils en assembleur

Trois petits filtres de texte écrits en assembleur x86-64 (NASM) pour Linux, sans bibliothèque C. Chacun lit l'entrée standard et écrit sur la sortie standard.

| Filtre | Rôle | Commande équivalente |
|---|---|---|
| `majuscules` | met les lettres de a à z en majuscules | `tr a-z A-Z` |
| `compte` | affiche le nombre d'octets, de lignes et de mots | `wc` |
| `inverse` | écrit une ligne à l'envers (256 caractères au plus) | `rev` |

## Installer les outils

Sur Debian ou Ubuntu :

```bash
sudo apt install nasm binutils make gdb gawk util-linux
```

Sur un poste arm64, il faut en plus `binutils-x86-64-linux-gnu`, `qemu-user` et `gdb-multiarch`.Le Makefile choisit les bonne commandes selon la machine. La dernière partie explique comment lancer les filtres et GDB sur ce poste.

## Construire

```bash
make
```

`make clean` supprime les fichiers fabriqués.

## Tester

```bash
make test
```

Les 14 cas de `tests.sh` comparent chaque filtre à la commande équivalente. Le script s'arrête au premier écart et affiche le cas fautif.

## Exemples

```console
$ echo 'Le Lab 42' | ./majuscules
LE LAB 42
$ printf 'un deux trois\n' | ./compte
14 1 3
$ echo 'bonjour' | ./inverse
ruojnob
```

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

La suite est la même que dans la session GDB ci-dessus, à deux différences près : `continue` remplace `run < entree.txt`, et `LE LAB 42` s'affiche dans le premier terminal
