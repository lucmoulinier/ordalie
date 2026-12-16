#!/bin/bash
# Lance tous les tests d'Ordalie et donne un verdict par test : OK, ECHEC ou NON TESTE (réseau indisponible).
# Usage : test/lance_tout.sh [-j n] [-r dossier_resultats] [-c] [motif ...]
#   -j n : tests en parallèle (2 par défaut), chacun avec son instance du banc et son écran Xvfb
#   -c   : mesure la couverture des procédures (GUI_PROBE_COV), dans dossier_resultats/couverture
#   motif : seulement les tests dont le nom contient un des motifs (ex. saisies limites/)
# Arbre testé : ODIR (clordali par défaut). Code de sortie : 1 si un test échoue.
cd "$(dirname "$(readlink -f "$0")")/.." || exit 2
RACINE=$PWD
export ODIR=${ODIR:-$RACINE}; export ORDALIDIR=$ODIR GSCOPEDIR=${GSCOPEDIR:-/home/ripp/gscope}
T=/home/moumou/tcl/bin/tclsh8.6; W=/home/moumou/tcl/bin/wish8.6
BANC=$HOME/.cache/claude-ordalie-tests/probe/gui_instance.sh
J=2; COV=0; RES=""
while getopts j:r:c o; do case $o in j) J=$OPTARG;; r) RES=$OPTARG;; c) COV=1;; *) exit 2;; esac; done
shift $((OPTIND-1)); MOTIFS=("$@")
RES=${RES:-$(mktemp -d "${TMPDIR:-/tmp}/tests_ordalie_XXXXXX")}; mkdir -p "$RES" || exit 2; rm -f "$RES"/*.verdict
[ $COV = 1 ] && mkdir -p "$RES/couverture"

# tests qui ouvrent eux-mêmes Ordalie dans un wish (sous Xvfb), et tests pilotés par le banc
WISH="features_gff3 pci_demande viewer3d_cpk_refresh viewer3d_instance groupsim modes_selection"
RESEAU="addseq_uniprot cif_noms groupes_instance retrieve_info"
liste() {
    local f b
    for f in test/*_test.tcl test/saisies/*_test.tcl test/limites/*_test.tcl test/fonctions/*_test.tcl test/enchainements/*_test.tcl \
	     test/statique/*_test.tcl test/phase3/*_test.tcl; do
	[ -f "$f" ] || continue
	b=$(basename "$f" _test.tcl)
	case $f in
	    test/ord_maj_test.tcl) echo "$f|T_tutorial_maj.ord|test/T_tutorial_maj.ord";;
	    test/phase3/allerretour_test.tcl) for x in T_tutorial_maj.ord R_tutorial_maj.ord I_maj.xml; do echo "$f|$x|$RACINE/test/$x"; done;;
	    test/modes_selection_test.tcl) echo "$f|D_maj.xml|"; [ -f test/R_maj.ord ] && echo "$f|R_maj.ord|test/R_maj.ord";;
	    *) echo "$f||";;
	esac
    done
}
un() {  # un <instance> <fichier|étiquette|argument>
    local N=$1 f nom arg b t0 rc v
    IFS='|' read -r f nom arg <<< "$2"
    b=$(basename "$f" _test.tcl)
    local id=$(echo "${f#test/}" | sed 's/_test\.tcl$//; s:/:.:g')${nom:+.$nom}
    t0=$(date +%s)
    [ $COV = 1 ] && export GUI_PROBE_COV="$RES/couverture/T_$id.cov"
    if [[ " $RESEAU " == *" $b "* ]] && ! curl -sf -o /dev/null --max-time 20 "https://rest.uniprot.org/uniprotkb/stream?format=fasta&query=accession:P12345"; then
	echo "NONTESTE réseau : UniProt ne répond pas" > "$RES/$id.log"; rc=3
    elif [[ " $WISH " == *" $b "* ]]; then
	timeout 3600 xvfb-run -a -n $((200+10*N)) -s "-screen 0 1600x1000x24 +extension GLX" $W "$f" $arg > "$RES/$id.log" 2>&1; rc=$?
    elif [[ $f == test/ord_maj_test.tcl ]]; then
	timeout 3600 xvfb-run -a -n $((200+10*N)) -s "-screen 0 1600x1000x24" $T "$f" "$arg" $N > "$RES/$id.log" 2>&1; rc=$?
    else
	timeout 3600 xvfb-run -a -n $((200+10*N)) -s "-screen 0 1600x1000x24" $T "$f" $N $arg > "$RES/$id.log" 2>&1; rc=$?
    fi
    $BANC stop $N > /dev/null 2>&1
    v=OK
    if [ $rc = 3 ] || grep -aq '^NONTESTE' "$RES/$id.log"; then v="NON TESTE"
    elif [ $rc != 0 ] || grep -aqE '^FAIL' "$RES/$id.log" || grep -aqE 'Failed[[:space:]]+[1-9]' "$RES/$id.log"; then v=ECHEC
    elif ! grep -aqE 'BILAN|Passed' "$RES/$id.log"; then v=ECHEC; echo "FAIL pas de bilan : test interrompu" >> "$RES/$id.log"
    elif ! grep -aqE '^ *OK|Passed[[:space:]]+[1-9]|\[ OK \]' "$RES/$id.log"; then v=ECHEC; echo "FAIL aucun contrôle exécuté" >> "$RES/$id.log"; fi
    echo "$v" > "$RES/$id.verdict"
    printf '%-10s %-45s %5d s  %s\n' "$v" "$id" $(($(date +%s)-t0)) "$(grep -acE '^OK' "$RES/$id.log") contrôles"
    [ "$v" = ECHEC ] && grep -aE '^FAIL' "$RES/$id.log" | cut -c1-250 | head -8 | sed 's/^/           /'
    return 0
}
mapfile -t L < <(liste | while IFS= read -r l; do
    [ ${#MOTIFS[@]} = 0 ] && { echo "$l"; continue; }
    for m in "${MOTIFS[@]}"; do [[ $l == *"$m"* ]] && { echo "$l"; break; }; done; done)
echo "${#L[@]} tests, $J en parallèle, arbre $ODIR, résultats dans $RES"
# file commune : chaque ouvrier prend le test suivant (verrou), avec son numéro d'instance
echo 0 > "$RES/.suivant"
ouvrier() {
    local N=$1 i
    while :; do
	i=$(flock "$RES/.verrou" bash -c 'i=$(cat "$0"); echo $((i+1)) > "$0"; echo $i' "$RES/.suivant")
	[ "$i" -lt "${#L[@]}" ] || break
	un $N "${L[$i]}"
    done
}
PIDS=()
for ((w=0; w<J; w++)); do ouvrier $((31+w)) & PIDS+=($!); done
wait "${PIDS[@]}"
nb() { cat "$RES"/*.verdict 2>/dev/null | grep -c "^$1"; }
echo "BILAN : $(nb OK) OK, $(nb ECHEC) échec(s), $(nb 'NON TESTE') non testé(s)"
[ "$(nb ECHEC)" = 0 ]
