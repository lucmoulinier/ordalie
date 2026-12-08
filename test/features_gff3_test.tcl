# Test de l'import / export des features au format GFF3 (2026-12-08), et du format Ordalie (.feat)
# qui partage le même code (AjouteItemsDeFeatures, src/ordali_features.tcl) :
#  - export de toutes les features de D_maj.xml en .feat et en GFF3, puis réimport de chacun :
#    mêmes éléments (positions dans l'alignement, couleur, score, note) ;
#  - colonne 9 : color obligatoire et reconnue, csys local par défaut ou global, propagate all/group,
#    Note encodée (%3B ...), conflit all/group dans une feature (import annulé), lignes fautives écartées ;
#  - fenêtre d'export : le choix du format change l'extension du fichier.
# Usage : DISPLAY=... /home/moumou/tcl/bin/wish8.6 test/features_gff3_test.tcl
set Test [file dirname [file normalize [info script]]]
set ::env(ORDALIDIR) [file dirname $Test]
set argv [list [file join $Test D_maj.xml]]
fconfigure stdout -buffering line
proc bgerror {msg} {puts "BGERROR: $msg\n$::errorInfo"; incr ::Echecs}
set ::Echecs 0
set ::Tmp [file join [expr {[info exists ::env(TMPDIR)] ? $::env(TMPDIR) : "/tmp"}] gff3_[pid]]
file mkdir $::Tmp

proc V {tag ok {info ""}} {
    set ok [uplevel 1 [list expr $ok]]
    puts "[expr {$ok ? {OK  } : {FAIL}}] $tag [string range $info 0 400]"
    if {! $ok} {incr ::Echecs}
    return $ok
}
# éléments de toutes les features, sans le système de coordonnées
# (un élément local sur un gap est écrit en global) ; score vide = 0.0
proc TgEmpreinte {} {
    set d {}
    foreach k [lsort [array names ::TabSF]] {
	set L {}
	foreach ft $::TabSF($k) {
	    DecortiqueUneFeature $ft a b c r n cs
	    if {$r eq ""} {set r 0.0}
	    lappend L [list $a $b $c [expr {double($r)}] $n]
	}
	dict set d $k [lsort $L]
    }
    return $d
}
proc TgVide {} {
    array unset ::TabSF
    array set ::TabSF {}
    set ::ListeTypesDeFeatures {}
}
proc TgEcrit {nom contenu} {
    set f [file join $::Tmp $nom]
    set o [open $f w]; puts -nonewline $o $contenu; close $o
    return $f
}
# lit un fichier, renvoie les messages FaireLire
proc TgLit {f} {
    set ::Msgs {}
    ReadRawFeatureFile $f
    return $::Msgs
}
proc TgExporte {format fichier} {
    WindowWriteFeatureFile
    foreach f $::ListeTypesDeFeatures {set ::WFeat(LFeat,$f) 1}
    set ::WFeat(seqs) all
    set ::WFeat(format) $format
    set ::WFeat(file) $fichier
    WriteFeatureFile ok
}

