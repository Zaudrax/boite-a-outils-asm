#!/bin/sh
# tests.sh : compare chaque filtre à la commande Linux équivalente (tr, wc, rev),
# par l'entrée standard puis avec le fichier en argument, et vérifie les cas
# d'erreur. S'arrête avec le code 1 au premier écart. Lancé par « make test ».
# RUN est transmis par le Makefile : vide sur x86-64, qemu-x86_64 ailleurs.

dossier=$(mktemp -d)
trap 'rm -rf "$dossier"' EXIT
entree=$dossier/entree
attendu=$dossier/attendu
obtenu=$dossier/obtenu
erreur=$dossier/erreur
reussis=0

# Ce que chaque filtre doit afficher, d'après les outils du système
ref_majuscules() { tr a-z A-Z; }
ref_compte() { wc | awk '{ print $3, $1, $2 }'; }   # wc donne lignes, mots, octets
ref_inverse() { head -n 1 | rev; }                  # inverse ne lit qu'une ligne

# echec MESSAGE : affiche ce qui a été obtenu et arrête le script
echec() {
    echo "ECHEC : $1 (code de sortie $code)"
    echo "attendu :"; head -c 300 "$attendu"
    echo "obtenu :"; head -c 300 "$obtenu"
    echo "sortie d'erreur :"; head -c 300 "$erreur"
    exit 1
}

# verifie FILTRE NOM : lance le filtre sur $entree, par l'entrée standard puis
# avec le fichier en argument. Attendu : code 0, la sortie de la commande
# de référence, rien sur la sortie d'erreur.
verifie() {
    "ref_$1" < "$entree" > "$attendu"

    $RUN "./$1" < "$entree" > "$obtenu" 2> "$erreur"
    code=$?
    if [ "$code" -ne 0 ] || ! cmp -s "$attendu" "$obtenu" || [ -s "$erreur" ]; then
        echec "$1, $2, entree standard"
    fi
    echo "ok : $1, $2, entree standard"

    $RUN "./$1" "$entree" > "$obtenu" 2> "$erreur"
    code=$?
    if [ "$code" -ne 0 ] || ! cmp -s "$attendu" "$obtenu" || [ -s "$erreur" ]; then
        echec "$1, $2, fichier en argument"
    fi
    echo "ok : $1, $2, fichier en argument"

    reussis=$((reussis + 2))
}

# verifie_echec FILTRE NOM MOT SORTIE [ARGUMENTS...] : lance le filtre sur
# $entree avec la sortie standard redirigée vers SORTIE. Attendu : code 1,
# rien sur la sortie standard, une seule ligne sur la sortie d'erreur, qui
# commence par le nom du filtre et contient MOT (l'erreur reconnue).
verifie_echec() {
    filtre=$1; nom=$2; mot=$3; sortie=$4
    shift 4
    : > "$attendu"
    : > "$obtenu"
    $RUN "./$filtre" "$@" < "$entree" > "$sortie" 2> "$erreur"
    code=$?
    if [ "$code" -ne 1 ] || [ -s "$obtenu" ] \
        || [ "$(wc -l < "$erreur")" -ne 1 ] || ! grep -q "^$filtre : .*$mot" "$erreur"; then
        echec "$filtre, $nom"
    fi
    echo "ok : $filtre, $nom"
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

# inverse
printf '' > "$entree";                              verifie inverse "entree vide"
printf '\n' > "$entree";                            verifie inverse "ligne vide"
printf 'bonjour\n' > "$entree";                     verifie inverse "un mot"
printf 'a + b = 42 !\n' > "$entree";                verifie inverse "caracteres non lettres"
printf '%255s%s\n' 'debut' 'x' > "$entree";         verifie inverse "256 caracteres"
seq -f 'ligne %g' 1 1000 > "$entree";               verifie inverse "plus de 257 octets"

# Erreurs, pour chaque filtre. L'entrée n'est pas vide : sinon inverse et
# majuscules n'écriraient rien, et /dev/full ne pourrait pas échouer.
printf 'bonjour\n' > "$entree"
for filtre in majuscules compte inverse; do
    verifie_echec $filtre "fichier inexistant" ouvrir "$obtenu" "$dossier/absent"
    verifie_echec $filtre "repertoire"         lire   "$obtenu" "$dossier"
    verifie_echec $filtre "sortie /dev/full"   crire  /dev/full
    verifie_echec $filtre "deux arguments"     usage  "$obtenu" "$entree" "$entree"
done

echo "$reussis cas reussis"
