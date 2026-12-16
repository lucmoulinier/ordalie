# K3 : core dump en passant d'une instance longue, affichée à droite, à l'instance d'origine plus courte (biotext
# gardait la position de défilement, au-delà de la fin). Aussi : Reset, "Leave without saving", fichier plus court
# ouvert ensuite, moins de séquences.
# Usage : tclsh8.6 test/instance_courte_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
proc Aligne {n l} {set t ""; for {set i 1} {$i <= $n} {incr i} {append t ">seq$i\n[string repeat MKTAYIAKQR [expr {$l/10}]]\n"}; return $t}
# affichage en bas à droite
set Fin {$::NomTextSeq xview moveto 1.0; CoupleY moveto 1.0; update}
proc Vue {tag} {V "$tag : position dans l'alignement" {[Q {expr {[lindex [$::NomTextSeq xview] 0] < 1.0 && [lindex [$::NomTextSeq yview] 0] < 1.0 && [lindex [$::WTexteRegle xview] 0] < 1.0 && [lindex [$::NomNomSeq yview] 0] < 1.0}}]} [Q {list [$::NomTextSeq xview] [$::NomTextSeq yview] [$::WTexteRegle xview]}]}
# alignement courant allongé, comme par Re-align
set Allonge {set ::LSOrdali [lmap s $::LSOrdali {expr {$s eq "" ? "" : "$s[string repeat [expr {[string index $s 0] eq " " ? " " : "."}] 2000]"}}]; foreach n $::LNOrdali s $::LSOrdali {if {[string trim $n] ne ""} {set ::Sequences([string trim $n]) $s}}; VueEditee 1; InitWRegle; AfficheRegle; AfficheNomsEtSeqs}
if {[catch {
    Start ""
    set f [Ecrit $Tmp/court.tfa [Aligne 120 600]]
    Q {rename DemandeTitreEtDescDuMac DTDAncien; proc DemandeTitreEtDescDuMac {} {return {essai {} {} {}}}}
    foreach {choix nom} {0 "Overwrite it" 1 "Create a new one" 2 "Leave without saving"} {
	Ferme; Ouvre $f
	F "$nom : alignement allongé" $Allonge
	F "$nom : affichage à droite" $Fin
	Q "probe::answer tk_dialog $choix"
	F "$nom : retour à I1" {$::WOrdali(combomac) current 0; event generate $::WOrdali(combomac) <<ComboboxSelected>>; update}
	V "$nom : I1 affichée, 600 colonnes" {[Q {list [MacCourant] [string length [lindex $::LSOrdali 1]]}] eq {1 600}} [Q {list [MacCourant] [string length [lindex $::LSOrdali 1]]}]
	Vue $nom
	F "$nom : instance longue, puis I1" {$::WOrdali(combomac) current end; event generate $::WOrdali(combomac) <<ComboboxSelected>>; update}
	F "$nom : à droite" $Fin
	F "$nom : I1 encore" {$::WOrdali(combomac) current 0; event generate $::WOrdali(combomac) <<ComboboxSelected>>; update}
	Vue "$nom, seconde fois"
    }
    Ferme; Ouvre $f
    F "Reset : alignement allongé" "$Allonge; $Fin"
    F "Reset" {ActionInstance reset; update}
    V "Reset : 600 colonnes" {[Q {string length [lindex $::LSOrdali 1]}] == 600}
    Vue Reset
    F "fichier plus court : à droite" $Fin
    Ferme
    F "fichier plus court" "OuvrirFichierAlignementDansOrdali Unk [Ecrit $Tmp/petit.tfa [Aligne 3 20]]; update"
    Vue "fichier plus court"
    Stop
} m]} {V "déroulement du test (Ordalie arrêté ?)" 0 "$m"; catch Stop}
Fin
