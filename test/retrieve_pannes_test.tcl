# Sequences > Retrieve Sequences information quand les serveurs répondent mal (faux réseau, sans Internet).
# 250 séquences, donc deux lots de 200 et 50 : UniProt est demandé d'abord, l'EBI complète.
# « ERROR 12 » passager, réponses incomplètes, délai dépassé (TclCurl : erreur Tcl, message 28), lot sans réponse. Contrôles : jamais d'erreur Tcl, « Please wait »
# refermée, informations reçues gardées, message pour les autres, sauvegarde ORD et réouverture.
# Usage : tclsh8.6 test/retrieve_pannes_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] phase3 commun.tcl]
proc Q {s} {W::ask $s}
proc Acc {i} {format P%05d $i}
proc Etat {} {Q {list $::LNOrdali $::LSOrdali [VueEditee] [lsort [array get ::TDesOrganismes]]}}
proc NbOrga {o} {Q "llength \[lsearch -all -exact \[lmap {n v} \[array get ::TDesOrganismes\] {string trim \$v {. }}\] {$o}\]"}
# règle : script évalué avec quoi (ebi ou rest), k (numéro de la requête à ce serveur), L (identifiants) ; rend
# ok, moitie, vide, erreur12 ou un code curl
proc Regle {r orga} {
    Q "set ::RegleNet [list $r]; set ::OrgaNet [list $orga]; array unset ::NbNet; set ::NbNet(ebi) 0; set ::NbNet(rest) 0"
}
proc Retrieve {tag {option all}} {
    set id [Q [list probe::fire LaunchCheckInfosSeqs]]
    for {set i 0} {$i < 100 && ! [Q {winfo exists .wcheckinfos.fbut.bok}]} {incr i} {after 200}
    Q "set ::seqs2check $option; .wcheckinfos.fbut.bok invoke"
    set r [W::waitfor $id 120000]
    V "$tag : sans erreur Tcl" {! [Err $r]} [expr {[Err $r] ? [string range $r 0 400] : ""}]
    V "$tag : « Please wait » refermée" {! [Q {winfo exists .fattendre}]}
    Q {catch {destroy .sumchg}; catch {while {[winfo exists .fattendre]} FaireLaSuite}}
    return [Dialogues $r]
}

if {[catch {
    set o [open $Tmp/net.tfa w]
    for {set i 1} {$i <= 250} {incr i} {puts $o ">[Acc $i]\nMKTAYIAKQRQISFVKSHFSRQ"}
    close $o
    Start ""
    F "ouverture" [list OuvrirFichierAlignementDansOrdali Unk $Tmp/net.tfa] 120000
    Q {
	package require TclCurl
	catch {::curl::transfer}
	proc ::ConvertUniProt2UniProtAcc {L} {return $L}
	proc ::curl::transfer {args} {
	    upvar 1 [dict get $args -bodyvar] rep
	    if {[string match *ebi.ac.uk* [dict get $args -url]]} {
		set quoi ebi
		regexp {id=([^&]*)} [dict get $args -postfields] -> L
		set L [split [string map {%2C ,} $L] ,]
	    } else {
		set quoi rest
		regexp {accessions=([^&]*)$} [dict get $args -url] -> L
		set L [split $L ,]
	    }
	    set k [incr ::NbNet($quoi)]
	    set v [eval $::RegleNet]
	    switch $v {
		vide {set rep ""}
		erreur12 {set rep "ERROR 12 No entries found.\n"}
		ok - moitie {
		    if {$v eq "moitie"} {set L [lrange $L 0 [expr {([llength $L] - 1) / 2}]]}
		    set rep ""
		    foreach a $L {
			append rep "ID   ${a}_TEST               Reviewed;          22 AA.\nAC   $a;\nDE   RecName: Full=Protein $a;\nOS   $::OrgaNet.\nOC   Bacteria; Firmicutes.\nOX   NCBI_TaxID=1234;\nSQ   SEQUENCE   22 AA;  2600 MW;  0000000000000000 CRC64;\n     MKTAYIAKQR QISFVKSHFS RQ\n//\n"
		    }
		}
		default {error $v}
	    }
	    return 0
	}
    }

    puts "=== tout va bien"
    Regle {expr {"ok"}} Normal
    set d [Retrieve normal]
    V "normal : les 250 séquences, par UniProt seul" {[NbOrga Normal] == 250 && [Q {set ::NbNet(ebi)}] == 0} "[NbOrga Normal] ; [Q {array get ::NbNet}] ; $d"

    puts "=== UniProt muet (délai dépassé), « No entries found » passager de l'EBI"
    Regle {expr {$quoi eq "rest" ? 28 : $k == 2 ? "erreur12" : "ok"}} Passager
    set d [Retrieve passager]
    V "passager : les 250 séquences" {[NbOrga Passager] == 250} "[NbOrga Passager] ; $d"

    puts "=== UniProt incomplet (numéros anciens), l'EBI complète"
    Regle {expr {$quoi eq "rest" ? "moitie" : "ok"}} Complete
    set d [Retrieve complete]
    V "incomplet : les 250 séquences" {[NbOrga Complete] == 250} "[NbOrga Complete] ; $d"

    puts "=== les deux incomplets : l'EBI n'est redemandé que pour les manquantes"
    Regle {expr {"moitie"}} Demi
    set d [Retrieve demi]
    set n [NbOrga Demi]
    V "deux incomplets : reçues gardées, les autres annoncées" {$n > 200 && $n < 250 && [string match "*received for [expr {250 - $n}] of the 250*" $d]} "$n ; $d"

    puts "=== EBI muet, UniProt répond"
    Regle {expr {$quoi eq "ebi" ? 28 : "ok"}} Muet
    set d [Retrieve muet]
    V "EBI muet : les 250 séquences" {[NbOrga Muet] == 250} "[NbOrga Muet] ; $d"

    puts "=== le second lot n'a aucune réponse"
    Regle {expr {[llength $L] <= 50 ? "vide" : "ok"}} Partiel
    set d [Retrieve partiel]
    V "partiel : les 200 premières gardées" {[NbOrga Partiel] == 200 && [NbOrga Muet] == 50} "[NbOrga Partiel] [NbOrga Muet]"
    V "partiel : message" {[string match "*received for 50 of the 250*" $d]} $d
    F "partiel : sauvegarde ORD" [list SauveLAlignement ORD $Tmp/p.ord] 120000

    puts "=== aucun serveur"
    set e0 [Etat]
    foreach {tag regle} {délai {expr 28} refus {expr 7} erreur12 {set x erreur12} vide {set x vide}} {
	Regle $regle Rien
	set d [Retrieve "aucun serveur, $tag"]
	V "aucun serveur, $tag : message" {[string match "*No information found*" $d]} $d
	V "aucun serveur, $tag : rien ne change" {[Etat] eq $e0}
    }
    F "sauvegarde après les pannes" [list SauveLAlignement ORD $Tmp/q.ord] 120000
    F "réouverture" "FermeFichier nosave; OuvrirFichierAlignementDansOrdali Unk $Tmp/q.ord" 120000
    V "réouverture : informations gardées" {[NbOrga Partiel] == 200 && [NbOrga Muet] == 50}
    Inv "réouverture"
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
