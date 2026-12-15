# Sélection de colonnes et sorties des modes (Return, Cancel, Dismiss), 2026-12-15.
#  - zone « all » du clustering (xml MACSIM), Select All, Clear, rafraîchissement : pas d'erreur, pas de doublon ;
#  - en quittant les arbres ou la superposition, la sélection est vidée ; les zones qui se chevauchent sont fusionnées ;
#  - Cancel / Dismiss de l'annotation, de l'éditeur de features et de l'éditeur : état identique à celui de l'entrée ;
#  - outil ouvert depuis un autre : le retour n'est jamais refusé (la fenêtre restait sans boutons).
# Usage : xvfb-run -a -s "-screen 0 1600x1000x24" wish8.6 test/modes_selection_test.tcl [fichier]   (défaut : D_maj.xml)
set Racine [file dirname [file dirname [file normalize [info script]]]]
if {[info exists env(ODIR)]} {set Racine $env(ODIR)}
set env(ORDALIDIR) $Racine
set Test [file dirname [file normalize [info script]]]
# copie : le fichier de test n'est jamais modifié
file mkdir [set Tmp [file join [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp"}] modes_[pid]]]
set src [expr {$argc ? [file normalize [lindex $argv 0]] : "$Test/D_maj.xml"}]
file copy -force $src $Tmp
set argv [list [file join $Tmp [file tail $src]]]
fconfigure stdout -buffering line
set Echecs 0; set NbV 0
proc V {t ok {info ""}} {incr ::NbV; if {$ok} {puts "OK   $t"} else {incr ::Echecs; puts "FAIL $t : [string range $info 0 300]"}}
proc bgerror {m} {V "erreur de fond" 0 $::errorInfo}
proc E {t s} {if {[catch {uplevel #0 $s} e]} {V $t 0 $::errorInfo}; update}
proc Boutons {w} {set r {}; foreach c [winfo children $w] {if {[winfo class $c] eq "Button"} {dict set r [string trim [$c cget -text]] $c}; set r [dict merge $r [Boutons $c]]}; return $r}
proc C {t} {
    set b [Boutons $::FrmBouton]
    if {! [dict exists $b $t]} {V "bouton $t en mode [QuelMode]" 0 [dict keys $b]; return}
    E "bouton $t ([QuelMode])" [list [dict get $b $t] invoke]
}
proc Clic {b x} {foreach e {Button ButtonRelease} {event generate $::NomTextSeq <$e-$b> -x $x -y 60}; update}
proc Sel {args} {set ::NomSeqSel [lmap y $args {format %s.0 $y}]}
proc Sortie {m} {dict get {arbres Return cluster Return conservation Return superpose Return donnepci Return search Return feateditor Cancel annotation Dismiss seqlab Cancel} $m}
proc Etat {} {
    set r {}
    foreach v {LNOrdali LSOrdali LNDG ListeTypesDeFeatures VueEditee FichierModifie CurrentMode PileModes ZoneClusterisation ZonePCI ZoneTree ZoneSelect NomSeqSel LongueurTotale ListePDB AnnoMac Sequences TabSF SDG GroupeDeLaSequence ScoreMeth TDesPCI TPCI TSFori LTFori AvantSeqlab} {
	dict set r $v [expr {[array exists ::$v] ? [lsort -stride 2 [array get ::$v]] : [info exists ::$v] ? [set ::$v] : "ABSENT"}]
    }
    dict set r mode [QuelMode]
    dict set r editeur [InSeqlabMode]
    dict set r sequences [$::NomTextSeq output all]
    dict set r noms [$::NomNomSeq output all]
    dict set r bindtags [list [bindtags $::NomTextSeq] [bindtags $::NomNomSeq]]
    dict set r raccourcis [lsort [bind all]]
    dict set r boutons [lsort [dict keys [Boutons $::FrmBouton]]]
    dict set r fenetres [lsort [lmap w [winfo children .] {if {! [winfo ismapped $w]} continue; set w}]]
    return $r
}
proc Identique {t a} {
    set b [Etat]; set d {}
    dict for {k v} $a {if {$v ne [dict get $b $k]} {lappend d "$k: [string range $v 0 60] -> [string range [dict get $b $k] 0 60]"}}
    V "$t : état identique" [expr {$d eq ""}] [join $d " ; "]
}
# des modifications dans chaque mode d'édition ; V "... modifié" : le test ne compare pas deux fois rien
proc Modifie {m} {
    switch $m {
	annotation {
	    E zone {PositionAnnotation $NomTextSeq 100 60 start; PositionAnnotation $NomTextSeq 200 90 move; PositionAnnotation $NomTextSeq 200 90 endsel}
	    E texte {$Anno(WText) insert end "essai"; .frAnno.f.fbut.butok invoke}
	    E zone2 {PositionAnnotation $NomTextSeq 300 60 start; PositionAnnotation $NomTextSeq 400 90 move; PositionAnnotation $NomTextSeq 400 90 endsel}
	    V "annotation modifié" [expr {[llength $::Anno(Lanno)] > [llength $::AnnoMac] && [winfo exists .frAnno]}]
	}
	feateditor {
	    set n [llength $::ListeTypesDeFeatures]
	    foreach i {1 2} {E choix "$::EFeat(FeatCombo) current $i; event generate $::EFeat(FeatCombo) <<ComboboxSelected>>"; C "Delete Feature"}
	    E ajout {set TabSF([string trim [lindex $LNOrdali 1]],essai) {{A}}; lappend ListeTypesDeFeatures essai}
	    V "feateditor modifié" [expr {[llength $::ListeTypesDeFeatures] == $n-1}]
	}
	seqlab {
	    C "Remove columns of gaps"
	    E efface {$NomTextSeq cursor 2.12; ActionSeqlab $NomTextSeq backspace}
	    Sel 2 3 4; C Group; Sel 3; C Ungroup
	    Sel 5 6; E coupe CutLesNoms
	    Sel 8; E separateur AddSpaceSeq
	    C "Search Motif"; C Return
	    C "Hide features"
	    V "seqlab modifié" [expr {[$::NomTextSeq output all] ne $::LSOrdali}]
	}
    }
}
proc Selection {} {
    set plein [list [list 0 [expr {[LongueurDeLAlignement]-1}]]]
    foreach m {cluster donnepci arbres superpose} {
	ChangeMode $m; update
	V "$m : entrée" [expr {[QuelMode] eq $m}]
	if {$m eq "cluster" && $::ZoneClusterisation eq "all"} {V "cluster : zone all = tout l'alignement" [expr {$::ZoneSelect eq $plein}] $::ZoneSelect}
	foreach t {1 2} {
	    C "Select All"; V "$m : Select All" [expr {$::ZoneSelect eq $plein}] $::ZoneSelect
	    E rafraichit RepeintNomsEtSeqs; V "$m : rafraîchi" [expr {$::ZoneSelect eq $plein}] $::ZoneSelect
	}
	C Clear; E rafraichit RepeintNomsEtSeqs; C Clear; V "$m : Clear" [expr {$::ZoneSelect eq {}}] $::ZoneSelect
	# deux zones qui se chevauchent
	Clic 1 100; Clic 3 200; Clic 1 150; Clic 3 300
	set z $::ZoneSelect; V "$m : deux zones" [expr {[llength $z] == 2}] $z
	set f [list [list [lindex $z 0 0] [lindex $z 1 1]]]
	switch $m {
	    cluster {
		set ::Clus(LCrit,length) 1; set "::Clus(LCrit,% identity)" 1; set ::Clus(Method) "hierarchic / secator"
		C Compute; V "cluster : zones fusionnées" [expr {$::ZoneClusterisation eq $f}] $::ZoneClusterisation
		C Clear; C Compute; V "cluster : Clear puis Compute" [expr {$::ZoneClusterisation eq $plein}] $::ZoneClusterisation
	    }
	    donnepci {C Compute; V "donnepci : zones fusionnées" [expr {$::ZonePCI eq $f}] $::ZonePCI}
	    arbres   {C Draw; V "arbres : zones fusionnées" [expr {$::ZoneTree eq $f}] $::ZoneTree}
	}
	C Return; V "$m : retour" [expr {[QuelMode] eq "feature"}] [QuelMode]
	if {$m ne "donnepci"} {
	    V "$m : plus de sélection en sortie" [expr {$::ZoneSelect eq {}}] $::ZoneSelect
	}
	if {$m eq "arbres"} {
	    ChangeMode arbres; V "arbres : zone retrouvée, sans doublon" [expr {$::ZoneSelect eq $f}] $::ZoneSelect; C Return
	}
    }
}
proc Annulations {} {
    # noms de groupes donnés par l'utilisateur
    MetAJourGroupes; VueEditee 0
    if {[info exists ::SDG(Equiv,Group1)]} {set ::SDG(Equiv,Group1) MonNom}
    foreach orig {feature cluster conservation arbres donnepci superpose search} {
	foreach m {annotation feateditor seqlab} {
	    if {[QuelMode] ne $orig} {ChangeMode $orig; update}
	    set a [Etat]; ChangeMode $m; update
	    if {[QuelMode] eq $orig} {Identique "$orig -> $m refusé" $a; continue}
	    C [Sortie $m]; set a [Etat]
	    V "$orig -> $m -> [Sortie $m] : retour" [expr {[QuelMode] eq $orig}] [QuelMode]
	    ChangeMode $m; Modifie $m; C [Sortie $m]
	    Identique "$orig -> $m modifié -> [Sortie $m]" $a
	}
	if {$orig ne "feature"} {C [Sortie $orig]; V "sortie de $orig" [expr {[QuelMode] eq "feature"}] [QuelMode]}
    }
}
proc Enchainements {} {
    set Lm {arbres cluster conservation superpose feateditor annotation donnepci seqlab search}
    foreach m $Lm {
	foreach b $Lm {
	    if {$b eq $m} continue
	    ChangeMode $m; ChangeMode $b; update
	    if {[QuelMode] eq $b} {C [Sortie $b]}
	    set ok [expr {[QuelMode] eq $m}]
	    C [Sortie $m]
	    V "$m -> $b et retour" [expr {$ok && [QuelMode] eq "feature"}] [QuelMode]
	    if {[QuelMode] ne "feature"} {return}
	}
    }
}
proc Joue {} {
    proc ::FaireLire {args} {}
    proc ::tk_dialog {args} {return 0}
    foreach p {Selection Annulations Enchainements} {if {[catch $p]} {V $p 0 $::errorInfo}}
    puts "BILAN : $::NbV vérifications, $::Echecs échec(s)"
    file delete -force $::Tmp
    exit [expr {$::Echecs > 0}]
}
proc H {args} {trace remove variable ::VariablesAuDepart write H; trace add execution LanceOrdali leave {apply {args {after 800 Joue}}}}
trace add variable ::VariablesAuDepart write H
after 900000 {puts "FAIL délai dépassé"; exit 2}
uplevel #0 [list source $Racine/src/ordali.tcl]
