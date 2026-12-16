# Cas limites des outils et des fenêtres : presse-papier, Delete, New Instance, renommage, features et GFF3,
# annotation, vues, impression, préférences, superposition et objets 3D. Voir commun_limites.tcl.
# Usage : tclsh8.6 test/limites/outils_test.tcl [numéro d'instance]        LIMITES_PARTIES="1 3" : certaines parties
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] commun_limites.tcl]
# ligne (à partir de 1) de la k-ième séquence : l'alignement commence par un séparateur
proc Ligne {k} {Q "set i 0; set y 0; foreach n \$::LNOrdali {incr y; if {\[string trim \$n\] ne {} && \[incr i\] == $k} break}; set y"}
proc Choisit {args} {Q "ClearSelectionNoms; set ::PosInitNom 1.0; foreach y {[lmap k $args {Ligne $k}]} {SelectNomSeq ctr \$y.0}"}
proc Nb {} {Q {llength [NomsAffichesTrim]}}
# remplit et valide la fenêtre du titre d'une nouvelle instance, ouverte par l'action
proc Titre {action titre {desc ""} {bouton bsav}} {
    set id [Q [list probe::fire $action]]
    for {set i 0} {$i < 50 && ! [Q {winfo exists .tide}]} {incr i} {after 100}
    if {! [Q {winfo exists .tide}]} {return [dict create state done code 1 errorInfo "pas de fenêtre du titre"]}
    if {$bouton eq "croix"} {
	set cmd {eval [wm protocol .tide WM_DELETE_WINDOW]}
    } else {
	Q "\$::TiDe(Wtitre) insert 1.0 [list $titre]; \$::TiDe(Wdesc) insert 1.0 [list $desc]"
	set cmd ".tide.f.fb.$bouton invoke"
    }
    set r2 [W::fire $cmd 30000]
    if {[Q {winfo exists .tide}]} {set reste 1; Q {.tide.f.fb.bdis invoke}} else {set reste 0}
    set r [W::waitfor $id 60000]
    dict set r reste $reste
    if {[Err $r2]} {dict set r code 1; dict set r errorInfo [Bref $r2]}
    return $r
}
proc Feats {} {Q {if {[array exists ::TabSF]} {lsort [array names ::TabSF]} else {set r {}}}}

