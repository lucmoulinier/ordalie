# J12 : virgule, parenthèses, deux-points, point-virgule, apostrophe, crochets, ! dans un nom : identités, arbre
#       (bootstrap, fichier Newick, ORD), clustering, features, ajout de séquences.
# J10 : conservation sur de très petits alignements, ou toutes colonnes égales. J11 : arbre de 1 ou 2 séquences.
# Usage : tclsh8.6 test/petits_et_ponctuation_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
proc Ajoute {txt {pos cluster}} {
    W::fire {AjouteSequenceOrPDB seqfile} 30000
    Q [list set ::TAddS(SeqFileIn) [Ecrit $::Tmp/ajout.tfa $txt]]
    Q "set ::TAddS(Align) 1; set ::TAddS(CopySkip) 1; set ::TAddS(Position) $pos"
    return [W::fire {.was.fbut.ok invoke} 120000]
}
set Feuilles {lsort [$::Abr(Arbre,[lindex $::Abr(Liste) end]) leaves]}
if {[catch {
    set Noms {a,1 b,2 p(1) q(2 c:3 d;4 e'f 'g' h[1] i!j k^l simple m,n,o {x{y}}}
    set L {}; foreach n $Noms {_ s} [Famille [llength $Noms]] {lappend L $n $s}
    set Contenu(ponct) $L
    dict set Fichiers ponct [Ecrit $Tmp/donnees/ponct.tfa [Tfa $L]]
    Start [Present s4]
    Partie 1 "J12 : noms avec ponctuation" {
	Donnees ponct
	set Tries [lsort [dict keys [Memoire]]]
	V "ouverture : noms exacts" {$Tries eq [lsort $Noms]} $Tries
	# identités
	F "mode Identity" {ChangeMode donnepci; ComputeIdentity}
	set abs [Q {set r {}; foreach a $::LNOrdali {foreach b $::LNOrdali {if {[string trim $a] ne "" && [string trim $b] ne "" && ! [info exists ::TPCI($a,$b)]} {lappend r $a/$b}}}; set r}]
	V "toutes les paires" {$abs eq ""} $abs
	V "pas de clé en trop" {[Q {array size ::TPCI}] == [llength $Noms]**2} [Q {array size ::TPCI}]
	set c [Q {ClosestDistantPCISequenceFrom a,1}]
	V "plus proche et plus lointaine : des noms entiers" {[lindex $c 0] in $Noms && [lindex $c 3] in $Noms} $c
	F "Summary" {after 1500 {catch {.spci.bok invoke}}; SummaryPCI; ChangeMode ordali}
	F "table des distances" [list WriteDistanceTable $Tmp/dist.txt]
	V "table des distances : une ligne d'en-tête, tous les noms" {[lindex [split [exec head -1 $Tmp/dist.txt] \n] 0] == [llength $Noms]} [exec head -2 $Tmp/dist.txt]
	# arbre, avec bootstrap
	set r [F "arbre avec bootstrap" {ChangeMode arbres; SelectionneToutesColonnes; set ::Defauts(TypeGapTree) pairwise; set ::Defauts(TreeBoot) 1; set ::Defauts(TreeNBoot) 5; CalculeUnArbre}]
	V "feuilles : noms exacts" {[Q $Feuilles] eq $Tries} [Q $Feuilles]
	set A [Q {lindex $::Abr(Liste) end}]
	V "bootstrap : au moins un noeud compté" {[Q "expr \[join \[lmap n \[\$::Abr(Arbre,$A) nodes\] {expr {\$n ne {root} && \[\$::Abr(Arbre,$A) keyexists \$n nboot\] ? \[\$::Abr(Arbre,$A) get \$n nboot\] : 0}}\] +\]"] > 0}
	F "coloration des feuilles par clusters et par domaine" "PeintParClusters $A; PeintParPhylum $A"
	V "chaque feuille est retrouvée dans le dessin" {[Q "lmap n \[\$::Abr(Arbre,$A) leaves\] {expr {\[\$::Abr($A,PAD) find withtag feuille-\[TagNom \$n\]\] ne {} ? \[continue\] : \$n}}"] eq ""}
	foreach t {radial dendrogram} {
	    F "arbre $t" "set ::Defauts(TypeTree) $t; CalculeUnArbre; set ::Defauts(TypeTree) dendrogram"
	}
	# fichier Newick : écrit, relu par Ordalie
	F "écrit en Newick" [list EcritUnArbre $A $Tmp/arbre.ph]
	F "relu" [list LoadUnArbre $Tmp/arbre.ph 1]
	V "Newick : mêmes feuilles" {[Q $Feuilles] eq $Tries} [Q $Feuilles]
	Ecrit $Tmp/ext.ph "(('Homo sapiens':0.1,\n b_2:0.2)0.9:0.3,c:0.1,d':0.1);\n"
	set r [W::fire [list LoadUnArbre $Tmp/ext.ph 1] 30000]
	V "Newick avec une seule apostrophe : message" {! [Err $r] && [Dialogues $r] ne ""} [Bref $r]
	Ecrit $Tmp/ext.ph "(('Homo sapiens':0.1,\n b_2:0.2)0.9:0.3,c:0.1,d:0.1);\n"
	F "Newick d'un autre programme" [list LoadUnArbre $Tmp/ext.ph 1]
	V "Newick d'un autre programme : feuilles" {[Q $Feuilles] eq {Homo_sapiens b_2 c d}} [Q $Feuilles]
	# clustering par identité
	F "clustering par identité" {ChangeMode cluster; set ::NomSeqSel {}; SelectionneToutesColonnes; foreach x [array names ::Clus LCrit,*] {set ::Clus($x) 0}; set {::Clus(LCrit,% identity)} 1; set ::Clus(Method) {hierarchic / secator}; NouveauClustering; ChangeMode ordali}
	set g [Q {set L {}; foreach g $::LNDG {if {$g ni {GroupeToutLeMonde bidon grise}} {lappend L {*}$::SDG($g)}}; lsort $L}]
	V "clustering : chaque séquence dans un groupe" {$g eq $Tries} $g
	# features, gardées dans l'ORD et le XML
	Q {foreach n {a,1 m,n,o p(1)} {set ::TabSF($n,ESSAI) [list [list fstart 2 fstop 5 fcolor red fscore 1.0 fnote n fcsys global]]}; if {"ESSAI" ni $::ListeTypesDeFeatures} {lappend ::ListeTypesDeFeatures ESSAI}; VueEditee 1}
	F "instance avec la feature" {SauveLeMac 1 essai ""}
	foreach f {ORD XML} {
	    Ferme; Donnees ponct
	    Q {foreach n {a,1 m,n,o p(1)} {set ::TabSF($n,ESSAI) [list [list fstart 2 fstop 5 fcolor red fscore 1.0 fnote n fcsys global]]}; if {"ESSAI" ni $::ListeTypesDeFeatures} {lappend ::ListeTypesDeFeatures ESSAI}; VueEditee 1}
	    if {$f eq "ORD"} {Q {ChangeMode arbres; SelectionneToutesColonnes; set ::Defauts(TreeBoot) 0}; F "arbre gardé dans l'ORD" {CalculeUnArbre; ChangeMode ordali}}
	    set s $Tmp/ponct_sauve.[string tolower $f]
	    F "$f : écrit" [list SauveLAlignement $f $s]
	    Ferme; F "$f : relu" [list OuvrirFichierAlignementDansOrdali Unk $s]
	    V "$f : mêmes noms" {[lsort [dict keys [Memoire]]] eq $Tries} [dict keys [Memoire]]
	    V "$f : features des noms à virgule" {[Q {lsort [array names ::TabSF *,ESSAI]}] eq {a,1,ESSAI m,n,o,ESSAI p(1),ESSAI}} [Q {lsort [array names ::TabSF *ESSAI]}]
	    if {$f eq "ORD"} {V "ORD : feuilles de l'arbre" {[Q $Feuilles] eq $Tries} [Q $Feuilles]}
	}
	# ajout dans le groupe le plus proche, puis suppression
	lassign $L _ s1
	Donnees ponct
	set r [Ajoute ">z,9\n[string replace $s1 3 3 W]\n"]
	V "ajout d'un nom à virgule" {! [Err $r] && "z,9" in [dict keys [Memoire]]} [Bref $r]
	V "après l'ajout : état cohérent" {[Q ::P3::Invariants] eq ""} [Q ::P3::Invariants]
    }
    Partie 2 "J11 : arbre de 1 et 2 séquences" {
	foreach k {s1 s2} {
	    Donnees $k
	    set r [W::fire {ChangeMode arbres; SelectionneToutesColonnes; CalculeUnArbre} 60000]
	    V "$k : message, sans erreur" {! [Err $r] && [string match "*At least 3 sequences*" [Dialogues $r]]} [Bref $r]
	    V "$k : pas d'attente, pas d'arbre" {! [Attente] && [Q {expr {! [info exists ::Abr(Liste)] || $::Abr(Liste) eq ""}}]}
	}
	Donnees s3
	F "s3 : arbre" {ChangeMode arbres; SelectionneToutesColonnes; CalculeUnArbre}
	V "s3 : trois feuilles" {[llength [Q $Feuilles]] == 3}
    }
    Partie 3 "J10 : conservation" {
	foreach {k methodes attendu} {
	    identiques {Liu Shannon "Mean Distances" "Vector Norm"} libre
	    unecol {BILD Liu "Mean Distances" JSD Shannon "Vector Norm"} refus
	    inconnus {"Mean Distances" "Vector Norm" JSD} libre
	    s3 {JSD} refus
	    s8 {BILD Liu "Mean Distances" JSD Shannon "Vector Norm"} ok
	} {
	    foreach m $methodes {
		Donnees $k
		Q {ChangeMode conservation; update}
		set r [W::fire "set ::Cons(Method) {$m}; LanceCalculConservation" 60000]
		set n [Q {llength [lsearch -all -glob $::ListeTypesDeFeatures tmpCons-*]}]
		V "$k, $m : sans erreur ni attente" {! [Err $r] && ! [Attente]} [Bref $r]
		V "$k, $m : une feature, ou un message" {($n == 1) != ([Dialogues $r] ne "")} "$n feature, [Dialogues $r]"
		if {$attendu ne "libre"} {V "$k, $m : [expr {$attendu eq {ok} ? {calculée} : {refusée avec un message}}]" {($n == 1) == ($attendu eq "ok")} [Dialogues $r]}
		V "$k, $m : liste des conservations" {[Q {llength [lsearch -all -regexp $::Cons(ListeCons) tmpCons]}] == $n && [Q {lsearch -exact [lmap e $::Cons(ListeCons) {lindex $e 0}] {}}] == -1} [Q {set ::Cons(ListeCons)}]
		set r [W::fire {ChangeMode ordali} 30000]
		V "$k, $m : retour" {! [Err $r] && [Q QuelMode] eq "ordali" && [Q ::P3::Invariants] eq ""} "[Bref $r] [Q ::P3::Invariants]"
	    }
	}
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
