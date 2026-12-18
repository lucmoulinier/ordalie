# 2026-12-18, ouverture d'un ORD enregistré avec des vues d'ensemble (overviews) ouvertes (nepo.ord : 24 s -> 5 s) :
# - les vues des autres instances sont dessinées depuis la base, sans afficher ces instances : mêmes images, textes,
#   annotations et réglages que les vues d'origine ; instance qui a un arbre, ou une conservation sans ses features :
#   affichée comme avant ;
# - l'instance courante n'est lue qu'une fois, et l'état est celui d'une relecture complète (Reset) ;
# - les scores des groupes ne sont plus classés (Tclcluspack) quand les features sont dans le fichier ;
# - séquence renommée à l'ouverture (structure PDB absente) : les noms restent ceux de la base.
# Usage : tclsh8.6 test/vues_ouverture_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] phase3 commun.tcl]
proc Q {s} {W::ask $s}

# compteurs d'appels et relevé des vues, dans Ordalie
proc Outils {} {
    Q {
	foreach p {CreeVue Tclcluspack MiseAJourMac} {
	    if {[info commands ::n_$p] eq ""} {
		rename ::$p ::n_$p
		proc ::$p {args} "incr ::Nb($p); uplevel 1 \[linsert \$args 0 ::n_$p\]"
	    }
	}
	proc ::Zero {} {array set ::Nb {CreeVue 0 Tclcluspack 0 MiseAJourMac 0}}
	Zero
	# vue : réglages, éléments du canvas (sans la région, qui dépend de la fenêtre), contenu des images
	proc ::Vue {id} {
	    set r {}
	    foreach k {Mac Feat FeatAff ShowRegion ShowAnno ScaleTot Width Height WidthOri HeightOri ScaOriX ScaOriY LNoms LGroupes LFeat} {lappend r $k $::Ovw(O$id,$k)}
	    array set G $::Ovw(O$id,LSeqGroupes)
	    lappend r Groupes [lmap g [lsort [array names G]] {list $g $G($g)}]
	    set c $::Ovw(O$id,w)
	    lappend r taille [$c cget -width]x[$c cget -height]
	    set n 0
	    foreach i [$c find all] {
		if {[$c type $i] eq "image"} {
		    set im [$c itemcget $i -image]
		    lappend r "image [$c gettags $i]" "[image width $im]x[image height $im] [zlib crc32 [$im data -format png]]"
		} elseif {"AnnoOvw" in [$c gettags $i]} {
		    lappend r "annotation [incr n]" "[$c gettags $i] [$c coords $i] [$c itemcget $i -fill]"
		} else {
		    lappend r "état [$c gettags $i]" [$c itemcget $i -state]
		}
	    }
	    set r
	}
	proc ::Vues {} {set r {}; foreach id $::Ovw(Liste) {lappend r [list [lindex [::Vue $id] 1] $::Ovw(O$id,FeatAff) $::Ovw(O$id,ScaleTot)] [::Vue $id]}; set r}
	proc ::Memoire {} {
	    set r {}
	    foreach t {LNOrdali LSOrdali LNDG ListeTypesDeFeatures ListePDB NombreDeSequences LongueurTotale ZoneClusterisation AnnoMac ListeDesMacs} {lappend r $t [expr {[info exists ::$t] ? [set ::$t] : "absent"}]}
	    foreach t {Sequences SDG TabSF ScoreMeth GroupeDeLaSequence TDesLength TDesCompos TDesMolW TDespI TDesSeqnames TDesAccess Warn} {
		lappend r $t [zlib crc32 [encoding convertto utf-8 [lmap k [lsort [array names ::$t]] {list $k [set ::${t}($k)]}]]]
	    }
	    set r
	}
    }
}
proc Ouvre {tag f} {
    Q Zero
    return [F "$tag : ouverture" [list OuvrirFichierAlignementDansOrdali Unk $f] 200000]
}
proc Ferme {} {F "fermeture" {FermeFichier nosave} 60000}
proc MemeVues {tag av ap} {
    V "$tag : mêmes vues" {[lsort [dict keys $av]] eq [lsort [dict keys $ap]]} "[dict keys $av] / [dict keys $ap]"
    dict for {k v} $av {if {[dict exists $ap $k]} {Same "$tag, vue $k" $v [dict get $ap $k]}}
}
proc Nb {p} {Q "set ::Nb($p)"}

