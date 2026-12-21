# Souris et clavier sur la fenêtre vide (aucun fichier ouvert) : aucune erreur de fond (signalé le 2026-12-21 par un
# utilisateur de la version installée : "index is not valid !" à chaque mouvement), et pas d'arrêt brutal (Maj+flèche). Aussi : bgerror est définie pour
# tous les utilisateurs et n'échoue jamais elle-même (BuildDistrib la recopie dans l'exécutable).
# Usage : tclsh8.6 test/fenetre_vide_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
set Gestes {<Motion> <Leave> <1> <B1-Motion> <ButtonRelease-1> <1> <ButtonRelease-1> <Control-1> <Shift-1> <3> <ButtonRelease-3>
    <Control-3> <4> <5> <BackSpace> <Shift-BackSpace> <Shift-Left> <Shift-Right> <Control-Key-a>}
proc Essaie {tag} {
    foreach w {NomTextSeq NomNomSeq} {
	foreach g $::Gestes {
	    set r [W::fire [string map [list @W@ $w @G@ $g] {
		set ::ErrVide {}
		catch {rename ::bgerror ::bgerror_vide}
		proc ::bgerror {m} {lappend ::ErrVide $m}
		focus -force [set ::@W@]
		if {[regexp {BackSpace|Left|Right|Key} @G@]} {event generate [set ::@W@] @G@} else {event generate [set ::@W@] @G@ -x 40 -y 30}
		update; after 20; update
		rename ::bgerror {}; rename ::bgerror_vide ::bgerror
	    }] 20000]
	    set e [Q {set ::ErrVide}]
	    V "$tag : $w $g" {$e eq "" && ! [Err $r]} "$e [Bref $r]"
	}
    }
}
if {[catch {
    Start ""
    V "fenêtre vide" {! [Ouvert]}
    Essaie "au départ"
    F "ouverture" "OuvrirFichierAlignementDansOrdali Unk [Present s4]; update"
    Essaie "fichier ouvert"
    Ferme
    Essaie "après fermeture"
    # l'erreur est écrite, avec sa pile, et bgerror n'échoue pas : autre utilisateur, sans USER, sans errorInfo utile
    foreach {tag u} {"autre utilisateur" {set ::env(USER) ami} "sans USER" {unset -nocomplain ::env(USER)}} {
	V "bgerror, $tag" {[Q [string map [list @U@ $u] {
	    set u $::env(USER); @U@
	    set r [catch {::bgerror "essai"}]
	    set ::env(USER) $u
	    set r
	}]] == 0}
    }
    Stop
} m]} {V "déroulement du test" 0 "$m"; catch Stop}
Fin
