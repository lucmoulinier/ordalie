# Sequences > Add sequences in instance > from database : un access, deux access (virgule, minuscules),
# un doublon ; nombre de séquences, longueurs égales, MAFFT, sauvegarde. Réseau : UniProt.
# Serveur indisponible (surcharge, erreur) : ligne NONTESTE et code de sortie 3, jamais un succès.
# Usage : tclsh8.6 test/addseq_uniprot_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] phase3 commun.tcl]
proc Q {s} {W::ask $s}
proc Noms {} {Q {lmap x $::LNOrdali {if {[string trim $x] eq ""} continue; string trim $x}}}
# trois essais : UniProt refuse souvent une requête isolée
proc Ajoute {acc} {
    for {set i 0} {$i < 3} {incr i} {
	Q {AjouteSequenceOrPDB database}
	Q [list set ::TAddS(SeqIdIn) $acc]
	set r [W::fire {.was.fbut.ok invoke} 300000]
	V "$acc : sans erreur" {! [Err $r]} $r
	if {! [string match "*fetching UniProt*" [Dialogues $r]]} {return [Dialogues $r]}
	after 5000
    }
    puts "NONTESTE UniProt ne répond pas : [Dialogues $r]"
    Stop
    catch {file delete -force $::Tmp}
    exit 3
}
if {[catch {
    Start $Test/T_tutorial.ord
    set n0 [llength [Noms]]
    Ajoute A0A3S7X901
    V "un access : une séquence de plus" {[llength [Noms]] == $n0 + 1 && "A0A3S7X901" in [Noms]} [llength [Noms]]
    Ajoute "A0A836FPM5, a0a088s0i4"
    V "deux access, virgule et minuscules" {[llength [Noms]] == $n0 + 3 && "A0A836FPM5" in [Noms] && "A0A088S0I4" in [Noms]} [llength [Noms]]
    set d [Ajoute A0A3S7X901]
    V "doublon : message, rien d'ajouté" {[string match "*no sequences to be added*" $d] && [llength [Noms]] == $n0 + 3} $d
    foreach {a lg} {A0A3S7X901 788 A0A836FPM5 787 A0A088S0I4 789} {
	set l [Q "string length \[string map {. {}} \$::Sequences($a)\]"]
	V "$a : $lg résidus" {$l == $lg} $l
    }
    V "longueurs égales" {[llength [Q {lsort -unique [lmap x $::LSOrdali {if {[string trim $x] eq ""} continue; string length $x}]}]] == 1}
    Inv "après les ajouts"
    Stop
} m]} {
    V "script" 0 $m
    catch Stop
}
Fin
