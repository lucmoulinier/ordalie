# Fichiers limites : ouverture, sauvegarde dans chaque format et réouverture, fichiers fautifs, lecture seule,
# ajout de séquences depuis un fichier fautif. Voir commun_limites.tcl.
# Usage : tclsh8.6 test/limites/fichiers_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] commun_limites.tcl]
if {[catch {
    Start [Present s4]
    Partie 1 "ouverture : noms et séquences exacts" {
    foreach k {s1 s2 s3 s4 unecol dixcol identiques colgap vide30 adn arn inconnus noms virgule accents grand crlf bom lignevide minuscules chemin} {
	Ferme
	if {$k eq "arn"} {Q {probe::answer tk_dialog 1}}
	set r [Ouvre [Present $k]]
	if {[Err $r] || ! [Ouvert]} {V "$k : ouvert" 0 [Bref $r]; continue}
	if {$k eq "arn"} {V "arn : les U ne sont pas pris pour des sélénocystéines" {! [string match "*seleno*" [Dialogues $r]]} [Dialogues $r]}
	set m [Memoire]; set a [Attendus $Contenu($k)]
	set diff [lmap {n s} $m {na sa} $a {expr {$n eq $na && $s eq $sa ? [continue] : "$na -> $n"}}]
	if {$m ne $a} {set diff [lrange [lmap {n s} $m {na sa} $a {expr {$n eq $na && $s eq $sa ? [continue] : "$na [string range $sa 0 25] -> $n [string range $s 0 25]"}}] 0 1]}
	V "$k : noms et séquences" {$m eq $a} "$diff ; [Dialogues $r]"
	V "$k : état cohérent" {[Q ::P3::Invariants] eq ""} [Q ::P3::Invariants]
    }
    }
    Partie 2 "sauver et rouvrir" {
    foreach k {s1 s2 unecol adn inconnus vide30 colgap noms accents chemin} {
	if {$k eq "colgap"} {set a [Attendus $Contenu(colgap)]} else {set a [Attendus $Contenu($k)]}
	foreach f {TFA MSF ALN XML ORD} {
	    if {! [Donnees $k]} continue
	    # Z est écrit comme un gap dans ces formats : voulu
	    set a2 $a
	    if {$k eq "inconnus" && $f in {TFA ALN XML}} {set a2 [lmap x $a {expr {[string match {x[0-9]} $x] ? $x : [string map {Z .} $x]}}]}
	    set e [string tolower $f]
	    set s [file join [file dirname [Present $k]] "sauve $k.$e"]
	    file delete $s
	    set r [W::fire [list SauveLAlignement $f $s] 120000]
	    V "$k en $f : écrit" {! [Err $r] && [file exists $s] && [file size $s] > 0} [Bref $r]
	    if {! [file exists $s]} continue
	    Ferme
	    set r [Ouvre $s]
	    if {[Err $r] || ! [Ouvert]} {V "$k en $f : rouvert" 0 [Bref $r]; continue}
	    set m [Memoire]
	    set diff [lmap {n x} $m {na sa} $a2 {expr {$n eq $na && $x eq $sa ? [continue] : "$na [string range $sa 0 20] -> $n [string range $x 0 20]"}}]
	    V "$k en $f : relu à l'identique" {$m eq $a2} [lrange $diff 0 2]
	}
    }
    }
    Partie 3 "fichiers fautifs : message, pas d'alignement à moitié ouvert, et le suivant s'ouvre" {
    foreach k {vide blanc entetes sansnom avant doublons inegales texte fauxmsf fauxaln fauxxml xmlcoupe fauxord ordvide} {
	Ferme
	set r [Ouvre [Present $k]]
	V "$k : sans erreur Tcl" {! [Err $r]} [Bref $r]
	V "$k : message" {[Dialogues $r] ne "" || $k eq "inegales"} [expr {[Ouvert] ? "ouvert sans message : [Memoire]" : "rien n'est affiché"}]
	V "$k : pas d'attente restée ouverte" {! [Attente] && ! [Q {winfo exists .wroom}]}
	if {[Ouvert]} {V "$k : état cohérent" {[Q {catch ::P3::Invariants r; set r}] eq ""} [Q {catch ::P3::Invariants r; set r}]}
	# comme l'utilisateur : fichier suivant sans nettoyage, en fermant d'abord s'il le faut
	set r [Ouvre [Present s4]]
	if {[string match "*Close the current*" [Dialogues $r]]} {W::fire {FermeFichier nosave} 60000; set r [Ouvre [Present s4]]}
	V "$k : le fichier suivant s'ouvre" {! [Err $r] && [Ouvert] && [Memoire] eq [Attendus $Contenu(s4)]} [Bref $r]
    }
    # sans extension connue, et sans aucune ligne remplie (boucle sans fin dans DetecteTypeFichier)
    Ferme
    set r [Ouvre [Ecrit $Tmp/blanc.inconnu "\n\n  \n"]]
    V "blanc sans extension : sans erreur Tcl" {! [Err $r]} [Bref $r]
    V "blanc sans extension : pas d'attente restée ouverte" {! [Attente] && ! [Q {winfo exists .wroom}]}
    # noms accentués : affichés sans accent, gardés en mémoire, retrouvés par Search
    if {[Donnees accents]} {
	V "accents : affichés sans accent" {[lsearch -all -inline [Q {lmap n [$::NomNomSeq output all] {string trim $n}}] e?] eq {e1 e2 e3}} [Q {$::NomNomSeq output all}]
	V "accents : noms gardés" {[Q {lsearch -all -inline $::LNOrdali \u00e9*}] eq "\u00e91 \u00e92 \u00e93"} [Q {set ::LNOrdali}]
	set r [W::fire {set ::SearchNom "\u00e92"; ChercheNom} 20000]
	V "accents : Search du nom" {! [Err $r]} [Bref $r]
    }
    # illisible, absent, dossier
    set f [Ecrit $Tmp/illisible.tfa [Tfa $Contenu(s4)]]; file attributes $f -permissions 0000
    foreach {k x} [list illisible $f absent $Tmp/nexiste_pas.tfa dossier $Tmp/donnees] {
	Ferme
	set r [Ouvre $x TFA]
	V "$k : message sans erreur Tcl" {! [Err $r] && [Dialogues $r] ne ""} [Bref $r]
	V "$k : pas d'attente restée ouverte" {! [Attente] && ! [Q {winfo exists .wroom}]}
    }
    }
    Partie 4 "sauvegarde impossible : message, et l'alignement reste « non sauvé »" {
    file mkdir $Tmp/ro; file attributes $Tmp/ro -permissions 0555
    foreach f {TFA MSF ALN XML ORD} {
	if {! [Donnees s4]} continue
	Q {FichierModifie 1}
	set r [W::fire [list SauveLAlignement $f $Tmp/ro/x.[string tolower $f]] 60000]
	V "dossier en lecture seule, $f : message sans erreur Tcl" {! [Err $r] && [Dialogues $r] ne ""} [Bref $r]
	V "dossier en lecture seule, $f : pas annoncé comme écrit" {[dict get $r code] == 0 && [dict get $r result] ne "1" && [Q FichierModifie]} "retour [dict get $r result], modifié [Q FichierModifie]"
    }
    file attributes $Tmp/ro -permissions 0755
    }
    Partie 5 "Add sequences from file" {
    set n0 4
    foreach {k nb} {s1 1 doublons - sansnom - avant - vide - entetes - texte - crlf 0 bom - noms 11} {
	if {! [Donnees s4]} continue
	set src [Present $k]
	if {$k eq "s1"} {set src [Ecrit $Tmp/un.tfa ">nouvelle\nMKTAYIAKQRQISFVKSHFS\n"]}
	W::fire {AjouteSequenceOrPDB seqfile} 30000
	Q [list set ::TAddS(SeqFileIn) $src]; Q {set ::TAddS(Align) 0; set ::TAddS(CopySkip) 1; set ::TAddS(Position) end}
	set r [W::fire {.was.fbut.ok invoke} 120000]
	set n [expr {[llength [Memoire]]/2}]
	V "ajout de $k : sans erreur" {! [Err $r] && ! [Attente]} [Bref $r]
	if {$k eq "s1"} {set Contenu(s1) {nouvelle x}}
	set vides [lmap {x s} [Memoire] {expr {$x eq "" || $s eq "" ? "<$x>" : [continue]}}]
	V "ajout de $k : aucune séquence sans nom ou vide" {$vides eq ""} "[Memoire]"
	if {$nb eq "-"} {
	    V "ajout de $k : message" {[Dialogues $r] ne ""} "aucun message, $n séquences"
	} else {V "ajout de $k : $nb séquence(s) ajoutée(s)" {$n == $n0 + $nb} "$n ; absentes : [lmap {x y} $Contenu($k) {expr {$x in [Memoire] ? [continue] : $x}}] ; [Dialogues $r]"}
	V "ajout de $k : état cohérent" {[Q ::P3::Invariants] eq ""} [Q ::P3::Invariants]
    }
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
