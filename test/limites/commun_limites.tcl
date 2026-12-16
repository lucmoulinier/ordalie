# Base des tests de cas limites : une instance du banc, petits fichiers ouverts l'un après l'autre.
# Cas <étiquette> <script> <attendu> ?condition? : lance l'action dans l'instance et vérifie toujours
#   pas d'erreur Tcl, pas d'attente restée ouverte (Please Wait), état cohérent (invariants de phase3/sonde.tcl) ; puis
#   attendu = ok     : aucun message, condition vraie (évaluée dans l'instance)
#             refus  : un message, et l'alignement inchangé
#             libre  : message, ou condition vraie
# Après un échec l'instance est remise en état (fichier rouvert) pour que les cas suivants restent indépendants.
set Limites [file dirname [file normalize [info script]]]
source [file join [file dirname $Limites] phase3 commun.tcl]
source [file join $Limites genere.tcl]
set Fichiers [Genere $Tmp/donnees]
set Courant ""
proc Q {s} {W::ask $s}
proc Present {k} {dict get $::Fichiers $k}
proc Attente {} {Q {winfo exists .fattendre}}
proc Ouvert {} {Q {expr {[TypeAli] ne "pasdali"}}}
# noms et séquences en mémoire, sans séparateurs ; . pour les gaps, sans ceux de la fin
proc Memoire {} {Q {set r {}; if {! [info exists ::LNOrdali] || ! [array exists ::Sequences]} {set r {pas d'alignement}}; foreach n [expr {$r eq {} ? $::LNOrdali : {}}] {set n [string trim $n]; if {$n eq ""} continue; lappend r [expr {[info exists ::TDesSeqnames($n)] ? $::TDesSeqnames($n) : "$n - sans TDesSeqnames"}] [string toupper [string trimright [string map {- . { } .} $::Sequences($n)] .]]}; set r}}
proc Attendus {L} {concat {*}[lmap {n s} $L {list $n [string toupper [string trimright $s .]]}]}
# LIMITES_PARTIES="3 4" : seulement ces parties du test
proc Partie {n titre corps} {
    if {[info exists ::env(LIMITES_PARTIES)] && $n ni $::env(LIMITES_PARTIES)} return
    puts "\n--- $n. $titre"
    if {[catch {uplevel #0 $corps} m]} {V "partie $n" 0 "$m | [string map {\n { | }} $::errorInfo]"; catch Stop; Start [Present s4]}
}
proc Ferme {} {
    Q {catch {FaireLaSuite}; foreach w [winfo children .] {if {[winfo toplevel $w] eq $w && [winfo exists $w] && [winfo class $w] ne "Menu"} {catch {destroy $w}}}; catch {destroy .wroom}; set ::probe::Answers [dict create]}
    catch {W::fire {FermeFichier nosave} 60000}
    Q {catch {FaireLaSuite}}
}
proc Ouvre {f {type Unk}} {
    set ::Courant $f
    W::fire [list OuvrirFichierAlignementDansOrdali $type $f] 120000
}
# ouverture d'un fichier de données ; 1 si l'alignement est là
proc Donnees {k} {
    Ferme
    set r [Ouvre [Present $k]]
    set ok [expr {! [Err $r] && [Ouvert]}]
    if {! $ok} {V "ouverture de $k" 0 [Bref $r]}
    return $ok
}
proc Bref {r} {
    set t ""
    if {[dict get $r state] ne "done"} {append t "BLOQUE dans [lrange [dict get $r stack] end-3 end] ; "}
    if {[dict exists $r errorInfo]} {append t "[string range [string map {\n { | }} [dict get $r errorInfo]] 0 [expr {[info exists ::env(LONG)] ? 4000 : 260}]] ; "}
    if {[dict exists $r bgerrors]} {append t "erreur de fond [dict get $r bgerrors] ; "}
    append t "messages : [string range [Dialogues $r] 0 200]"
}
proc Etat1 {} {Q {if {[TypeAli] eq "pasdali"} {list ferme} else {list [set ::LNOrdali] [set ::LSOrdali] [lsort [array names ::TDesSeqnames]] [set ::ListeTypesDeFeatures] [LesMacs] [MacCourant]}}}
proc Cas {tag script attendu {cond 1} {ms 120000}} {
    set e0 [Etat1]
    if {[catch {W::fire $script $ms} r]} {
	V $tag 0 "ORDALIE S'EST ARRETE (liaison coupée) : $r"
	Relance
	return 0
    }
    set pb {}
    if {[Err $r]} {lappend pb [Bref $r]}
    if {[dict get $r state] ne "done"} {
	# action bloquée : instance neuve
	V $tag 0 [join $pb " ; "]
	Relance
	return 0
    }
    set d [Dialogues $r]
    if {[Attente]} {lappend pb "Please Wait restée ouverte"}
    if {$pb eq "" && [set inv [Q ::P3::Invariants]] ne ""} {lappend pb "invariants : $inv"}
    if {$pb eq ""} {
	if {$cond eq "1"} {set cond {expr 1}}; if {[catch {Q $cond} c]} {set c "erreur : $c"}
	switch $attendu {
	    ok    {if {$d ne ""} {lappend pb "message inattendu : $d"}; if {$c ne "1"} {lappend pb "condition fausse ($c)"}}
	    refus {if {$d eq ""} {lappend pb "aucun message"}; if {[Etat1] ne $e0} {lappend pb "état changé après le refus"}; if {$c ne "1"} {lappend pb "condition fausse ($c)"}}
	    libre {if {$d eq "" && $c ne "1"} {lappend pb "ni message ni résultat ($c)"}}
	}
    }
    V $tag [expr {$pb eq ""}] [join $pb " ; "]
    if {$pb ne ""} {Remet}
    return [expr {$pb eq ""}]
}
proc Remet {} {Relance}
# démarrage à vide puis ouverture : un message pendant l'ouverture au démarrage (résidus inconnus) est une vraie fenêtre,
# la sonde ne remplaçant les dialogues qu'une fois Ordalie démarré, et bloquerait le banc
proc Relance {} {catch Stop; Start ""; if {$::Courant ne ""} {Ouvre $::Courant}}
