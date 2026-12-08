#!/bin/sh
# tests.sh : compare chaque filtre à la commande Linux équivalente.
# S'arrête avec le code 1 au premier écart. Lancé par « make test ».
# RUN est transmis par le Makefile : vide sur x86-64, qemu-x86_64 ailleurs.

dossier=$(mktemp -d)
trap 'rm -rf "$dossier"' EXIT
entree=$dossier/entree
attendu=$dossier/attendu
obtenu=$dossier/obtenu
reussis=0

# Ce que chaque filtre doit afficher, d'après les outils du système
ref_majuscules() { tr a-z A-Z; }
ref_compte() { wc | awk '{ print $3, $1, $2 }'; }   # wc donne lignes, mots, octets
ref_inverse() { rev; }

# verifie FILTRE NOM : lance le filtre sur $entree et compare
verifie() {
    "ref_$1" < "$entree" > "$attendu"
    $RUN "./$1" < "$entree" > "$obtenu"
    code=$?
    if [ "$code" -ne 0 ] || ! cmp -s "$attendu" "$obtenu"; then
        echo "ECHEC : $1, $2 (code de sortie $code)"
        echo "attendu :"; head -c 300 "$attendu"
        echo "obtenu :"; head -c 300 "$obtenu"
        exit 1
    fi
    echo "ok : $1, $2"
    reussis=$((reussis + 1))
}

# majuscules
printf '' > "$entree";                              verifie majuscules "entree vide"
printf 'un\nDeux\ntrois\n' > "$entree";             verifie majuscules "plusieurs lignes"
printf 'az AZ 09 @[`{ !?\n' > "$entree";            verifie majuscules "caracteres non lettres"
seq -f 'ligne %g' 1 1000 > "$entree";               verifie majuscules "plus de 4096 octets"

# compte
printf '' > "$entree";                              verifie compte "entree vide"
printf 'un deux\ntrois\n\nquatre\n' > "$entree";    verifie compte "plusieurs lignes"
printf '  42\t\t+ 7 \n = 49' > "$entree";           verifie compte "espaces et tabulations"
seq -f 'ligne %g' 1 1000 > "$entree";               verifie compte "plus de 4096 octets"
printf '%4094s%s\n' '' 'bonjour' > "$entree";       verifie compte "mot coupe entre deux blocs"

# inverse (une seule ligne par cas)
printf '' > "$entree";                              verifie inverse "entree vide"
printf '\n' > "$entree";                            verifie inverse "ligne vide"
printf 'bonjour\n' > "$entree";                     verifie inverse "un mot"
printf 'a + b = 42 !\n' > "$entree";                verifie inverse "caracteres non lettres"
printf '%255s%s\n' 'debut' 'x' > "$entree";         verifie inverse "256 caracteres"

echo "$reussis cas reussis"
