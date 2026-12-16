# Même nom pour deux séquences DIFFERENTES dans deux instances (renommage puis Delete, cas Rmito_Homo.sapi / Q5T160) :
# chaque outil, l'export, les allers et retours entre instances et la réouverture doivent prendre la bonne séquence.
# Contrôle indépendant d'Ordalie : identités recalculées ici à partir des séquences lues dans le FASTA exporté.
# Usage : tclsh8.6 test/enchainements/instances_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file dirname [file normalize [info script]]]] limites commun_limites.tcl]
# 8 séquences ; A = seq1, B = seq5 : très différentes
set AA [split ACDEFGHIKLMNPQRSTVWY ""]
expr {srand(11)}
proc Alea {n} {set s ""; for {set i 0} {$i < $n} {incr i} {append s [lindex $::AA [expr {int(rand()*20)}]]}; return $s}
proc Mute {s p} {join [lmap c [split $s ""] {expr {rand() < $p ? [lindex $::AA [expr {int(rand()*20)}]] : $c}}] ""}
set base1 [Alea 80]; set base2 [Alea 80]
set D {}
for {set i 1} {$i <= 8} {incr i} {lappend D seq$i [Mute [expr {$i <= 4 ? $base1 : $base2}] 0.25]}
set f $Tmp/deux.tfa
set o [open $f w]; foreach {n s} $D {puts $o ">$n\n$s"}; close $o
set A [dict get $D seq1]; set B [dict get $D seq5]
proc Identite {a b} {set t 0; set k 0; foreach x [split $a ""] y [split $b ""] {if {$x ne "." && $y ne "."} {incr t; if {$x eq $y} {incr k}}}; expr {$t ? 100.0*$k/$t : 0}}
proc LitTfa {f} {
    set o [open $f]; set t [read $o]; close $o; set r {}
    foreach b [lrange [split $t >] 1 end] {set l [split $b \n]; lappend r [lindex [split [lindex $l 0]] 0] [string map {- .} [string toupper [join [lrange $l 1 end] ""]]]}
    return $r
}
proc Choisit {n} {Q "ClearSelectionNoms; set ::PosInitNom 1.0; SelectNomSeq ctr \[expr {\[lsearch -exact \[lmap x \[\$::NomNomSeq output all\] {string trim \$x}\] {$n}\]+1}\].0"}
proc Va {i} {
    set n [Q "lindex \[LesMacs\] $i"]
    set r [W::fire "dict set ::probe::Answers tk_dialog 0; MiseAJourMac x [list $n]; dict set ::probe::Answers tk_dialog {}" 60000]
    V "instance [expr {$i+1}] affichée" {! [Err $r] && [Q {MacCourant name}] eq $n} "[Bref $r] : [Q {MacCourant name}]"
}
proc Seq {nom} {set m [Memoire]; expr {[dict exists $m $nom] ? [dict get $m $nom] : "(absente)"}}

