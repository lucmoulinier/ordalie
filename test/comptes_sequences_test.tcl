# 2026-12-17, vitesse d'ouverture et de changement d'instance : les calculs par séquence (composition, longueurs,
# résidus bizarres, type) viennent d'un seul comptage des lettres. Ils doivent être ceux d'un comptage direct,
# avec et sans la commande C (Ccode_CompteResidus). Aussi : identités (Ccode_Pairwise), journal écrit une seule
# fois à l'ouverture d'un ORD, ORD ancien (index avec les séquences) allégé à l'enregistrement, ORD coupé refusé.
# Usage : tclsh8.6 test/comptes_sequences_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
expr {srand(11)}
proc Hasard {al n} {set s ""; for {set i 0} {$i < $n} {incr i} {append s [string index $al [expr {int(rand()*[string length $al])}]]}; return $s}
set Prot ACDEFGHIKLMNPQRSTVWY....
set Fasta ""; set i 0
foreach al [list $Prot $Prot $Prot ${Prot}B ${Prot}Z ${Prot}X ${Prot}BZX $Prot $Prot AC..] {append Fasta ">seq[incr i]\n[Hasard $al 330]\n"}

# longueurs, composition et drapeau de chaque séquence, recalculés lettre par lettre dans Ordalie
set Verif {apply {{} {
    set faux {}
    foreach n $::LNOrdali s $::LSOrdali {
	set n [string trim $n]
	if {$n eq ""} {continue}
	set l 0; set biz 0; array unset c
	foreach x [split $s ""] {
	    if {$x in {. - ~ " "}} {continue}
	    incr l
	    if {$x in {B Z X}} {set biz 1}
	    incr c($x)
	}
	if {$::TDesLength($n) != $l} {lappend faux "$n longueur $::TDesLength($n) $l"}
	if {$::Warn($n) != $biz} {lappend faux "$n drapeau $::Warn($n) $biz"}
	if {! $biz} {
	    if {[llength $::TDesCompos($n,aa)] != 20} {lappend faux "$n composition $::TDesCompos($n,aa)"}
	    foreach aa {A C D E F G H I K L M N P Q R S T V W Y} v $::TDesCompos($n,aa) {
		set att [expr {[info exists c($aa)] ? 100.0*$c($aa)/$l : 0.0}]
		if {abs($v-$att) > 1e-9} {lappend faux "$n $aa $v $att"}
	    }
	}
    }
    set faux
}}}
set Identites {apply {{} {
    CalculeLesPCIDuMac
    set faux {}; set Ln {}
    foreach n $::LNOrdali {if {[string trim $n] ne ""} {lappend Ln [string trim $n]}}
    foreach a $Ln {foreach b $Ln {
	if {$a eq $b} {continue}
	set nid 0
	foreach x [split $::Sequences($a) ""] y [split $::Sequences($b) ""] {if {$x eq $y && $x ne "."} {incr nid}}
	set att [expr {double($nid)/min($::TDesLength($a),$::TDesLength($b))}]
	if {abs([lindex $::TDesPCI($a,$b) 0]-$att) > 1e-9} {lappend faux "$a $b $::TDesPCI($a,$b) $att"}
    }}
    set faux
}}}
set Journal {lmap m {"Global information on proteins" "AminoAcid Composition" "General Information"} {regexp -all $m $::TexteDuLog}}
set Index {$::db onecolumn {select sql from sqlite_master where name='idx_seqali'}}
if {[catch {
    Start ""
    set f [Ecrit $Tmp/comptes.tfa $Fasta]
    foreach {cas prep} {
	"commande C" {set ::sansC 0}
	"sans la commande C" {if {[info commands Ccode_CompteResidus] ne ""} {rename Ccode_CompteResidus CcrAncien}}
    } {
	Q $prep
	Ouvre $f
	set r [Q $Verif]; V "$cas : longueurs, compositions, drapeaux" {$r eq ""} [string range $r 0 300]
	set r [Q $Identites]; V "$cas : identités" {$r eq ""} [string range $r 0 300]
	V "$cas : journal écrit une fois" {[Q $Journal] eq {1 1 1}} [Q $Journal]
	Ferme
    }
    Q {if {[info commands CcrAncien] ne ""} {rename CcrAncien Ccode_CompteResidus}}

    # ORD : index sans les séquences, journal, ancien index remplacé
    Ouvre $f
    F "ancien index" {$::db eval {drop index idx_seqali}; $::db eval {create index idx_seqali on seqali (pk_seqali, pk_seqinfo, seqname, seq)}}
    set s0 [Q {set ::LSOrdali}]
    F "enregistrement" "SauveLAlignement ORD $Tmp/comptes.ord; update"
    V "index allégé à l'enregistrement" {[regexp {seqname\s*\)} [Q $Index]]} [Q $Index]
    Ferme
    Ouvre $Tmp/comptes.ord
    V "ORD : mêmes séquences" {[Q {set ::LSOrdali}] eq $s0} ""
    V "ORD : journal écrit une fois" {[Q $Journal] eq {1 1 1}} [Q $Journal]
    set r [Q $Verif]; V "ORD : longueurs, compositions, drapeaux" {$r eq ""} [string range $r 0 300]
    Ferme

    # ORD coupé : refusé, quel que soit l'endroit
    set h [open $Tmp/comptes.ord rb]; set d [read $h]; close $h
    set lg [string length $d]
    foreach {nom fin} [list moitie [expr {$lg/2}] fin [expr {$lg-6}] dernier [expr {$lg-2}]] {
	set h [open $Tmp/coupe_$nom.ord wb]; puts -nonewline $h [string range $d 0 $fin]; close $h
	set r [Ouvre $Tmp/coupe_$nom.ord]
	V "ORD coupé ($nom) refusé" {! [Ouvert] && [llength [Dialogues $r]]} [Bref $r]
	Ferme
    }
    Ouvre $Tmp/comptes.ord
    V "puis ORD entier ouvert" {[Q {set ::LSOrdali}] eq $s0} ""
    Stop
} m]} {V "déroulement du test (Ordalie arrêté ?)" 0 "$m"; catch Stop}
Fin