proc Act {} {
    proc ::FaireLire {args} {lappend ::Msgs [join $args]}
    # pas de changement de mode à la lecture d'un fichier
    proc ::ChangeMode {args} {}
    set T "\t"

    puts "=== aller-retour"
    set Lft $::ListeTypesDeFeatures
    set ref [TgEmpreinte]
    V "D_maj.xml a des features" {[dict size $ref] > 0} "[llength $Lft] types, [dict size $ref] clés"
    foreach {fmt ext} {feat .feat gff3 .gff3} {
	set f [file join $::Tmp tout$ext]
	TgExporte $fmt $f
	set Ll [split [string trim [read [set c [open $f]]][close $c]] \n]
	if {$fmt eq "gff3"} {
	    V "$fmt : en-tête ##gff-version 3" {[lindex $Ll 0] eq "##gff-version 3"}
	    set n9 [llength [lmap l [lrange $Ll 1 end] {expr {[llength [split $l \t]] == 9 ? [continue] : $l}}]]
	    V "$fmt : 9 colonnes par ligne" {$n9 == 0} $n9
	    V "$fmt : color et csys sur chaque ligne" {[llength [lmap l [lrange $Ll 1 end] {expr {[regexp {\tcolor=[^;]+;csys=(local|global)} $l] ? [continue] : $l}}]] == 0}
	}
	TgVide
	set m [TgLit $f]
	V "$fmt : réimport sans message" {$m eq ""} [join $m " | "]
	set apres [TgEmpreinte]
	set nd 0
	dict for {k v} $ref {
	    if {! [dict exists $apres $k] || [dict get $apres $k] ne $v} {
		if {[incr nd] <= 3} {puts "   diff $k\n     avant [string range $v 0 200]\n     après [expr {[dict exists $apres $k] ? [string range [dict get $apres $k] 0 200] : {absent}}]"}
	    }
	}
	V "$fmt : mêmes éléments après réimport" {$nd == 0 && [dict size $apres] == [dict size $ref]} "$nd différences, [dict size $apres] clés"
	V "$fmt : mêmes types de features" {[lsort $::ListeTypesDeFeatures] eq [lsort $Lft]}
    }

    puts "=== colonne 9"
    lassign [lmap n $::LNOrdali {set n [string trim $n]; expr {$n eq "" ? [continue] : $n}}] s1 s2
    set seq1 [string map {. ""} $::Sequences($s1)]
    TgVide
    set f [TgEcrit a.gff3 "##gff-version 3\n# commentaire\n${s1}${T}src${T}G1${T}3${T}7${T}.${T}.${T}.${T}color=red;Note=a%3Bb%3Dc%2Cd%25\n${s1}${T}src${T}G1${T}10${T}20${T}1.5${T}+${T}.${T}ID=x;color=%230000FF;csys=GLOBAL;Name=y\n###\n##FASTA\n>x\nNONSENS\n"]
    set m [TgLit $f]
    V "lecture sans message" {$m eq ""} [join $m " | "]
    V "deux éléments dans G1" {[llength $::TabSF($s1,G1)] == 2}
    lassign $::TabSF($s1,G1) e1 e2
    DecortiqueUneFeature $e1 a b c r n cs
    V "csys local par défaut, positions 3-7 de la séquence" {$cs eq "local" && [string range $::Sequences($s1) $a $b] ne "" && [string map {. ""} [string range $::Sequences($s1) $a $b]] eq [string range $seq1 2 6]} "$a $b $cs"
    V "score . = 0.0, Note décodée" {$r == 0.0 && $n eq "a;b=c,d%"} "$r <$n>"
    DecortiqueUneFeature $e2 a b c r n cs
    V "csys=GLOBAL : colonnes 10-20, #0000FF, score 1.5, autres tags ignorés" {$cs eq "global" && $a == 9 && $b == 19 && $c eq "#0000FF" && $r == 1.5 && $n eq ""} "$a $b $c $r <$n> $cs"
    V "G1 ajouté aux types" {"G1" in $::ListeTypesDeFeatures}

    puts "=== erreurs (ligne écartée)"
    foreach {cas col9 attendu} {
	"color absente" "csys=local" "no color tag"
	"couleur inconnue" "color=pasunecouleur" "not a colour known"
	"csys inconnu" "color=red;csys=foo" "coordinate system"
	"propagate à deux valeurs" "color=red;propagate=all,group" "only one value"
	"propagate inconnu" "color=red;propagate=tous" "should be all or group"
	"tag répété" "color=red;color=blue" "more than once"
	"attribut sans =" "color=red;bizarre" "tag=value"
    } {
	TgVide
	set m [TgLit [TgEcrit e.gff3 "##gff-version 3\n${s1}${T}src${T}GE${T}3${T}7${T}.${T}.${T}.${T}$col9\n"]]
	V "$cas : message et rien d'ajouté" {[string first $attendu $m] != -1 && [array size ::TabSF] == 0} $m
    }
    foreach {cas ligne attendu} [list \
	"8 colonnes" "${s1}${T}src${T}GE${T}3${T}7${T}.${T}.${T}color=red" "9 columns" \
	"séquence inconnue" "PasDansAli${T}src${T}GE${T}3${T}7${T}.${T}.${T}.${T}color=red" "not present" \
	"hors séquence" "${s1}${T}src${T}GE${T}3${T}99999${T}.${T}.${T}.${T}color=red" "greater than" \
	"position nulle" "${s1}${T}src${T}GE${T}0${T}7${T}.${T}.${T}.${T}color=red" "zero or negative" \
	"score invalide" "${s1}${T}src${T}GE${T}3${T}7${T}abc${T}.${T}.${T}color=red" "real number" \
    ] {
	TgVide
	set m [TgLit [TgEcrit e.gff3 "##gff-version 3\n$ligne\n"]]
	V "$cas : message et rien d'ajouté" {[string first $attendu $m] != -1 && [array size ::TabSF] == 0} $m
    }
    TgVide
    set m [TgLit [TgEcrit e.gff3 "##gff-version 3\n${s1}${T}src${T}GE${T}3${T}7${T}.${T}.${T}.${T}color=red\nmauvaise ligne\n"]]
    V "une ligne fautive n'empêche pas les autres" {[llength $::TabSF($s1,GE)] == 1 && [string first "line 3" $m] != -1} $m

    puts "=== propagation"
    TgVide
    set m [TgLit [TgEcrit p.gff3 "##gff-version 3\n${s1}${T}src${T}PA${T}5${T}9${T}.${T}.${T}.${T}color=red;propagate=all\n${s1}${T}src${T}PA${T}12${T}14${T}.${T}.${T}.${T}color=red\n${s2}${T}src${T}PG${T}5${T}9${T}.${T}.${T}.${T}color=blue;propagate=group\n"]]
    V "lecture sans message" {$m eq ""} $m
    set nall [llength [array names ::TabSF *,PA]]
    V "propagate=all : toutes les séquences" {$nall == [llength $::SDG(GroupeToutLeMonde)]} "$nall / [llength $::SDG(GroupeToutLeMonde)]"
    V "ligne sans propagate non propagée" {[llength $::TabSF($s1,PA)] == 2 && [llength $::TabSF($s2,PA)] == 1}
    set g $::GroupeDeLaSequence($s2)
    set ng [llength [array names ::TabSF *,PG]]
    set hors [lmap k [array names ::TabSF *,PG] {set n [lindex [split $k ,] 0]; expr {$n in $::SDG($g) ? [continue] : $n}}]
    V "propagate=group : les séquences du groupe $g seulement" {$ng == [llength $::SDG($g)] && $hors eq ""} "$ng / [llength $::SDG($g)] $hors"

    TgVide
    set m [TgLit [TgEcrit c.gff3 "##gff-version 3\n${s1}${T}src${T}PC${T}5${T}9${T}.${T}.${T}.${T}color=red;propagate=all\n${s1}${T}src${T}PX${T}5${T}9${T}.${T}.${T}.${T}color=red;propagate=group\n${s2}${T}src${T}PC${T}5${T}9${T}.${T}.${T}.${T}color=red;propagate=group\n"]]
    V "all et group dans une feature : import annulé" {[string first "can't be used together" $m] != -1 && [array size ::TabSF] == 0 && $::ListeTypesDeFeatures eq ""} $m

    puts "=== format Ordalie : contrôle de la couleur"
    TgVide
    set m [TgLit [TgEcrit c.feat "FEATURE FO\n$s1;local;3;7;pasunecouleur;;x\n$s1;local;3;7;green;;y\n"]]
    V "couleur inconnue écartée, l'autre gardée" {[string first "not a colour known" $m] != -1 && [llength $::TabSF($s1,FO)] == 1} $m

    puts "=== format Ordalie : PROPAGATE s'applique à toutes les lignes qui suivent la déclaration"
    TgVide
    set m [TgLit [TgEcrit p.feat "FEATURE FP PROPAGATE all\n$s1;local;3;7;red;;a\n$s1;local;12;14;red;;b\n$s2;global;20;25;blue;;c\nFEATURE FN\n$s1;local;3;7;red;;d\n"]]
    V "lecture sans message" {$m eq ""} $m
    set nall [llength $::SDG(GroupeToutLeMonde)]
    set nok [llength [lmap k [array names ::TabSF *,FP] {expr {[llength $::TabSF($k)] == 3 ? 1 : [continue]}}]]
    V "les 3 lignes du bloc propagées dans toutes les séquences" {[llength [array names ::TabSF *,FP]] == $nall && $nok == $nall} "$nok / $nall"
    V "bloc suivant sans PROPAGATE non propagé" {[llength [array names ::TabSF *,FN]] == 1}

    puts "=== fenêtre d'export"
    set ::ListeTypesDeFeatures {G}
    catch {unset ::WFeat}
    WindowWriteFeatureFile
    set ::WFeat(file) /x/essai.feat
    .writefeat.f.fformat.gff3 invoke
    V "GFF3 : extension .gff3" {$::WFeat(file) eq "/x/essai.gff3"} $::WFeat(file)
    .writefeat.f.fformat.feat invoke
    V "Ordalie : extension .feat" {$::WFeat(file) eq "/x/essai.feat"} $::WFeat(file)
    destroy .writefeat

    file delete -force $::Tmp
    puts "BILAN : $::Echecs échec(s)"
    exit [expr {$::Echecs ? 1 : 0}]
}
proc H {args} {trace remove variable ::VariablesAuDepart write H; trace add execution LanceOrdali leave {apply {args {after 500 {if {[catch Act e]} {puts "ERREUR: $e\n$::errorInfo"; exit 2}}}}}}
trace add variable ::VariablesAuDepart write H
after 600000 {puts TIMEOUT; exit 2}
uplevel #0 [list source [file join $::env(ORDALIDIR) src ordali.tcl]]
