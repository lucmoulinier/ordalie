# J7 : U d'un ARN pris pour une sélénocystéine, réponses Yes / No inversées.
# J9 : séquences sans nom, ou de même nom dans un fichier, perdues sans message.
# Usage : tclsh8.6 test/arn_noms_perdus_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] limites commun_limites.tcl]
set Base MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGD
proc Muet {n s} {expr {[dict exists [Memoire] $n] && [dict get [Memoire] $n] eq $s}}
proc OuvreTxt {k txt {rep ""}} {
    Ferme
    if {$rep ne ""} {Q [list probe::answer tk_dialog $rep]}
    set r [Ouvre [Ecrit $::Tmp/$k.tfa $txt]]
    V "$k : ouvert sans erreur" {! [Err $r] && [Ouvert]} [Bref $r]
    V "$k : état cohérent" {[Q ::P3::Invariants] eq ""} [Q ::P3::Invariants]
    return [Dialogues $r]
}
proc AjouteTxt {k txt {skip 1} {align 0}} {
    Donnees s4
    W::fire {AjouteSequenceOrPDB seqfile} 30000
    Q [list set ::TAddS(SeqFileIn) [Ecrit $::Tmp/$k.tfa $txt]]
    Q "set ::TAddS(Align) $align; set ::TAddS(CopySkip) $skip; set ::TAddS(Position) end"
    set r [W::fire {.was.fbut.ok invoke} 120000]
    V "$k : ajouté sans erreur" {! [Err $r] && ! [Attente]} [Bref $r]
    V "$k : état cohérent" {[Q ::P3::Invariants] eq ""} [Q ::P3::Invariants]
    return [Dialogues $r]
}
if {[catch {
    Start [Present s4]
    Partie 1 "J7 : ARN et sélénocystéines" {
	set arn1 ACGUACGUUAGCACGUACGUUAGC; set arn2 ACGUACGAUAGCACGUACGAUAGC
	set d [OuvreTxt arn ">r1\n$arn1\n>r2\n$arn2\n"]
	V "ARN : aucune question" {$d eq ""} $d
	V "ARN : séquences intactes" {[Memoire] eq [list r1 $arn1 r2 $arn2]} [Memoire]
	set d [OuvreTxt arnB ">r1\nACGUACGUUAGCACGUACGUUABC\n>r2\n$arn2\n"]
	V "ARN avec un B (base indéterminée) : pas d'acide aminé B signalé" {$d eq ""} $d
	# protéine avec sélénocystéine : 0 = Yes (remplacer), 1 = No (garder)
	set U [string replace $Base 10 10 U]; set C [string replace $Base 10 10 C]
	foreach {rep attendu mot} [list 0 $C Yes 1 $U No -1 $U croix] {
	    set d [OuvreTxt sec$rep ">p1\n$Base\n>p2\n$U\n" $rep]
	    V "$mot : question posée" {[string match "*seleno*" $d]} $d
	    V "$mot : séquence attendue" {[Memoire] eq [list p1 $Base p2 $attendu]} [Memoire]
	    V "$mot : même séquence à l'écran" {[string trimright [Q {lindex $::LSOrdali [lsearch -exact $::LNOrdali p2]}] .] eq $attendu}
	    V "$mot : poids moléculaire [expr {$rep == 0 ? {calculé} : {non calculé}}]" {([Q {set ::TDesMolW(p2)}] > 0) == ($rep == 0)} [Q {set ::TDesMolW(p2)}]
	}
	# remplacée, la séquence peut avoir d'autres résidus inconnus
	set d [OuvreTxt secJ ">p1\n$Base\n>p2\n[string replace $U 5 5 J]\n" 0]
	V "U et J : J reste signalé" {[string match "*J amino*" $d]} $d
	# alignement mixte : seule la protéine change
	set d [OuvreTxt mixte ">p2\n$U\n>r1\n$arn1\n>p1\n$Base\n" 0]
	V "mixte : l'ARN garde ses U" {[Muet r1 $arn1] && [Muet p2 $C]} [Memoire]
    }
    Partie 2 "J9 : ouverture" {
	set d [OuvreTxt sansnom ">\n$Base\n>b\n$Base\n>Unnamed_1\n$Base\n>  \nMKTAYIAK\n>vide\n"]
	V "sans nom : toutes les séquences sont là" {[dict keys [Memoire]] eq {Unnamed_2 b Unnamed_1 Unnamed_3}} [Memoire]
	V "sans nom : message" {[string match "*no name*Unnamed_2, Unnamed_3*" $d]} $d
	V "nom sans séquence : message" {[string match "*no sequence*vide*" $d]} $d
	set f $Tmp/sansnom_sauve.ord
	W::fire [list SauveLAlignement ORD $f] 60000
	set m [Memoire]; Ferme; Ouvre $f
	V "sans nom : ORD relu à l'identique" {[Memoire] eq $m} [Memoire]
	# messages d'un fichier : pas pour le suivant
	set d [OuvreTxt propre ">a\n$Base\n>b\n$Base\n"]
	V "fichier suivant : aucun message" {$d eq ""} $d
    }
    Partie 3 "J9 : Add sequences from file" {
	set A MKTAYIAKQR; set B MKTWWWWKQR
	foreach align {0 1} {
	    if {$align} {set A $Base; set B [string replace $Base 10 14 WWWWW]}
	    set d [AjouteTxt memenom$align ">a\n$A\n>b\n$A\n>a\n$B\n" 1 $align]
	    set sg [lmap {n s} [Memoire] {if {$n ni {a b a__2}} continue; list $n [string map {. ""} $s]}]
	    V "même nom, align $align : les trois séquences" {$sg eq [list [list a $A] [list b $A] [list a__2 $B]]} $sg
	    V "même nom, align $align : message" {[string match "*a -> a__2*" $d]} $d
	}
	set A MKTAYIAKQR; set B MKTWWWWKQR
	set d [AjouteTxt pareil ">a\n$A\n>a\n$A\n"]
	V "deux fois la même : une seule, message" {[llength [dict keys [Memoire]]] == 5 && [string match "*only once*a*" $d]} "$d [Memoire]"
	set d [AjouteTxt copie ">a\n$A\n>a\n$B\n" 0]
	V "create a copy : chacune garde ses résidus" {[Muet a $A] && [Muet a__2 $B]} [Memoire]
	set d [AjouteTxt pris ">seq1\n$B\n"]
	V "nom de l'alignement, skip : rien d'ajouté" {[string match "*no sequences to be added*" $d] && [llength [Memoire]] == 8} "$d"
	set d [AjouteTxt sansnom2 ">\n$A\n>c\n$A\n>\n$B\n>d\n"]
	V "sans nom : ajoutées avec un nom" {[Muet Unnamed_1 $A] && [Muet Unnamed_2 $B] && [Muet c $A]} [Memoire]
	V "sans nom : message" {[string match "*without name*Unnamed_1 Unnamed_2*without sequence*" $d]} $d
	# second ajout : les noms donnés au premier sont pris
	W::fire {AjouteSequenceOrPDB seqfile} 30000
	Q [list set ::TAddS(SeqFileIn) [Ecrit $Tmp/encore.tfa ">\nMKKKKKKKQR\n"]]
	Q {set ::TAddS(Align) 0; set ::TAddS(CopySkip) 1; set ::TAddS(Position) end}
	W::fire {.was.fbut.ok invoke} 60000
	V "sans nom, second ajout : pas perdue" {[Muet Unnamed_3 MKKKKKKKQR]} [Memoire]
	set m [Memoire]; set f $Tmp/ajouts.ord
	set r [W::fire [list SauveLAlignement ORD $f] 60000]
	Ferme; Ouvre $f
	V "après les ajouts : ORD relu à l'identique" {[Memoire] eq $m} [Memoire]
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
