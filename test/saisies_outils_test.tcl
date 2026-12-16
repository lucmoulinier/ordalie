# J13 : nombre et seuil de bootstrap. J14 : Edit Seq. information pour l'ADN et l'ARN, composition sous la bonne lettre.
# J15 : titre de conservation quelconque. J18 : motifs sans résidu.
# Usage : tclsh8.6 test/saisies_outils_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
proc Pc {s a} {set s [string map {. {}} $s]; format %.1f [expr {100.*[regexp -all $a $s]/[string length $s]}]}
if {[catch {
    Start [Present s8]
    Partie 1 "J13 : bootstrap" {
	foreach {n ok} {{} 0 abc 0 0 0 -5 0 1.5 0 010 0 99999 0 { 3 } 1 10 1} {
	    Donnees s8
	    Q {ChangeMode arbres; SelectionneToutesColonnes; set ::Defauts(TreeBoot) 1}
	    Q [list set ::Defauts(TreeNBoot) $n]
	    set r [W::fire CalculeUnArbre 60000]
	    set na [Q {expr {[info exists ::Abr(Liste)] ? [llength $::Abr(Liste)] : 0}}]
	    V "bootstrap <$n> : [expr {$ok ? {arbre} : {message, pas d'arbre}}]" {! [Err $r] && ! [Attente] && $na == $ok && ([Dialogues $r] eq "") == $ok} "[Bref $r] $na"
	}
	# dernier arbre : 10 réplicats ; le champ change ensuite
	set A [Q {lindex $::Abr(Liste) end}]
	Q {set ::Defauts(TreeNBoot) 1000}
	Q "set ::Abr($A,ThresBootPC) 50"
	F "seuil 50" "ChangeThresholdBoot $A"
	V "seuil 50 % de 10 réplicats : 5" {[Q "set ::Abr($A,ThresBoot)"] == 5} [Q "set ::Abr($A,ThresBoot)"]
	foreach v {abc {} 101 -1 08} {
	    Q [list set ::Abr($A,ThresBootPC) $v]
	    set r [W::fire "ChangeThresholdBoot $A" 10000]
	    V "seuil <$v> : message, seuil gardé" {! [Err $r] && [Dialogues $r] ne "" && [Q "list \$::Abr($A,ThresBootPC) \$::Abr($A,ThresBoot)"] eq "50 5.0"} "[Bref $r] [Q "list \$::Abr($A,ThresBootPC) \$::Abr($A,ThresBoot)"]"
	}
	# sans bootstrap, le champ ne gêne pas
	Q {set ::Defauts(TreeBoot) 0; set ::Defauts(TreeNBoot) ""}
	F "sans bootstrap, champ vide" CalculeUnArbre
	V "sans bootstrap, champ vide : arbre" {[Q {llength $::Abr(Liste)}] == 2}
	Q {set ::Defauts(TreeNBoot) 100}
    }
    Partie 2 "J14 : Edit Seq. information" {
	foreach {k lettres} {adn {A C G T} arn {A C G U}} {
	    Donnees $k
	    set r [F "$k : fenêtre" SequencesInformation]
	    V "$k : ouverte, sans message" {[Q {winfo exists .infoseq}] && [Dialogues $r] eq ""} [Dialogues $r]
	    foreach {n s} $Contenu($k) {
		Q [list set ::nseqCurr $n]; F "$k, $n" InfosDeLaSeq
		foreach a $lettres {V "$k, $n : % de $a" {[string trim [Q "set ::TEdit(compaa,$a)"]] == [Pc $s $a]} "[Q "set ::TEdit(compaa,$a)"] [Pc $s $a]"}
	    }
	    V "$k : total de l'alignement 100 %" {abs([Q {expr [join [lmap a {A C G T U N} {set ::TEdit(compAll,$a)}] +]}]-100) < 0.5}
	    V "$k : pas de pI, masse ni hydrophobicité de protéine" {[Q {list $::TEdit(pi) $::TEdit(molw) $::TEdit(hydro)}] eq {- - -}}
	    F "$k : Close" {CloseInfoSeq .infoseq}
	}
	Donnees s4
	F "protéine : fenêtre" SequencesInformation
	foreach {n s} [lrange $Contenu(s4) 0 1] {
	    set faux {}
	    foreach a {A C D E F G H I K L M N P Q R S T V W Y} {if {[string trim [Q "set ::TEdit(compaa,$a)"]] != [Pc $s $a]} {lappend faux $a}}
	    V "protéine : chaque pourcentage sous sa lettre" {$faux eq ""} $faux
	}
	V "protéine : classes d'acides aminés" {[Q {string trim $::TEdit(compaa,KRH)}] == [Pc [lindex $Contenu(s4) 1] {[KRH]}]}
	F "protéine : Close" {CloseInfoSeq .infoseq}
    }
    Partie 3 "J15 : titres de conservation" {
	set i 0
	foreach t [list "" "un titre" "un \x7bdeux" "\x7d" {a[b]$c "x} "fin\\" "virgule, point" {tmpCons-JSD_1}] {
	    Donnees s8
	    Q {ChangeMode conservation; update; set ::Cons(Method) JSD}
	    Q [list set ::Cons(Title) $t]
	    F "<$t> : Compute" LanceCalculConservation
	    Q {$::Cons(ComboSel) current end}
	    F "<$t> : choix dans Show" {ChangeConservation}
	    V "<$t> : titre rendu" {[Q {set ::Cons(Title)}] eq $t} [Q {set ::Cons(Title)}]
	    F "<$t> : Save" SauveConservation
	    set f [Q {lsearch -inline -glob $::ListeTypesDeFeatures Cons-*}]
	    V "<$t> : sauvée, Show à jour" {$f ne "" && [Q {lindex $::Cons(ListeCons) end}] eq [string trim "$f $t"]} "$f [Q {set ::Cons(ListeCons)}]"
	    F "<$t> : montre les scores" {set ::Cons(Show) 1; update; set ::Cons(Show) 0}
	    F "<$t> : Return" {ChangeMode ordali}
	    set s $Tmp/titre[incr i].ord
	    F "<$t> : ORD" "SauveLAlignement ORD $s"
	    Ferme; F "<$t> : ORD relu" "OuvrirFichierAlignementDansOrdali Unk $s"
	    V "<$t> : feature dans l'ORD" {$f in [Q {set ::ListeTypesDeFeatures}]}
	}
	# la dixième n'est pas prise pour la première
	Donnees s8
	Q {ChangeMode conservation; update; set ::Cons(Method) JSD; set ::Cons(Title) un; LanceCalculConservation; set ::Cons(Title) deux}
	F "deuxième conservation" {set ::Cons(Method) Shannon; LanceCalculConservation; SauveConservation}
	V "Save ne touche que la conservation choisie" {[Q {set ::Cons(ListeCons)}] eq {None {tmpCons-JSD_1 un} {Cons-Shannon deux}}} [Q {set ::Cons(ListeCons)}]
	Q {ChangeMode ordali}
    }
    Partie 4 "J18 : motifs" {
	Donnees s4
	Q {ChangeMode search; update}
	foreach {m ok} {< 0 > 0 <> 0 K{0} 0 K{0,2} 0 (K,R){0,3} 0 <K{0} 0 <M 1 K{1,2} 1 K{0,1}Q 1 X 1 ~K 1} {
	    set r [W::fire "set ::Chrc(NbrOccus) {}; set ::Chrc(Motif) {$m}; ChercheMotif" 20000]
	    V "motif <$m> : [expr {$ok ? {trouvé} : {message}}]" {! [Err $r] && ([Dialogues $r] eq "") == $ok && [regexp {^[1-9]\d* found$} [Q {set ::Chrc(NbrOccus)}]] == $ok} "[Bref $r] [Q {set ::Chrc(NbrOccus)}]"
	}
	V "<M : une fois par séquence" {[Q {set ::Chrc(Motif) <M; ChercheMotif; set ::Chrc(NbrOccus)}] eq "4 found"} [Q {set ::Chrc(NbrOccus)}]
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
