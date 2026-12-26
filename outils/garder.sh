#!/bin/sh
# Vide un dossier de cache, sauf les fichiers nommés : garder.sh DOSSIER [NOM…]   garder.sh --test
if [ "$1" = --test ]; then
    d=$(mktemp -d) && touch "$d/a.jpg" "$d/b.jpg" "$d/12" "$d/1"
    sh "$0" "$d" a.jpg 12
    reste=$(ls "$d" | tr '\n' ' ')
    sh "$0" "$d"
    [ "$reste" = "12 a.jpg " ] && [ -z "$(ls "$d")" ] && rmdir "$d" && echo ok
    exit
fi
d=${1:?dossier manquant}
shift
for f in "$d"/*; do
    [ -f "$f" ] || continue
    case " $* " in
        *" ${f##*/} "*) ;;
        *) rm -f -- "$f" ;;
    esac
done
