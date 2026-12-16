# Cas limites des modes et des outils : très peu de séquences, une colonne, colonnes vides, noms spéciaux,
# valeurs vides, nulles, négatives, énormes ou non numériques. Voir commun_limites.tcl pour les critères.
# Usage : tclsh8.6 test/limites/modes_test.tcl [numéro d'instance]        LIMITES_PARTIES="1 3" : certaines parties
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] commun_limites.tcl]
set Nettoie {set ::NomSeqSel {}; set ::ZoneSelect {}}
proc Mode {m} {F "entrée $m" "ChangeMode $m" 60000; V "mode $m" {[Q QuelMode] eq $m} [Q QuelMode]}
proc Lignes {args} {lmap y $args {format %s.0 $y}}
# commande d'un bouton du mode courant, d'après son libellé : vrai clic
proc Bouton {t} {
    return [string map [list @T $t] {
	set L [list $::FrmBouton]; set b ""
	while {$L ne {}} {set L [lassign $L x]; lappend L {*}[winfo children $x]
	    if {[winfo class $x] eq "Button" && [string trim [$x cget -text]] eq {@T}} {set b $x; break}}
	if {$b eq ""} {error "pas de bouton @T en mode [QuelMode]"}
	$b invoke
    }]
}
proc Arbre {} {return {expr {[info exists ::Abr(Liste)] && [llength $::Abr(Liste)] > $::NbArbres}}}

