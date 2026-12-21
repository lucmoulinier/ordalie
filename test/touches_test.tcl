# Toutes les combinaisons de touches et de boutons sur la fenêtre des séquences et celle des noms, demandé le 2026-12-21
# après un core dump avec Maj+flèche : ni arrêt d'Ordalie, ni erreur de fond, ni accès hors de l'alignement.
# Etats : fenêtre vide, fichier ouvert, éditeur (verrouillé ou non, début et fin de ligne), alignement d'une colonne.
# Usage : tclsh8.6 test/touches_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
# joué dans l'instance : toutes les touches d'un coup, la dernière est écrite dans un fichier avant d'être envoyée
# (pour la nommer si Ordalie s'arrête). Les raccourcis qui ouvrent une fenêtre ou quittent ne sont pas des actions sur
# l'alignement : leurs procédures sont neutralisées.
set Journal $Tmp/derniere_touche.txt
set Joue {
    set ::ErrT {}; set ::NbT 0; set L {}
    foreach p {AdieuOrdali SauveLAlignement SauveTempSeqlab ToggleFullScreen ToggleShowSeqFrame FromMenu ShowLongInfoSeq} {
	if {[info commands $p] ne "" && [info commands ${p}_vrai] eq ""} {rename $p ${p}_vrai; proc $p {args} {}}
    }
    catch {bind all <Control-Shift-r> {}}; catch {bind all <Control-Shift-R> {}}; catch {bind all <Alt-p> {}}
    rename ::bgerror ::bgerror_touches
    proc ::bgerror {m} {lappend ::ErrT "$::CetteTouche : $m [lrange [split $::errorInfo \n] 2 9]"}
    set touches {Left Right Up Down BackSpace Delete Home End Prior Next space Return Tab Escape Insert a c g x v m z A C M minus plus equal period
	0 1 9 KP_Left KP_Right KP_Up KP_Down KP_Home KP_End KP_Begin KP_Insert KP_Delete KP_Add KP_Subtract KP_0 KP_9 F1 F2 F3 F10}
    foreach w [list $::NomTextSeq $::NomNomSeq] {
	foreach m {"" Shift- Control- Alt- Control-Shift- Alt-Shift- Control-Alt-} {
	    foreach t $touches {lappend L [list $w <${m}Key-$t>]}
	    foreach b {1 2 3 4 5} {lappend L [list $w <${m}ButtonPress-$b>] [list $w <${m}ButtonRelease-$b>]}
	    lappend L [list $w <${m}Motion>]
	}
    }
    foreach e $L {
	lassign $e w ev
	set ::CetteTouche "$w $ev"
	set o [open @J@ w]; puts $o $::CetteTouche; close $o
	focus -force $w
	if {[regexp {Button|Motion} $ev]} {event generate $w $ev -x 40 -y 25} else {event generate $w $ev}
	update
	incr ::NbT
    }
    rename ::bgerror {}; rename ::bgerror_touches ::bgerror
    foreach p {AdieuOrdali SauveLAlignement SauveTempSeqlab ToggleFullScreen ToggleShowSeqFrame FromMenu ShowLongInfoSeq} {
	if {[info commands ${p}_vrai] ne ""} {rename $p {}; rename ${p}_vrai $p}
    }
}
proc Toutes {tag} {
    if {[catch {W::fire [string map [list @J@ $::Journal] $::Joue] 120000} r]} {
	set t "?"; catch {set o [open $::Journal]; set t [string trim [read $o]]; close $o}
	V "$tag : toutes les touches" 0 "ORDALIE S'EST ARRETE sur $t"
	return -code error "arrêt"
    }
    set e [Q {set ::ErrT}]
    V "$tag : [Q {set ::NbT}] touches, sans erreur" {$e eq "" && ! [Err $r]} "$e [Bref $r]"
}
proc Editeur {} {F "Editor" {ChangeMode seqlab; update} 60000}
# largeur identique partout, et curseur dans l'alignement
proc Coherent {tag} {
    V "$tag : lignes de même longueur" {[Q {llength [lsort -unique [lmap s [$::NomTextSeq output all] {string length $s}]]}] == 1}
    V "$tag : curseur dans l'alignement" {[Q {lassign [split [$::NomTextSeq cursor] .] r c; set s [$::NomTextSeq output all]; expr {$r >= 1 && $r <= [llength $s] && $c >= 0 && $c < [string length [lindex $s 0]]}}]}
}
if {[catch {
    Start ""
    Toutes "fenêtre vide"
    foreach f [expr {[info exists env(TOUCHES_FICHIERS)] ? $env(TOUCHES_FICHIERS) : {s4 unecol colgap}}] {
	F "ouverture $f" "OuvrirFichierAlignementDansOrdali Unk [Present $f]; update"
	Toutes "$f, fichier ouvert"
	Editeur
	foreach verrou {1 0} {
	    foreach pos {1.0 1.end 2.0 end} {
		Q "\$::NomTextSeq lock $verrou; \$::NomTextSeq cursor $pos"
		Toutes "$f, éditeur, verrou $verrou, curseur en $pos"
	    }
	}
	Coherent $f
	# Maj+flèche répété aux deux bords
	F "$f : Maj+flèches au bord" {set t $::NomTextSeq; foreach {p d} {1.0 Left 1.end Right} {$t cursor $p; for {set i 0} {$i < 30} {incr i} {focus -force $t; event generate $t <Shift-$d>; update}}}
	Coherent "$f, bords"
	# ligne de la première séquence (la première ligne peut être un séparateur) ; les chiffres déjà tapés sont oubliés
	Q {set ::Pos "[expr {[lsearch -regexp $::LNSeqlab {\S}]+1}].0"; ::tk::biotext::bufferNTimes empty}
	# grand nombre avant une touche : message, alignement inchangé
	set lg [Q {string length [lindex [$::NomTextSeq output all] 0]}]
	Q {probe::answer FaireLire 1}
	F "$f : 999999999 puis espace" {set t $::NomTextSeq; $t lock 0; $t cursor $::Pos; focus -force $t; foreach c [split 999999999 ""] {event generate $t <Key-$c>}; event generate $t <Key-space>; update}
	V "$f : alignement inchangé" {[Q {string length [lindex [$::NomTextSeq output all] 0]}] == $lg}
	# nombre avec un zéro devant : 08 = 8
	F "$f : 08 puis espace" {set t $::NomTextSeq; $t cursor $::Pos; foreach c {0 8 space} {focus -force $t; event generate $t <Key-$c>}; update}
	V "$f : 8 colonnes de plus" {[Q {string length [lindex [$::NomTextSeq output all] 0]}] == $lg+8}
	Ferme
	Toutes "$f, après fermeture"
    }
    Stop
} m]} {V "déroulement du test" 0 "$m"; catch Stop}
Fin
