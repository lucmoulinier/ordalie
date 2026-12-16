# Gestes de l'utilisateur, par de vrais événements : raccourcis clavier affichés dans les menus et touches liées,
# croix de chaque fenêtre, double clic sur OK, boutons et touches pendant un chargement ou un calcul.
# Usage : tclsh8.6 test/enchainements/gestes_test.tcl [numéro d'instance]     (LIMITES_PARTIES="1 3" : ces parties)
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file dirname [file normalize [info script]]]] limites commun_limites.tcl]
file copy $Test/T_tutorial_maj.ord $Tmp/t.ord
set F0 $Tmp/t.ord
# le viewer est quitté par sa procédure : détruire sa fenêtre laisse un viewer fantôme
proc Frais {} {W::fire {if {[winfo exists .ordogl]} {QuitteViandox}} 30000; Ferme; Ouvre $::F0}
proc Tops {} {lsearch -all -inline -not -exact [Q probe::tops] .}
set Modes {arbres cluster conservation superpose donnepci search feateditor annotation seqlab}
# entrées ouvrant une fenêtre (celles qui n'en ouvrent pas sont sans effet ici)
set Menus {{View > View Log > in Console} {Edit > Preferences} {File > Print} {Sequences > Edit Seq. information} {Sequences > Export Feature to file} {Sequences > Features Summary} {Sequences > Add sequences in instance > from file}
    {Sequences > Add sequences in instance > from database} {Sequences > Add structure in instance > from file} {Sequences > Add structure in instance > from ID} {Alignment > Overview} {Alignment > Barcode} {Structures > Display Structures} {Structures > Save PDB} {Help > About Ordalie}}
proc Commande {chemin} {
    foreach e [W::menuitems] {if {[dict get $e path] eq $chemin} {set c [dict get $e command]; if {$c eq "PrintSetup"} {set c "::probe_orig_PrintSetup"}; return "$c; update"}}
    error "entrée absente : $chemin"
}
proc Choix {} {Q {ClearSelectionNoms; set ::PosInitNom 1.0; SelectNomSeq ctr 2.0}}
proc Bon {tag r} {
    set pb [expr {[Err $r] ? [Bref $r] : ""}]
    if {[Attente]} {append pb " ; Please Wait ouverte"}
    set i [Q ::P3::Invariants]
    if {$i ne ""} {append pb " ; invariants $i"}
    V $tag {$pb eq ""} $pb
    if {$pb ne ""} {Relance}
    return [expr {$pb eq ""}]
}
# WM_DELETE_WINDOW, comme la croix du gestionnaire de fenêtres
# KillParLaCroix : la croix est volontairement sans effet, la fenêtre est alors fermée par son bouton
proc Croix {w} {
    if {[Q "wm protocol $w WM_DELETE_WINDOW"] eq "KillParLaCroix"} {
	foreach d [Q "probe::widgets $w"] {
	    if {[dict get $d class] in {Button TButton} && [dict exists $d text] && [regexp -nocase {^\s*(dismiss|cancel|close|quit|hide)} [dict get $d text]]} {
		return [W::fire "wm protocol $w WM_DELETE_WINDOW; KillParLaCroix; update; if {! \[winfo exists $w\]} {error {fermée par la croix}}; [dict get $d path] invoke; update" 30000]
	    }
	}
    }
    return [W::fire "set c \[wm protocol $w WM_DELETE_WINDOW\]; if {\$c eq {}} {destroy $w} else {uplevel #0 \$c}; update" 30000]
}