if {[catch {
    Start [Present s4]

    Partie 1 "Arbre : 1 à 4 séquences, colonnes, bootstrap" {
	foreach {k att} {s1 refus s2 libre s3 ok s4 ok identiques ok dixcol ok unecol refus vide30 ok adn ok inconnus ok noms ok virgule ok} {
	    foreach gap {pairwise global} {
		if {! [Donnees $k]} continue
		Cas "$k : mode Tree" {ChangeMode arbres; update} ok {expr {[QuelMode] eq "arbres"}}
		Q {set ::NbArbres [expr {[info exists ::Abr(Liste)] ? [llength $::Abr(Liste)] : 0}]; set ::Defauts(TreeBoot) 0}
		# colonnes toutes prises ; « global » : vide30 garde 30 colonnes, les autres toutes
		Cas "$k : Tree, Draw, $gap" "set ::Defauts(TypeGapTree) $gap; [Bouton {Select All}]; [Bouton Draw]" $att [expr {$att eq "refus" ? 1 : [Arbre]}]
		if {$att eq "ok" && [Ouvert] && [Q {expr {[info exists ::Abr(Liste)] && $::Abr(Liste) ne ""}}]} {
		    set nf [Q {set A [lindex $::Abr(Liste) end]; llength [$::Abr(Arbre,$A) leaves]}]
		    V "$k : une feuille par séquence" {$nf == ($k eq "inconnus" ? 3 : [llength $Contenu($k)]/2)} "$nf"
		}
	    }
	}
	# aucune colonne, 9, 10, 11 colonnes
	foreach {z att} {{} refus {{0 8}} refus {{0 9}} ok {{50 59}} ok {{0 10}} ok {{0 4} {20 24}} ok} {
	    if {! [Donnees s8]} continue
	    Q {ChangeMode arbres; update; set ::NbArbres 0; set ::Defauts(TypeGapTree) pairwise}
	    Cas "Tree sur les colonnes [expr {$z eq {} ? {aucune} : $z}]" "set ::ZoneSelect {$z}; [Bouton Draw]" $att [expr {$att eq "refus" ? 1 : [Arbre]}]
	}
	# bootstrap : nombre et seuil
	foreach {n att} {1 ok 2 ok 100 ok 0 refus -5 refus {} refus abc refus 1.5 refus} {
	    if {! [Donnees s8]} continue
	    Q {ChangeMode arbres; update; set ::NbArbres 0}
	    Q [string map [list @N $n] {foreach w [list $::FrmBouton.treesel.fbtp.nbbtp] {$w delete 0 end; $w insert 0 {@N}}}]
	    Cas "bootstrap <$n>" "set ::Defauts(TreeBoot) 1; [Bouton {Select All}]; [Bouton Draw]" $att [expr {$att eq "refus" ? 1 : "expr {\[info exists ::Abr(Liste)\] && \$::Abr(\[lindex \$::Abr(Liste) end\],BootDone) == 1}"}]
	}
	Q {set ::Defauts(TreeBoot) 0; set ::Defauts(TreeNBoot) 100}
    }

    Partie 2 "Clustering : 1 à 4 séquences, toutes pareilles, quatre méthodes, cinq critères" {
	set Meths {"kmeans / DPC" "hierarchic / secator" "mixture model / AIC" "mixture model / BIC"}
	# toutes les séquences dans un groupe et un seul
	set Partition {
	    set L {}; foreach g $::LNDG {if {$g ni {GroupeToutLeMonde bidon} && [info exists ::SDG($g)]} {lappend L {*}$::SDG($g)}}
	    set T [lmap n $::LNOrdali {if {[string trim $n] eq ""} continue; set n}]
	    expr {[lsort $L] eq [lsort $T] ? 1 : "groupes : $L"}
	}
	foreach {k att} {s1 refus s2 refus s3 libre s4 libre s8 libre identiques libre unecol libre vide30 libre adn libre inconnus libre noms libre virgule libre} {
	    foreach m $Meths {
		foreach c {"% identity" length hydrophobicity pI "aa composition"} {
		    if {$k in {s1 s2 adn inconnus unecol vide30 noms virgule} && $m ne "hierarchic / secator"} continue
		    if {$::Courant ne [Present $k] || ! [Ouvert]} {if {! [Donnees $k]} break}
		    if {[Q QuelMode] ne "cluster"} {Q {ChangeMode cluster; update}}
		    Cas "$k : $c, $m" "$Nettoie; foreach x \[array names ::Clus LCrit,*\] {set ::Clus(\$x) 0}; set {::Clus(LCrit,$c)} 1; set ::Clus(Method) {$m}; [Bouton Compute]" $att [expr {$att eq "refus" ? 1 : $Partition}]
		}
	    }
	}
	# zone d'une colonne ; zone sans résidu pour une séquence ; Life Domain non renseigné ; aucun groupe ; Reset
	foreach {k z} {s8 {{0 0}} s8 {{59 59}} vide30 {{0 9}} colgap {{20 20}}} {
	    if {! [Donnees $k]} continue
	    Q {ChangeMode cluster; update}
	    Cas "$k, colonnes $z : clustering" "$Nettoie; set ::ZoneSelect {$z}; set ::Clus(LCrit,length) 1; set ::Clus(Method) {hierarchic / secator}; [Bouton Compute]" libre $Partition
	}
	if {[Donnees s4]} {
	    Q {ChangeMode cluster; update}
	    Cas "Life Domain sans domaine connu" "foreach x \[array names ::Clus LCrit,*\] {set ::Clus(\$x) 0}; set {::Clus(LCrit,Life Domain)} 1; [Bouton Compute]" libre $Partition
	    Cas "No Clusters" [Bouton "No Clusters"] ok
	    Cas "No Clusters deux fois" [Bouton "No Clusters"] ok
	    Cas "Clusters Names sans cluster" {NamesOfClusters; update} libre
	}
    }

    Partie 3 "Conservation : toutes les méthodes sur de très petits alignements" {
	set Meths {Threshold BILD Liu "Mean Distances" JSD Shannon "Vector Norm" GroupSim}
	foreach k {s1 s2 s3 identiques unecol colgap vide30 adn inconnus noms virgule} {
	    foreach m $Meths {
		if {$::Courant ne [Present $k] || ! [Ouvert]} {if {! [Donnees $k]} break}
		if {[Q QuelMode] ne "conservation"} {Q {ChangeMode conservation; update}}
		Cas "$k : $m" "set ::Cons(Method) {$m}; [Bouton Compute]" libre {expr {[lsearch -regexp $::ListeTypesDeFeatures {ons|Sim}] >= 0}}
	    }
	}
	# titres
	foreach t {"" "un \x7bdeux" {a[b]$c} "virgule, point ; 'apostrophe'" "[string repeat long 60]"} {
	    if {! [Donnees s8]} continue
	    Q {ChangeMode conservation; update}
	    Cas "titre <[string range $t 0 30]> : calcul" "\$::Cons(Entry) delete 0 end; \$::Cons(Entry) insert 0 [list $t]; set ::Cons(Method) JSD; [Bouton Compute]" ok
	    Cas "titre <[string range $t 0 30]> : Save" "\$::Cons(ComboSel) current end; event generate \$::Cons(ComboSel) <<ComboboxSelected>>; [Bouton Save]" ok {expr {[lsearch -glob $::ListeTypesDeFeatures Cons*] >= 0}}
	    if {[Q QuelMode] eq "conservation"} {Cas "titre <[string range $t 0 30]> : Return" [Bouton Return] ok {expr {[QuelMode] ne "conservation" && [lsearch -glob $::ListeTypesDeFeatures tmpCons*] < 0}}}
	}
	if {[Donnees s4]} {
	    Q {ChangeMode conservation; update}
	    Cas "Save sans calcul" [Bouton Save] libre
	    Cas "Export sans calcul" [Bouton Export] libre
	}
    }

    Partie 4 "Identity, Search motif" {
	foreach k {s1 s2 identiques vide30 unecol adn inconnus noms virgule} {
	    if {! [Donnees $k]} continue
	    Cas "$k : Identity" {ChangeMode donnepci; update} ok
	    Cas "$k : Compute" [Bouton Compute] ok {
		set ok 1; foreach a $::LNOrdali {foreach b $::LNOrdali {if {[string trim $a] ne "" && [string trim $b] ne "" && ! [info exists ::TPCI($a,$b)] && [string map {. {} X {}} $::Sequences($a)] ne "" && [string map {. {} X {}} $::Sequences($b)] ne ""} {set ok "paire $a / $b absente"}}}
		set ok
	    }
	    Cas "$k : Summary" "after 1500 {.spci.bok invoke}; [Bouton Summary]" libre
	    Cas "$k : Return" [Bouton Return] ok {expr {[QuelMode] ne "donnepci"}}
	}
	if {[Donnees vide30]} {
	    Q {ChangeMode donnepci; update}
	    Cas "Identity sur les colonnes où une séquence est vide" "set ::ZoneSelect {{0 9}}; [Bouton Compute]; after 1500 {.spci.bok invoke}; [Bouton Summary]" libre
	}
	if {[Donnees colgap]} {
	    Q {ChangeMode donnepci; update}
	    Cas "Identity sur une colonne entièrement vide" "set ::ZoneSelect {{20 20}}; [Bouton Compute]; after 1500 {.spci.bok invoke}; [Bouton Summary]" libre
	}
	# motifs
	foreach {m att} [list {} libre { } libre < libre > libre {K{0}} libre {K{0,2}} libre {K{3,1}} libre {K{255}} libre {K{256}} libre {K{99999}} libre ~ libre () libre ( libre {[} libre "\\" libre * libre . libre {$} libre X ok K ok k ok 1 libre [string repeat A 500] libre {<>} libre {K,,} libre] {
	    if {$::Courant ne [Present s4] || ! [Ouvert]} {Donnees s4}
	    if {[Q QuelMode] ne "search"} {Q {ChangeMode search; update}}
	    Cas "motif <[string range $m 0 20]>" "\$::FrmBouton.fsearch.fse.ent delete 0 end; \$::FrmBouton.fsearch.fse.ent insert 0 [list $m]; \$::FrmBouton.fsearch.fse.sea invoke" $att {expr {[regexp {^\d+ found$} $::Chrc(NbrOccus)] ? 1 : "NbrOccus <$::Chrc(NbrOccus)>"}}
	}
    }

    Partie 5 "Éditeur" {
	foreach k {s1 unecol s4 colgap} {
	    if {! [Donnees $k]} continue
	    Cas "$k : Editor" {ChangeMode seqlab; update} ok {InSeqlabMode}
	    foreach {t p} {première 2.0 dernière 2.end après 2.99999} {
		foreach a {"BindTextSpace \$::NomTextSeq nogroup" "BindTextKey \$::NomTextSeq w" "ActionSeqlab \$::NomTextSeq backspace" "ActionSeqlab \$::NomTextSeq delete"} {
		    Cas "$k, $t colonne : [lindex [split $a] end]" "set ::LockSeqs 0; catch EtatLockSeqs; \$::NomTextSeq cursor $p; $a" libre
		}
	    }
	    Cas "$k : Remove columns of gaps" [Bouton "Remove columns of gaps"] libre
	    Cas "$k : encore, sans gap" [Bouton "Remove columns of gaps"] libre
	    Cas "$k : Cancel" [Bouton Cancel] ok {expr {! [InSeqlabMode]}}
	    V "$k : séquences intactes après Cancel" {[Memoire] eq [Attendus $Contenu($k)]} [Memoire]
	}
	# séquence entièrement effacée, puis validée
	if {[Donnees s4]} {
	    Q {ChangeMode seqlab; update; set ::LockSeqs 0; catch EtatLockSeqs}
	    Cas "effacer toute une séquence" {$::NomTextSeq cursor 2.end; for {set i 0} {$i < 70} {incr i} {ActionSeqlab $::NomTextSeq backspace}} libre
	    Cas "Return avec une séquence vide" [Bouton "Save & Return"] libre
	}
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
