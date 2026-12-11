# Makefile : assemble et lie les filtres
#   make        construit les programmes
#   make test   construit puis lance les tests (test_lib, puis tests.sh)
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

# Les filtres et test_lib sont liés avec lib.o, assemblé une seule fois
$(PROGRAMMES) test_lib: %: %.o lib.o
	$(LD) $^ -o $@

# test_lib passe en premier : « Erreur N » désigne sa vérification N
test: all test_lib
	$(RUN) ./test_lib
	RUN="$(RUN)" ./tests.sh

clean:
	rm -f *.o $(PROGRAMMES) test_lib

.PHONY: all test clean
.PRECIOUS: %.o