Start $F0
Partie 1 "Raccourcis clavier" {
    set ok 0
    foreach e [W::menuitems] {
	set a [dict get $e accel]
	if {$a eq ""} continue
	set t [dict get {"Shift I" I "Shift E" E "Shift G" G "Shift C" C "Shift T" T Ctrl-x <Control-x> Ctrl-c <Control-c> Ctrl-v <Control-v> Ctrl-plus <Control-plus> Ctrl-minus <Control-minus>} $a]
	V "« [dict get $e path] » : la touche $a est liée" {[Q "
	    set r 0; foreach w \[list \$::NomTextSeq \$::NomNomSeq\] {foreach b \[bindtags \$w\] {if {\[bind \$b [list $t]\] ne {}} {set r 1}}}; set r"]}
    }
    foreach m [concat ordali $Modes] {
	foreach t {T S Q O M I G F E C A <Control-Key-F1> <Key-F2> <Control-Key-x> <Control-Key-c> <Control-Key-v> <Control-Key-plus> <Control-Key-minus> <Key-Escape> <Key-Return> <Key-space> <Key-Delete> <Key-BackSpace> <Key-Left> <Key-Right> <Key-Up> <Key-Down> <Key-Home> <Key-End> <Key-Prior> <Key-Next>} {
	    if {$t in {Q}} {Q {probe::answer tk_dialog 3}}
	    set s [expr {[string length $t] == 1 ? "<Key-$t>" : $t}]
	    # une touche peut changer de mode : on repart toujours du mode voulu
	    if {[Q QuelMode] ne $m || [Tops] ne ""} {
		Q {foreach w [probe::tops] {if {$w ne "." && $w ne ".fattendre"} {destroy $w}}}
		if {$m ni {ordali} || [Q QuelMode] ni {ordali feature}} {
		    set r [W::fire "ChangeMode feature; [expr {$m eq {ordali} ? {} : "ChangeMode $m"}]; update" 60000]
		    if {[Err $r]} {V "entrée dans $m avant $t" 0 [Bref $r]; Relance; continue}
		}
	    }
	    set r [W::fire "focus -force \$::NomTextSeq; update; event generate \$::NomTextSeq $s; update" 60000]
	    if {[Err $r] || [Attente]} {Bon "mode $m, touche $t" $r} else {incr ok}
	}
    }
    V "touches sans erreur : $ok" {$ok > 200}
    # sans alignement ; instance neuve : l'éditeur, dernier mode essayé, refuse la fermeture du fichier
    Relance
    Ferme
    foreach t {T S O M I G F E C A <Key-F2> <Control-Key-x> <Control-Key-v>} {
	set s [expr {[string length $t] == 1 ? "<Key-$t>" : $t}]
	set r [W::fire "focus -force .; update; event generate . $s; update" 30000]
	if {[Err $r]} {V "sans alignement, touche $t" 0 [Bref $r]}
    }
    V "sans alignement : aucun fichier ouvert" {! [Ouvert]}
}

Partie 2 "Croix des fenêtres : fermer, puis rouvrir et refermer" {
    Frais
    foreach m $Menus {
	Choix
	set av [Tops]
	set r [W::fire [Commande $m] 15000]
	set neufs [lmap w [Tops] {expr {$w in $av ? [continue] : $w}}]
	if {[Err $r] && [dict get $r state] eq "done"} {V "$m : ouverture" 0 [Bref $r]; Relance; continue}
	if {$neufs eq ""} {puts "     $m : pas de fenêtre"; continue}
	foreach w $neufs {
	    set rc [Croix $w]
	    set fin $r
	    if {[dict get $r state] ne "done"} {set fin [W::waitfor [dict get $r id] 15000]}
	    if {! [Bon "$m : croix de $w" $rc]} break
	    if {! [V "$m : l'action se termine après la croix" {[dict get $fin state] eq "done" && ! [Err $fin]} [Bref $fin]]} {Relance; break}
	    set r2 [W::fire [Commande $m] 8000]
	    V "$m : se rouvre" {[Q "winfo exists $w"] && ([dict get $r2 state] ne "done" || ! [Err $r2])} [Bref $r2]
	    Croix $w
	    if {[dict get $r2 state] ne "done" && [dict get [W::waitfor [dict get $r2 id] 15000] state] ne "done"} {V "$m : deuxième croix" 0 [Bref $r2]; Relance}
	}
    }
    # barre de mode détruite par le gestionnaire : la croix de la fenêtre principale dans chaque mode, réponse Cancel
    foreach m $Modes {
	W::fire "ChangeMode $m; update" 60000
	Q {probe::answer tk_dialog 2; set ::VueEditee 1}
	set r [Croix .]
	V "mode $m, croix : question posée, pas de sortie" {[string match "*not been saved*" [Dialogues $r]] && ! [string match "*exit:*" [Dialogues $r]]} [Dialogues $r]
	Q {set ::VueEditee 0}
	Bon "mode $m : croix de la fenêtre principale, puis Cancel" $r
	if {[Q QuelMode] ni {ordali feature}} {W::fire "ChangeMode feature; update" 60000}
	Q {set ::probe::Answers [dict create]; foreach w [probe::tops] {if {$w ne "."} {destroy $w}}}
    }
}

Partie 3 "Double clic sur OK" {
    foreach m $Menus {
	Frais; Choix
	set av [Tops]
	set r [W::fire [Commande $m] 8000]
	set neufs [lmap w [Tops] {expr {$w in $av ? [continue] : $w}}]
	foreach w $neufs {
	    foreach d [Q "probe::widgets $w"] {
		if {[dict get $d class] ni {Button TButton} || ! [dict get $d mapped]} continue
		set txt [expr {[dict exists $d text] ? [dict get $d text] : ""}]
		if {! [regexp -nocase {^\s*(ok|save|apply|add|done|return|dismiss|close|export)} $txt]} continue
		set b [dict get $d path]
		if {! [Q "winfo exists $b"]} continue
		set rd [W::fire "set x \[expr {\[winfo width $b\]/2}\]; event generate $b <Enter>; foreach i {1 2} {catch {event generate $b <ButtonPress-1> -x \$x -y 5 -when tail}; catch {event generate $b <ButtonRelease-1> -x \$x -y 5 -when tail}}; update" 60000]
		if {[dict get $r state] ne "done"} {set r [W::waitfor [dict get $r id] 5000]}
		Bon "$m : double clic sur « [string trim $txt] »" $rd
		break
	    }
	}
    }
    foreach {m b} {arbres Draw cluster Compute conservation Compute donnepci Compute} {
	Frais
	W::fire "ChangeMode $m; update" 60000
	set w [Q "set r {}; foreach d \[probe::widgets \$::FrmBouton\] {if {\[dict exists \$d text\] && \[string match {$b*} \[string trim \[dict get \$d text\]\]\]} {lappend r \[dict get \$d path\]}}; lindex \$r 0"]
	if {$w eq ""} {V "mode $m : bouton $b" 0 "absent"; continue}
	set r [W::fire "foreach i {1 2} {event generate $w <Enter> -when tail; event generate $w <ButtonPress-1> -x 5 -y 5 -when tail; event generate $w <ButtonRelease-1> -x 5 -y 5 -when tail}; update" 300000]
	Bon "mode $m : double clic sur $b" $r
	Bon "mode $m : retour après le double clic" [W::fire "ChangeMode feature; update" 60000]
    }
}

Partie 4 "Actions pendant un chargement ou un calcul" {
    # événements programmés toutes les 15 ms : traités dès qu'Ordalie rend la main (update) dans l'action en cours
    set Longues {
	"changement d'instance" {set l [LesMacs]; MiseAJourMac x [lindex $l 1]}
	"ouverture" {FermeFichier nosave; OuvrirFichierAlignementDansOrdali Unk @F@}
	"arbre" {ChangeMode arbres; SelectionneToutesColonnes; CalculeUnArbre}
	"conservation" {ChangeMode conservation; set ::Cons(Method) Threshold; LanceCalculConservation}
	"clustering" {ChangeMode cluster; foreach k [array names ::Clus LCrit,*] {set ::Clus($k) 0}; set ::Clus(LCrit,length) 1; set ::Clus(Method) "hierarchic / secator"; NouveauClustering}
	"viewer" {VisualiseStructure}
	"overview" {AfficheOverview}
    }
    foreach {tag act} $Longues {
	if {[info exists env(GESTES_SEUL)] && $tag ne $env(GESTES_SEUL)} continue
	foreach {gtag geste} {
	    "touche E (éditeur)" {event generate $::NomTextSeq <Key-E>}
	    "touche T (arbre)" {event generate $::NomTextSeq <Key-T>}
	    "touche C (conservation)" {event generate $::NomTextSeq <Key-C>}
	    "clic dans les séquences" {event generate $::NomTextSeq <ButtonPress-1> -x 60 -y 60; event generate $::NomTextSeq <ButtonRelease-1> -x 60 -y 60}
	    "molette et défilement" {event generate $::NomTextSeq <Button-5> -x 60 -y 60; event generate $::NomTextSeq <Button-4> -x 60 -y 60}
	    "redimensionnement" {wm geometry . [expr {900+int(rand()*400)}]x[expr {600+int(rand()*200)}]}
	} {
	    Frais
	    set a [string map [list @F@ $F0] $act]
	    set r [W::fire "set ::Pendant 1; set ::Tours 0; proc ::Geste {} {if {! \$::Pendant || \[incr ::Tours\] > 6} return; after 15 ::Geste; focus -force \$::NomTextSeq; $geste}; after 5 ::Geste; set c \[catch {$a} m o\]; set ::Pendant 0; update; return -options \$o \$m" 300000]
	    if {[Bon "$tag + $gtag" $r]} {
		# Ordalie reste utilisable
		set r [W::fire "if {\[winfo exists .ordogl\]} {QuitteViandox}; foreach w \[probe::tops\] {if {\$w ne {.}} {catch {destroy \$w}}}; if {\[QuelMode\] ni {ordali feature}} {ChangeMode feature}; update" 60000]
		Bon "$tag + $gtag : retour à l'état normal (mode [Q QuelMode])" $r
		V "$tag + $gtag : mode normal" {[Q QuelMode] in {ordali feature}} [Q QuelMode]
	    }
	}
    }
}
catch Stop
Fin