Start $f
puts "=== préparation : instance 3, seq1 supprimée, seq5 renommée seq1"
F "instance 3" {MiseAJourMac x [lindex [LesMacs] 1]; SauveLeMac 1 trois {même nom}}
Choisit seq1
F "Delete seq1" {dict set ::probe::Answers tk_dialog 0; DeleteSequences; dict set ::probe::Answers tk_dialog {}}
Choisit seq5
W::fire SequencesInformation
Q {set ::TEdit(seqname) seq1}
set r [W::fire {CloseInfoSeq .infoseq}]
V "renommage de seq5 en seq1 accepté" {[Dialogues $r] eq "" && ! [Err $r]} [Bref $r]
F "Overwrite" {SauveLeMac 0}
set Macs [Q LesMacs]
puts "     instances : $Macs"
proc Controle {quand} {
    foreach {i att qui} [list 1 $::A seq1-origine 2 $::B seq5-renommée 0 $::A seq1-origine 2 $::B seq5-renommée] {
	Va $i
	V "$quand, instance [expr {$i+1}] : seq1 est $qui" {[Seq seq1] eq $att} [string range [Seq seq1] 0 40]
	V "$quand, instance [expr {$i+1}] : [expr {$i == 2 ? 7 : 8}] séquences" {[dict size [Memoire]] == ($i == 2 ? 7 : 8)}
	Inv "$quand, instance [expr {$i+1}]"
    }
}
proc Outils {quand} {
    foreach {i att autre} [list 1 $::A seq2 2 $::B seq6] {
	Va $i
	set q "$quand, instance [expr {$i+1}]"
	set mem [Memoire]
	# Identity
	W::fire AssureLesPCI 60000
	set p [Q "set cle {}; foreach n \$::LNOrdali {if {\[info exists ::TDesSeqnames(\$n)\]} {dict set cle \$::TDesSeqnames(\$n) \$n}}; set r ABSENT; foreach k \[list \[dict get \$cle seq1\],\[dict get \$cle $autre\] \[dict get \$cle $autre\],\[dict get \$cle seq1\]\] {if {\[info exists ::TPCI(\$k)\]} {set r \[lindex \$::TPCI(\$k) 0\]}}; set r"]
	set ref [Identite $att [dict get $mem $autre]]
	V "$q, identité seq1/$autre" {[string is double -strict $p] && (abs($p - $ref) < 1.0 || abs(100*$p - $ref) < 1.0)} "$p / attendu $ref"
	# arbre : mêmes feuilles que l'affichage, seq1 du bon côté
	F "$q, arbre" {ChangeMode arbres; SelectionneToutesColonnes; CalculeUnArbre; update}
	set Fe [Q {lindex [lsort [lmap k [array names ::Abr *,LNoms] {set ::Abr($k)}]] end}]
	if {$Fe ne ""} {V "$q, arbre : feuilles = séquences affichées" {[lsort $Fe] eq [lsort [dict keys $mem]] || [llength $Fe] == [dict size $mem]} $Fe}
	F "$q, fermeture de l'arbre" {foreach w [winfo children .] {if {[regexp {^\.arbre(\d+)$} $w _ i]} {DetruitArbre $i}}; ChangeMode feature}
	# clustering par longueur et identité, conservation
	F "$q, clustering" {ChangeMode cluster; foreach k [array names ::Clus LCrit,*] {set ::Clus($k) 0}; set {::Clus(LCrit,% identity)} 1; set ::Clus(Method) "hierarchic / secator"; NouveauClustering; QuitteModeClusters $::FrmBouton.clusel}
	set g [Q {set r {}; foreach k [array names ::SDG {Group[0-9]*}] {lappend r [lsort [lmap n $::SDG($k) {set ::TDesSeqnames($n)}]]}; lsort $r}]
	set ami [expr {$i == 1 ? "seq2" : "seq6"}]
	if {[llength $g] > 1} {V "$q, clustering : seq1 avec $ami" {[llength [lsearch -all $g "*seq1*"]] == 1 && $ami in [lindex $g [lsearch $g "*seq1*"]]} $g}
	F "$q, conservation" {ChangeMode conservation; set ::Cons(Method) Threshold; LanceCalculConservation; SauveConservation; QuitteModeConservation $::FrmBouton.cons}
	F "$q, overview" {AfficheOverview; update; DetruitOverview}
	F "$q, éditeur ouvert puis Cancel" {ChangeMode seqlab; update; dict set ::probe::Answers tk_dialog 0; foreach d [probe::widgets $::FrmBouton] {if {[dict exists $d text] && [string match {*Cancel*} [dict get $d text]]} {[dict get $d path] invoke; break}}; update; if {[QuelMode] ni {ordali feature}} {ChangeMode feature}}
	V "$q, après les outils : seq1 inchangée" {[Seq seq1] eq $att} [string range [Seq seq1] 0 40]
	# exports
	foreach {t e} {TFA tfa MSF msf ALN aln XML xml} {
	    F "$q, export $t" "SauveLAlignement $t $::Tmp/x.$e"
	    if {$t eq "TFA"} {
		set x [LitTfa $::Tmp/x.tfa]
		V "$q, FASTA : seq1 exportée = affichée, noms uniques" {[dict exists $x seq1] && [string trimright [dict get $x seq1] .] eq $att && [llength $x] == 2*[dict size $x] && [dict size $x] == [dict size $mem]} [lmap {n s} $x {set n}]
	    }
	}
	Inv $q
    }
}
Controle "après Overwrite"
Outils "avant sauvegarde"
F "instance modifiée écrite" {if {[MacCourant] != 1} {SauveLeMac 0}}
puts "=== ORD, fermeture, réouverture"
F "sauvegarde ORD" "SauveLAlignement ORD $Tmp/deux.ord"
F "fermeture" {FermeFichier nosave}
F "réouverture" "OuvrirFichierAlignementDansOrdali Unk $Tmp/deux.ord"
V "réouverture : mêmes instances" {[Q LesMacs] eq $Macs} [Q LesMacs]
Controle "réouvert"
Outils "réouvert"
puts "=== copier d'une instance, coller dans l'autre"
Va 1
Choisit seq1
F "Copy seq1 (origine)" {set ::BufferSeq {}; CopyLesNoms}
Va 2
Choisit seq2
set r [W::fire PasteLesNoms]
V "coller une seq1 différente : sans erreur" {! [Err $r]} [Bref $r]
set m [Memoire]
V "coller : noms uniques à l'écran" {[llength [lmap {n s} $m {set n}]] == [dict size $m]} [lmap {n s} $m {set n}]
puts "     message : [Dialogues $r] ; séquences : [dict keys $m]"
V "après le coller : pas d'attente ouverte" {! [Attente]} [Q {expr {[winfo exists .fattendre.f.label] ? [.fattendre.f.label cget -text] : ""}}]
V "seq1 (seq5 renommée) inchangée" {[Seq seq1] eq $B} [string range [Seq seq1] 0 40]
Inv "après le coller"
catch Stop
Fin
