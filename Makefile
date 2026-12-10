# Makefile : assemble et lie les filtres
#   make        construit les programmes
#   make test   construit puis lance les tests
#   make clean  supprime les fichiers objets et les exécutables

# Sur un poste arm64, on lie avec un éditeur de liens croisé et on exécute avec QEMU.
ARCH := $(shell uname -m)
ifeq ($(ARCH),x86_64)
LD := ld
RUN :=
else
LD := x86_64-linux-gnu-ld
RUN := qemu-x86_64
endif

PROGRAMMES := majuscules compte inverse

all: $(PROGRAMMES)

%.o: %.asm
	nasm -f elf64 -g -F dwarf $< -o $@

# On lie chaque filtre avec lib.o, qui n'est assemblé qu'une fois
$(PROGRAMMES): %: %.o lib.o
	$(LD) $^ -o $@

test: all
	RUN="$(RUN)" ./tests.sh

clean:
	rm -f *.o $(PROGRAMMES)

.PHONY: all test clean
.PRECIOUS: %.o