if {[catch {
    Start ""
    Outils
    puts "\n--- image des features"
    set r [Q {
	expr {srand(5)}
	set faux {}
	set rgb {}
	for {set i 0} {$i < 300} {incr i} {lappend rgb [format #%02x%02x%02x [expr {$i%256}] [expr {$i/2}] 77]}
	foreach {cas nc} {"sans recouvrement" 5 "avec recouvrements" 7 "300 couleurs" 300} {
	    set Lr {}
	    for {set y 0} {$y < 40} {incr y} {
		set l {}
		if {$y % 7} {
		    set d 0
		    for {set k 0} {$k < 20} {incr k} {
			set d [expr {$cas eq "sans recouvrement" ? $d+int(rand()*9) : int(rand()*150)}]
			set f [expr {$d+int(rand()*12)}]
			lappend l [lindex $rgb [expr {($k+$y*20)*37 % $nc}]] $d $f
			set d [expr {$f+1}]
		    }
		}
		lappend Lr $l
	    }
	    lappend Lr {} {}
	    set a [ImageDesPlages $Lr]
	    set b [image create photo]
	    set y 0
	    foreach l $Lr {foreach {c d f} $l {$b put $c -to $d $y [expr {$f+1}] [expr {$y+1}]}; incr y}
	    if {[image width $a] != [image width $b] || [image height $a] != [image height $b] || [$a data -format png] ne [$b data -format png]} {lappend faux $cas}
	    image delete $a $b
	}
	set a [ImageDesPlages {{} {} {}}]
	if {[image width $a] != 0} {lappend faux vide}
	set faux
    }]
    V "image des plages = rectangles dessinés un par un" {$r eq ""} $r

    puts "\n--- fichier avec arbres et vues"
    Ouvre "T_tutorial_maj" $Test/T_tutorial_maj.ord
    lassign [Q LesMacs] M1 M2 M3 M4 M5
    set cur [Q {MacCourant name}]
    foreach {m vues} [list $M2 {{FeatAff {PFAM-A Cons-T80} Feat automatic ShowAnno 1} {FeatAff STRUCT Feat STRUCT ShowRegion 0}} $M5 {{FeatAff {Cons-T80 PFAM-A STRUCT} Feat Cons-T80 ShowAnno 1}} $M4 {{FeatAff Cons-T80 Feat automatic}}] {
	F "instance $m" [list MiseAJourMac x $m]
	foreach d $vues {F "vue de $m" [list AfficheOverview $d]}
	if {$m eq $M2} {
	    Q {set l [lindex $::Ovw(Liste) end]; foreach s {plus plus moins} {ChangeEchelleOverview $l $s}}
	    # la taille d'une vue rouverte vient du zoom total, en une fois
	    Q {set n [lsearch -all -inline -not $::LNOrdali "*{ }*"]; set n [lmap x $::LNOrdali {if {[string trim $x] eq ""} continue; set x}]; set ::z [list [list [lindex $n 1] 100 260] [list [lindex $n 4] 10 60]]; $::db eval {insert into annotation values(NULL,2,'essai','cyan',$::z)}}
	}
    }
    set f1 $Tmp/arbres.ord
    F "sauvegarde" [list SauveLAlignement ORD $f1]
    Ferme
    # référence : le même fichier ouvert, puis chaque vue redessinée avec son instance affichée
    proc Reference {f} {
	Ouvre "référence" $f
	set cur [Q {MacCourant name}]
	set L [Q {lmap id $::Ovw(Liste) {set d {}; foreach k {Feat FeatAff ShowRegion ShowAnno ScaleTot} {lappend d $k $::Ovw(O$id,$k)}; list $::Ovw(O$id,Mac) $d}}]
	Q {DetruitOverview}
	foreach x $L {
	    lassign $x m d
	    if {[Q MacCourant] != $m} {F "référence : instance $m" [list MiseAJourMac x [Q "lindex \[NomDeMac $m\] 0"]]}
	    F "référence : vue" [list AfficheOverview $d]
	}
	set r [Q Vues]
	Ferme
	return $r
    }
    set ref [Reference $f1]
    Ouvre "avec arbres" $f1
    V "avec arbres : instance courante" {[Q {MacCourant name}] eq $M4}
    MemeVues "avec arbres" $ref [Q Vues]
    V "avec arbres : arbres rouverts" {[Q {llength $::Abr(Liste)}] > 0}

    puts "\n--- sans arbre : vues dessinées depuis la base"
    F "arbres fermés" {foreach a $::Abr(Liste) {DetruitArbre $a}}
    F "instance $M1" [list MiseAJourMac x $M1]
    F "vue de $M1" {AfficheOverview {FeatAff PFAM-A Feat automatic}}
    F "instance $M3" [list MiseAJourMac x $M3]
    set f2 $Tmp/vues.ord
    F "sauvegarde" [list SauveLAlignement ORD $f2]
    Ferme
    set ref [Reference $f2]
    set r [Ouvre "sans arbre" $f2]
    V "sans arbre : aucun message" {[Dialogues $r] eq ""} [Dialogues $r]
    V "sans arbre : instance courante lue une fois, aucune autre affichée" {[Nb CreeVue] == 1 && [Nb MiseAJourMac] == 1} "CreeVue [Nb CreeVue], MiseAJourMac [Nb MiseAJourMac]"
    V "sans arbre : seul le classement global des scores" {[Nb Tclcluspack] <= 2} [Nb Tclcluspack]
    MemeVues "sans arbre" $ref [Q Vues]
    set av [Q Memoire]
    F "relecture" {MiseAJourMac reset}
    Same "état à l'ouverture = état relu" $av [Q Memoire]
    Inv "sans arbre"
    # passage sur une instance qui a une vue : la vue n'est pas redessinée, et marche
    Q Zero
    F "instance $M5" [list MiseAJourMac x $M5]
    V "changement : seul le classement global des scores" {[Nb Tclcluspack] <= 2} [Nb Tclcluspack]
    set id [Q {lindex [lsearch -all -inline -exact [lmap i $::Ovw(Liste) {list $i [set ::Ovw(O$i,Mac)]}] [lindex [lsearch -inline -index 1 [lmap i $::Ovw(Liste) {list $i [set ::Ovw(O$i,Mac)]}] 5]]] 0 0}]
    V "vue de $M5 inchangée après passage sur $M5" {[Q "Vue $id"] eq [Q {set r {}; foreach {k v} [Vues] {if {[lindex $k 0] == 5} {set r $v}}; set r}] && [Q "set ::Ovw(O$id,Mac)"] == 5}
    F "clic sur la vue de $M5" "CentreOverview $id 300 40"
    V "clic : alignement déplacé" {[Q {lindex [$::NomTextSeq xview] 0}] > 0}
    Ferme

    puts "\n--- conservation sans ses features : instance affichée comme avant"
    Ouvre "fichier" $f2
    Q {$::db eval {delete from ln_seqali_featali where pk_snap=2 and pk_featali in (select pk_featali from featali where ftype='Cons-T80')}}
    set f3 $Tmp/sans_cons.ord
    F "sauvegarde" [list SauveLAlignement ORD $f3]
    Ferme
    Ouvre "sans features" $f3
    V "sans features : Cons-T80 recalculée et dessinée" {[Q {set r 0; foreach i $::Ovw(Liste) {if {$::Ovw(O$i,Mac) == 2 && "Cons-T80" in $::Ovw(O$i,FeatAff) && [info exists ::Ovw(O$i,Cons-T80)]} {set r 1}}; set r}]}
    V "sans features : retour sur l'instance courante" {[Q {MacCourant name}] eq $M3}
    F "instance $M2" [list MiseAJourMac x $M2]
    V "instance $M2 : Cons-T80 présente" {"Cons-T80" in [Q {set ::ListeTypesDeFeatures}] && [Q {llength [array names ::TabSF *,Cons-T80]}] > 0}
    # instance courante dans ce cas : lue deux fois (les PDB ne sont connus qu'à la deuxième)
    F "sauvegarde" [list SauveLAlignement ORD $Tmp/sans_cons2.ord]
    Ferme
    Ouvre "courante sans features" $Tmp/sans_cons2.ord
    V "courante sans features : lue deux fois" {[Nb CreeVue] >= 2} [Nb CreeVue]
    set av [Q Memoire]
    F "relecture" {MiseAJourMac reset}
    Same "courante sans features : état = état relu" $av [Q Memoire]
    Ferme

    puts "\n--- séquence renommée à l'ouverture (structure absente)"
    Ouvre "fichier" $f2
    Q {set ::AncN [lindex [lmap x $::LNOrdali {if {[string trim $x] eq "" || $x in $::ListePDB} continue; set x}] 2]; $::db eval {update seqali set seqname='9ZZZ_A' where seqname=$::AncN}; $::db eval {update seqinfo set seqname='9ZZZ_A' where seqname=$::AncN}; LesDefauts DownloadPDB dont}
    F "sauvegarde" [list SauveLAlignement ORD $Tmp/pdb.ord]
    Ferme
    Ouvre "renommée" $Tmp/pdb.ord
    V "le nom est celui de la base" {[Q {list [expr {"9ZZZ_A" in $::LNOrdali}] [expr {"seq_9ZZZ_A" in $::LNOrdali}]}] eq {1 0}} [Q {lsearch -inline $::LNOrdali *9ZZZ*}]
    Inv "renommée"
    set av [Q Memoire]
    F "relecture" {MiseAJourMac reset}
    Same "renommée : état = état relu" $av [Q Memoire]
    Stop

    puts "\n--- fichier donné au démarrage"
    Start $f2
    MemeVues "démarrage" $ref [Outils; Q Vues]
    Stop
} m]} {
    V "script" 0 "$m $::errorInfo"
    catch Stop
}
Fin