if {[catch {
    Start [Present s4]

    Partie 1 "Cut, Copy, Paste, Delete" {
	if {[Donnees s4]} {
	    Q {set ::BufferSeq {}; set ::NomSeqSel {}}
	    Cas "Cut sans sélection" CutLesNoms ok
	    Cas "Copy sans sélection" CopyLesNoms ok
	    Choisit 2
	    Cas "Paste, presse-papier vide" PasteLesNoms libre
	    V "rien de collé" {[Nb] == 4} [Nb]
	    Choisit 1 2 3 4
	    Cas "Cut de toutes les séquences" CutLesNoms refus
	    Choisit 1 2 3 4
	    Cas "Delete de toutes les séquences" DeleteSequences refus
	    Choisit 1 2 3
	    Q {probe::answer tk_dialog 0}
	    Cas "Delete de toutes sauf une" DeleteSequences libre {expr {[llength [NomsAffichesTrim]] == 1}}
	    Cas "Reset après Delete" {ActionInstance reset} ok {expr {[llength [NomsAffichesTrim]] == 4}}
	    Choisit 1 2 3
	    Cas "Cut de toutes sauf une" CutLesNoms ok {expr {[llength [NomsAffichesTrim]] == 1}}
	    foreach {m q} {arbres "Tree" conservation "Conservation" donnepci "Identity" cluster "Clustering"} {
		Cas "une séquence affichée : mode $q et retour" "ChangeMode $m; update; ChangeMode ordali; update" libre
	    }
	    Choisit 1
	    Cas "Paste des trois autres" PasteLesNoms libre {expr {[llength [NomsAffichesTrim]] == 4}}
	}
	if {[Donnees noms]} {
	    # chaque nom spécial : copier, coller, couper, supprimer, éditer, sauver l'instance
	    foreach y {1 2 3 4 5 6 7 8 9 10 11} {
		Q {set ::BufferSeq {}}
		Choisit $y
		set n [Q {string trim [lindex $::LNOrdali [expr {int([lindex $::NomSeqSel 0])-1}]]}]
		set n0 [Nb]
		Cas "copier coller <[string range $n 0 15]>" "CopyLesNoms; set s {}; PasteLesNoms" libre "expr {\[llength \[NomsAffichesTrim\]\] == $n0+1}"
		Q {probe::answer tk_dialog 0}
		Choisit [Q "expr {\[lsearch -exact \[NomsAffichesTrim\] [list $n]\]+1}"]
		set n0 [Nb]
		Cas "Delete <[string range $n 0 15]>" DeleteSequences libre "expr {\[llength \[NomsAffichesTrim\]\] == $n0-1}"
		Cas "Reset" {ActionInstance reset} ok {expr {[llength [NomsAffichesTrim]] == 11}}
	    }
	    Cas "nouvelle instance avec des noms spéciaux" {SauveLeMac 1 "noms spéciaux" essai} ok
	    Cas "aller-retour d'instance" {set m [MacCourant name]; MiseAJourMac x [lindex [LesMacs] 1]; MiseAJourMac x $m} ok
	    V "noms et séquences intacts" {[Memoire] eq [Attendus $Contenu(noms)]} [Memoire]
	}
    }

    Partie 2 "New Instance : titres" {
	foreach {tag t b att} [list vide "" bsav reste blancs "   " bsav reste simple "Essai 1" bsav cree doublon "Essai 1" bsav ? apostrophe "l'essai \"deux\"" bsav cree accolade "un \x7bdeux" bsav cree crochets {a[exit]$b;c} bsav cree accents "été 2026" bsav cree long [string repeat "long titre " 40] bsav cree lignes "une\ndeux" bsav cree tiret " - M1 - x" bsav cree annuler Rien bdis annule croix "" croix annule] {
	    if {! [Ouvert] || $::Courant ne [Present s4]} {if {! [Donnees s4]} break}
	    set n0 [Q {llength [LesMacs]}]
	    set r [Titre {SauveLeMac 1} $t "description de $tag" $b]
	    V "$tag : sans erreur" {! [Err $r]} [Bref $r]
	    set n1 [Q {llength [LesMacs]}]
	    switch $att {
		reste {V "$tag : fenêtre gardée ou message, pas d'instance" {$n1 == $n0} "$n0 -> $n1"}
		annule {V "$tag : pas d'instance" {$n1 == $n0} "$n0 -> $n1"}
		cree {V "$tag : une instance de plus" {$n1 == $n0+1} "$n0 -> $n1 [Q LesMacs]"}
		? {V "$tag : refusé avec un message, ou les deux instances se distinguent" {$n1 == $n0 || [llength [lsort -unique [Q LesMacs]]] == $n1} [Q LesMacs]}
	    }
	    V "$tag : cohérent" {[Q ::P3::Invariants] eq ""} [Q ::P3::Invariants]
	    if {[Err $r]} {Relance; continue}
	    foreach m [lrange [Q LesMacs] 0 end] {
		set r [W::fire [list MiseAJourMac x $m] 60000]
		if {[Err $r] || [Q {MacCourant name}] ne $m} {V "$tag : retour à l'instance <[string range $m 0 40]>" 0 "[Bref $r] ; instance [Q {MacCourant name}]"; break}
	    }
	}
	# toutes les instances relues du fichier ORD
	if {[Ouvert] && [Q {llength [LesMacs]}] > 3} {
	    set L [Q LesMacs]
	    Cas "sauver l'ORD" [list SauveLAlignement ORD $Tmp/titres.ord] ok
	    Ferme; Ouvre $Tmp/titres.ord
	    V "titres relus" {[Q LesMacs] eq $L} "[Q LesMacs] / $L"
	    Ferme
	}
    }

    Partie 3 "Renommer une séquence" {
	foreach t [list "" "   " "seq2" "nom avec espaces" "un \x7bdeux" {a[b]} {a*} "l'un" "a,b" "é1" [string repeat N 200] {>x} "a;b" "100" "-x"] {
	    if {! [Donnees s4]} break
	    Choisit 1
	    W::fire SequencesInformation 30000
	    Q [list set ::TEdit(seqname) $t]
	    set ok [Cas "renommer en <[string range $t 0 20]>" {CloseInfoSeq .infoseq} libre]
	    if {! $ok} continue
	    set n [Q {set ::TDesSeqnames([lindex [NomsAffichesTrim] 0])}]
	    V "<[string range $t 0 20]> : noms uniques et non vides" {[string trim $n] ne "" && $n ne "seq2"} $n
	    # instance, ORD, relecture
	    Cas "<[string range $t 0 20]> : nouvelle instance et aller-retour" {SauveLeMac 1 I essai; set m [MacCourant name]; MiseAJourMac x [lindex [LesMacs] 1]; MiseAJourMac x $m} ok
	    if {[Ouvert]} {
		set a [Memoire]
		Cas "<[string range $t 0 20]> : TFA" [list SauveLAlignement TFA $Tmp/r.tfa] ok
		Ferme; Ouvre $Tmp/r.tfa
		V "<[string range $t 0 20]> : TFA relu" {[llength [Memoire]] == 8 && [lindex [Memoire] 0] eq [string map {" " _} [lindex $a 0]]} "[lindex [Memoire] 0] / [lindex $a 0] ([llength [Memoire]])"
	    }
	}
    }

    Partie 4 "Fichiers de features (GFF3)" {
	set h "##gff-version 3\n"
	foreach {tag txt att} [list \
	    {vide} "" refus \
	    {en-tête seul} $h libre \
	    {une colonne} "${h}seq1\t.\tAAA\t5\t5\t.\t.\t.\tcolor=red" 1 \
	    {première colonne} "${h}seq1\t.\tAAA\t1\t1\t.\t.\t.\tcolor=red" 1 \
	    {dernière colonne} "${h}seq1\t.\tAAA\t60\t60\t.\t.\t.\tcolor=red" 1 \
	    {dernière + 1} "${h}seq1\t.\tAAA\t61\t61\t.\t.\t.\tcolor=red" 0 \
	    {dépasse la fin} "${h}seq1\t.\tAAA\t50\t100\t.\t.\t.\tcolor=red" 0 \
	    {début 0} "${h}seq1\t.\tAAA\t0\t5\t.\t.\t.\tcolor=red" 0 \
	    {négatif} "${h}seq1\t.\tAAA\t-5\t5\t.\t.\t.\tcolor=red" 0 \
	    {début > fin (bornes échangées)} "${h}seq1\t.\tAAA\t20\t10\t.\t.\t.\tcolor=red" 1 \
	    {non numérique} "${h}seq1\t.\tAAA\tabc\t10\t.\t.\t.\tcolor=red" 0 \
	    {énorme} "${h}seq1\t.\tAAA\t5\t99999999999999999999\t.\t.\t.\tcolor=red" 0 \
	    {séquence inconnue} "${h}inconnue\t.\tAAA\t5\t10\t.\t.\t.\tcolor=red" 0 \
	    {couleur inconnue} "${h}seq1\t.\tAAA\t5\t10\t.\t.\t.\tcolor=pasunecouleur" 0 \
	    {couleur absente} "${h}seq1\t.\tAAA\t5\t10\t.\t.\t.\tNote=x" 0 \
	    {score texte} "${h}seq1\t.\tAAA\t5\t10\tabc\t.\t.\tcolor=red" 0 \
	    {colonnes manquantes} "${h}seq1\t.\tAAA\t5" 0 \
	    {fins de ligne Windows} "##gff-version 3\r\nseq1\t.\tAAA\t5\t10\t.\t.\t.\tcolor=red\r\n" 1 \
	    {BOM} "﻿${h}seq1\t.\tAAA\t5\t10\t.\t.\t.\tcolor=red" 1 \
	    {nom de feature spécial} "${h}seq1\t.\tA%2CB%20x\t5\t10\t.\t.\t.\tcolor=red" libre \
	    {note avec accolade} "${h}seq1\t.\tAAA\t5\t10\t.\t.\t.\tcolor=red;Note=un %7Bdeux" libre \
	] {
	    if {! [Donnees s4]} break
	    set f [Ecrit $Tmp/x.gff3 $txt]
	    set cond {expr 1}
	    if {$att eq "1"} {set cond {expr {[info exists ::TabSF(seq1,AAA)] && [llength $::TabSF(seq1,AAA)] == 1}}}
	    if {$att eq "0"} {set cond {expr {! [info exists ::TabSF(seq1,AAA)] && ! [info exists ::TabSF(inconnue,AAA)]}}}
	    set a [expr {$att in {0 1} ? ($att ? "ok" : "refusf") : $att}]
	    set r [Cas "GFF3 $tag" [list ReadRawFeatureFile $f] [expr {$att eq "1" ? "ok" : "libre"}] $cond]
	    if {$att eq "0" && $r} {V "GFF3 $tag : rien de chargé" {[Q $cond]} [Q {expr {[info exists ::TabSF(seq1,AAA)] ? $::TabSF(seq1,AAA) : "(autre séquence)"}}]}

	    if {$r && [Ouvert]} {Cas "GFF3 $tag : affichage et Features Summary" {AppliqueFeature [lindex $::ListeTypesDeFeatures end]; FeatureSummary; update; if {[winfo exists .fitsum]} RetourFeatSummary} libre}
	}
	if {[Donnees s4]} {
	    Cas "Features Summary sans feature" {FeatureSummary; update} libre
	    Cas "Features Editor sans feature" {ChangeMode feateditor; update; ChangeMode ordali 1; update} libre
	    Cas "Export sans feature" {WindowWriteFeatureFile; update} libre
	}
    }

    Partie 5 "Annotation" {
	foreach {tag x1 x2 y1 y2 t} [list "une colonne" 10 10 1 1 A "première" 0 0 1 1 A "dernière" 59 59 4 4 A "au-delà de la fin" 50 300 1 4 A "vers la gauche" 30 10 1 1 A "vers le haut" 10 20 3 1 A "texte vide" 5 9 1 1 "" "accolade" 5 9 1 1 "un \x7b deux" "guillemets" 5 9 1 1 "l'\"un\"\; \[exit\] \$x" "long" 5 9 1 1 [string repeat "texte long " 300]] {
	    if {! [Donnees s4]} break
	    set y1 [Ligne $y1]; set y2 [Ligne $y2]
	    W::fire {ChangeMode annotation; update} 30000
	    Q [list source $Test/saisies/champs.tcl]
	    lassign [Q "::Champs::Pixel \$::NomTextSeq $y1 $x1"] a b
	    if {$x2 > 59} {set c 1500; set d [lindex [Q "::Champs::Pixel \$::NomTextSeq $y2 0"] 1]} else {lassign [Q "::Champs::Pixel \$::NomTextSeq $y2 $x2"] c d}
	    Cas "annotation $tag : zone" "event generate \$::NomTextSeq <ButtonPress-1> -x $a -y $b; event generate \$::NomTextSeq <Motion> -x $c -y $d -state 0x100; event generate \$::NomTextSeq <ButtonRelease-1> -x $c -y $d -state 0x100; update" libre {winfo exists .frAnno}
	    if {! [Q {winfo exists .frAnno}]} continue
	    Cas "annotation $tag : OK" "\$::Anno(WText) delete 1.0 end; \$::Anno(WText) insert end [list $t]; .frAnno.f.fbut.butok invoke" libre
	    if {[Q {winfo exists .frAnno}]} {Q {catch {destroy .frAnno}}}
	    set nz [Q {set r {}; foreach a $::Anno(Lanno) {foreach {d f} [lindex $a 3] {lassign [split $d .] yd xd; lassign [split $f .] yf xf; if {$yd != $yf || $xd > $xf || $xd < 0 || $xf > 59} {lappend r $d-$f}}}; set r}]
	    V "annotation $tag : zone dans l'alignement" {$nz eq ""} $nz
	    Cas "annotation $tag : Save et aller-retour" "[string map {@T Save} {set L [list $::FrmBouton]; set b {}; while {$L ne {}} {set L [lassign $L x]; lappend L {*}[winfo children $x]; if {[winfo class $x] eq {Button} && [string trim [$x cget -text]] in {Return Save OK {Save & Return}}} {set b $x}}; if {$b ne {}} {$b invoke}}]; SauveLeMac 1 I essai; set m \[MacCourant name\]; MiseAJourMac x \[lindex \[LesMacs\] 1\]; MiseAJourMac x \$m" libre
	}
    }

    Partie 6 "Overview, Barcode, Print, police, Names as" {
	foreach k {s1 s2 unecol colgap vide30 adn noms virgule} {
	    if {! [Donnees $k]} continue
	    Cas "$k : Overview" {AfficheOverview; update} libre
	    Cas "$k : Overview, agrandir et réduire" {set i [lindex $::Ovw(Liste) end]; foreach s {plus plus moins moins moins moins} {ChangeEchelleOverview $i $s}; update; DetruitOverview $i} libre
	    Cas "$k : Barcode" {BarcodeAlignment; update; BarcodeClose} libre
	    foreach fm {png ps} {
		if {$k in {adn virgule}} continue
		Q {PrintSetup defauts}
		Q [list set ::PrmPrt(Format) $fm]; Q {set ::PrmPrt(Area) all}
		Q [list probe::answer tk_getSaveFile $Tmp/p$k.x]
		Cas "$k : Print $fm" BonPrintOrdali libre "expr {\[glob -nocomplain $Tmp/p$k*.$fm\] ne {}}"
	    }
	    foreach q {access bid organism gen.sp seqname} {
		Cas "$k : Names as $q" [list AutresNomsAff $q] libre
	    }
	}
	if {[Donnees s4]} {
	    foreach t {1 2 3 54 55 99 0 -5 +1 -1 abc 100 1.5 ""} {Cas "police <$t>" [list TailleFonte $t] libre {expr {$::Defauts(SeqFontSize) > 2 && $::Defauts(SeqFontSize) < 55}}}
	    Cas "police réduite 60 fois" {for {set i 0} {$i < 60} {incr i} {TailleFonte -1}} libre {expr {$::Defauts(SeqFontSize) > 2}}
	    Cas "police agrandie 60 fois" {for {set i 0} {$i < 60} {incr i} {TailleFonte +1}} libre {expr {$::Defauts(SeqFontSize) < 55}}
	    Cas "police normale" {TailleFonte 12} libre
	}
    }

    Partie 7 "Preferences : chaque champ vide, négatif, nul, énorme, texte" {
	set Deja {}
	foreach val {"" abc -5 0 999999 1.5} {
	    if {! [Donnees s4]} break
	    W::fire AffichePreferences2 30000
	    Q [list source $Test/saisies/champs.tcl]
	    if {! [Q {winfo exists .prf}]} {V "fenêtre Preferences" 0 [Q {winfo children .}]; break}
	    set pages {General Sequences Conservation Editor "3D Display" Trees}
	    set nch 0
	    foreach p $pages {
		Q "set i [lsearch -exact $pages $p]; .prf.lst selection clear 0 end; .prf.lst selection set \$i; event generate .prf.lst <<ListboxSelect>>; update"
		foreach ch [Q {::Champs::Liste .prf.frm}] {
		    lassign $ch w c v cur pos etat
		    if {$v eq "" || ! [string match "TmpDef(*" $v] || $etat in {disabled readonly}} continue
		    if {! [string match *Entry $c] && ! [string match *Spinbox $c] && ! [string match *Combobox $c]} continue
		    # (couleurs, polices et chemins : le texte est permis)
		    if {! [string is double -strict $cur]} continue
		    incr nch
		    set k [string range $v 7 end-1]
		    Q [list set ::$v $val]
		    set r [W::fire {.prf.btn.cebon invoke} 30000]
		    set d [Dialogues $r]
		    set apres [Q "set ::Defauts($k)"]
		    V "$k = <$val> : refusé avec un message, corrigé ou accepté sans erreur" {! [Err $r]} [Bref $r]
		    V "$k = <$val> : pas de valeur non numérique gardée" {[string is double -strict $apres]} "gardé <$apres> ; $d"
		    if {[string match Delta?Scroll $k]} {
			set x [string index $k 5]
			set r [W::fire "event generate \$::NomTextSeq <[expr {$x eq "X" ? "Control-" : ""}]Button-5> -x 50 -y 50; update" 20000]
			V "$k = <$val> : la molette marche" {! [Err $r]} [Bref $r]
		    }
		    Q [list set ::Defauts($k) $cur]
		    if {! [Q {winfo exists .prf}]} {W::fire AffichePreferences2 30000; Q [list source $Test/saisies/champs.tcl]; Q "set i [lsearch -exact $pages $p]; .prf.lst selection clear 0 end; .prf.lst selection set \$i; event generate .prf.lst <<ListboxSelect>>; update"}
		    Q [list set ::$v $cur]; Q [list set ::Defauts($k) $cur]
		}
	    }
	    V "champs numériques essayés avec <$val>" {$nch > 0} $nch
	    Q {catch {destroy .prf}}
	}
	Q {catch {file delete [FichierOrdalieDefauts]}}
    }

    Partie 8 "Suites d'actions trouvées par les marches aléatoires" {
	set Ajout "AjouteSequenceOrPDB pdbfile; set ::TAddS(StrucFileIn) $Test/AF-Q9BW92-F1-model_v6.cif; .was.fbut.ok invoke; update"
	if {[Donnees adn]} {Cas "ADN : Edit Seq. information" {ClearSelectionNoms; set ::PosInitNom 1.0; SelectNomSeq une 2.0; SequencesInformation; update; CloseInfoSeq .infoseq} libre}
	# noms avec [ ] * ? : lsearch sans -exact
	if {[Donnees noms]} {
	    set avant [Memoire]
	    set r [W::fire $Ajout 120000]
	    set ap [Memoire]
	    set perdues [lmap {n q} $avant {expr {[dict exists $ap $n] && [string map {. ""} [dict get $ap $n]] eq [string map {. ""} $q] ? [continue] : $n}}]
	    V "noms spéciaux : aucune séquence vidée par l'ajout" {$perdues eq ""} $perdues
	    V "noms spéciaux : ajout d'une structure sans erreur" {! [Err $r] && ! [Attente]} [Bref $r]
	}
	set f [Ecrit $Tmp/cr.tfa ">a\[b\]c\nACDEFGHIKL\n>nor\nACDEFGHIKL\n>autre\nACDEFGHIKV\n"]
	set g [Ecrit $Tmp/cr.gff3 "##gff-version 3\na\[b\]c\t.\tAAA\t2\t5\t.\t.\t.\tcolor=red\n"]
	Ferme; Ouvre $f
	Cas "GFF3 pour une séquence au nom a\[b\]c" [list ReadRawFeatureFile $g] ok {info exists {::TabSF(a[b]c,AAA)}}
	# mêmes noms dans chaque outil (arbre sans les parenthèses, voir J12), features gardées en XML et en ORD
	set L {}; foreach {_ q} [Famille 5] n {a[b]c [x] a* q?n ac\\d} {lappend L $n $q}
	set fc [Ecrit $Tmp/crochets.tfa [Tfa $L]]
	foreach {tag cmd cond} [list \
	    {Edit Seq. information, renommer} {ClearSelectionNoms; set ::PosInitNom 1.0; SelectNomSeq une 2.0; SequencesInformation; update; set ::TEdit(seqname) {z[1]}; CloseInfoSeq .infoseq; update} {expr {{z[1]} in [NomsAffichesTrim] || {z[1]} in [lmap {a b} [array get ::TDesSeqnames] {set b}]}} \
	    {arbre} {ChangeMode arbres; SelectionneToutesColonnes; CalculeUnArbre; ChangeMode ordali} {expr {[llength $::Abr(Liste)] > 0}} \
	    {conservation} {ChangeMode conservation; set ::Cons(Method) Threshold; set ::Cons(Title) essai; LanceCalculConservation; SauveConservation; QuitteModeConservation $::FrmBouton.cons} 1 \
	    {éditeur} {ChangeMode seqlab; update
		set Lw [list .]; while {$Lw ne {}} {set Lw [lassign $Lw w]; lappend Lw {*}[winfo children $w]; if {[string match *.frmsv.return $w]} {$w invoke; break}}
		update} {expr {! [InSeqlabMode] && [QuelMode] in {ordali feature}}} \
	    {Search du nom} {set ::SearchNom {a[b]}; ChercheNom} 1 \
	    {Delete sequences} {ClearSelectionNoms; set ::PosInitNom 1.0; SelectNomSeq une 2.0; probe::answer tk_dialog 0; DeleteSequences} {expr {[llength [NomsAffichesTrim]] == 4}} \
	] {
	    Ferme; Ouvre $fc
	    Cas "noms a\[b\]c : $tag" $cmd libre $cond
	}
	foreach f {XML ORD} {
	    Ferme; Ouvre $fc
	    W::fire [list ReadRawFeatureFile $g] 30000
	    Cas "noms a\[b\]c : feature en $f" "SauveLAlignement $f $Tmp/cr2.[string tolower $f]; FermeFichier nosave; OuvrirFichierAlignementDansOrdali Unk $Tmp/cr2.[string tolower $f]" libre {info exists {::TabSF(a[b]c,AAA)}}
	}
	# conservation uniforme, alignement allongé par l'ajout, ORD
	if {[Donnees identiques]} {
	    Cas "identiques : conservation" {ChangeMode conservation; set ::Cons(Method) Threshold; set ::Cons(Title) essai; LanceCalculConservation; SauveConservation; QuitteModeConservation $::FrmBouton.cons} libre
	    Cas "identiques : ajout d'une structure, instance, ORD" "$Ajout; SauveLeMac 1 neuve essai; SauveLAlignement ORD $Tmp/ident.ord; FermeFichier nosave" libre
	    Cas "identiques : l'ORD se rouvre" "OuvrirFichierAlignementDansOrdali Unk $Tmp/ident.ord" ok {expr {[TypeAli] ne "pasdali"}}
	}
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
