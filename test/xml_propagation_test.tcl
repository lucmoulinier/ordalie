# J22 : features d'un XML avec target="all" ou "group". J6 : fichier impossible à écrire. J16 : nom d'objet 3D déjà pris,
# casse comprise. J19 : pas de défilement. J20 : marque UTF-8. J21 : groupes "ord".
# Usage : tclsh8.6 test/xml_propagation_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
proc Lire {f} {set o [open $f r]; set t [read $o]; close $o; return $t}
proc Item {csys cible type d f note} {return "<fitem coords=\"$csys\" target=\"$cible\"><ftype>$type</ftype><fstart>$d</fstart><fstop>$f</fstop><fcolor>red</fcolor><fscore>1.5</fscore><fnote>$note</fnote></fitem>"}
# {séquence début fin csys} des éléments d'un type, colonnes à partir de 0
proc Feats {t} {Q "set r {}; foreach n \$::LNOrdali {if {\[info exists ::TabSF(\$n,$t)\]} {foreach f \$::TabSF(\$n,$t) {DecortiqueUneFeature \$f d e c s o y; lappend r \[list \$n \$d \$e \$y\]}}}; lsort \$r"}
if {[catch {
    Start ""
    # a et b dans le groupe 1, c et d dans le groupe 2
    set x $Tmp/propage.xml
    set Seqs {a MKTAYIAKQRQISFVK a.. b MK..YIAKQRQISFVK b.. c ..TAYIAKQRQISFVK c.. d MKTAYIAKQRQISF.. d..}
    set src [Ecrit $Tmp/base.tfa ">a\nMKTAYIAKQRQISFVK\n>b\nMK..YIAKQRQISFVK\n>c\n..TAYIAKQRQISFVK\n>d\nMKTAYIAKQRQISF..\n"]
    Ouvre $src
    F "XML de départ" "SauveLAlignement XML $x"
    set t [Lire $x]
    set k 0
    set nv ""
    foreach bloc [split [string map {</sequence> \x01} $t] \x01] {
	if {[regexp {<seq-name>\s*(\w+)\s*</seq-name>} $bloc _ n]} {
	    set it [dict get [list \
		a "[Item global all Tous 5 8 g][Item local all Loc 3 6 l][Item local group Grp 5 7 gr]" \
		b [Item global all Tous 5 8 g] \
		c [Item global group Grp 10 12 c] \
		d [Item local seq Seule 2 4 fin]] $n]
	    regsub -all {<ftable>.*</ftable>|<ftable/>} $bloc "" bloc
	    regsub {</seq-info>} $bloc "<ftable>$it</ftable></seq-info>" bloc
	    set g [expr {$n in {a b} ? 1 : 2}]
	    if {! [regsub {<group>[^<]*</group>|<group/>} $bloc "<group>$g</group>" bloc]} {regsub {</seq-info>} $bloc "<group>$g</group></seq-info>" bloc}
	    incr k
	}
	append nv $bloc </sequence>
    }
    set nv [string range $nv 0 end-11]
    V "XML préparé" {$k == 4} $k
    Ecrit $x $nv
    Partie 1 "J22 : propagation" {
	foreach {nom f} [list XML $x "XML avec BOM" [Ecrit $Tmp/bom.xml "﻿$nv"]] {
	    Ferme
	    set r [F "$nom : ouverture" "OuvrirFichierAlignementDansOrdali Unk $f"]
	    V "$nom : pas de message" {[Dialogues $r] eq ""} [Dialogues $r]
	    set v [Feats Tous]; V "$nom : all, une fois par séquence" {$v eq {{a 4 7 global} {b 4 7 global} {c 4 7 global} {d 4 7 global}}} $v
	    # colonne 3 : un gap dans b, donc global
	    set v [Feats Loc]; V "$nom : all, local, mêmes colonnes" {$v eq {{a 2 5 local} {b 2 5 global} {c 2 5 local} {d 2 5 local}}} $v
	    set v [Feats Grp]; V "$nom : group" {$v eq {{a 4 6 local} {b 4 6 local} {c 9 11 global} {d 9 11 global}}} $v
	    set v [Feats Seule]; V "$nom : la dernière feature reste à sa séquence" {$v eq {{d 1 3 local}}} $v
	}
	set y $Tmp/relu.xml
	foreach t {Tous Loc Grp Seule} {set av($t) [Feats $t]}
	F "export" "SauveLAlignement XML $y"
	Ferme; F "réouverture" "OuvrirFichierAlignementDansOrdali Unk $y"
	foreach t {Tous Loc Grp Seule} {V "$t : inchangée après export et réouverture" {[Feats $t] eq $av($t)} [Feats $t]}
    }
    Partie 2 "J6 : fichier impossible à écrire" {
	Donnees s4
	file mkdir $Tmp/dossier.tfa
	set existant [Ecrit $Tmp/garde.ord "ancien"]; file attributes $existant -permissions 0444
	foreach {f fic} [list TFA $Tmp/dossier.tfa ORD $existant XML $Tmp/absent/x.xml MSF $Tmp/absent/x.msf] {
	    set r [F "$f" "SauveLAlignement $f $fic"]
	    V "$f : message et 0" {[Dialogues $r] ne "" && [dict get $r result] == 0} [Bref $r]
	}
	V "fichier protégé intact" {[Lire $existant] eq "ancien"}
	set r [F "ensuite, sauvegarde normale" "SauveLAlignement ORD $Tmp/bon.ord"]
	V "ensuite, sauvegarde normale : écrite" {[dict get $r result] == 1 && [file size $Tmp/bon.ord] > 1000}
    }
    Partie 3 "J21 : conservation globale avec -group ord" {
	Donnees s8
	Q {set ::Defauts(TypeDeGroupesACreer) ord}
	F "RunOrdali" {CreeLesPiliers; RunOrdali}
	Q {set ::Defauts(TypeDeGroupesACreer) User}
    }
    Partie 4 "J19 : pas de défilement relu" {
	set p $Tmp/prefs
	foreach {v att} {{} 1 abc 1 0 1 -3 1 1.5 1 1000 1 7 7} {
	    Ecrit $p [list OrdaliePrefs 1 DeltaYScroll $v]
	    set r [Q "set s \$::Defauts(DeltaYScroll); set ::Defauts(DeltaYScroll) 1; LitOrdalieDefauts $p; set r \$::Defauts(DeltaYScroll); set ::Defauts(DeltaYScroll) \$s; set r"]
	    V "préférences avec <$v> : $att" {$r eq $att} $r
	}
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
