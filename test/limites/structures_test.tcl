# Cas limites des structures : superposition sur trop peu de colonnes, une seule structure choisie, structures
# sans résidu commun ; noms d'objets 3D vides, chiffres, très longs ; fichiers PDB et CIF fautifs.
# Usage : tclsh8.6 test/limites/structures_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] commun_limites.tcl]
set Ord $Test/T_tutorial_maj.ord
# superposition : choisit nb structures (toutes si all), zones données ; {bilan messages}
proc Super {tag zones nb att {cond 1}} {
    Q [string map [list @N $nb] {proc ::Dlg {} {
	if {[winfo exists .pdbchooser]} {
	    if {{@N} eq "all"} {.pdbchooser.btn.selall invoke} elseif {@N > 0} {
		foreach b [lrange [lsort $::lesbts] 0 @N-1] {$b invoke}
	    }
	    update; .pdbchooser.btn.cebon invoke
	}
	if {[winfo exists .pdbref]} {set ::chxmolref [lindex $::StrucAVoir 0]; update; .pdbref.btn.cebon invoke}
	after 300 Dlg
    }}]
    Q {if {[QuelMode] ne "superpose"} {ChangeMode superpose; update}; unset -nocomplain ::SupRotTrans}
    set r [Cas $tag "set ::ZoneSelect {$zones}; after 300 Dlg; \$::FrmBouton.select.frmsst.fin invoke" $att $cond]
    Q {foreach i [after info] {if {[lindex [after info $i] 0] eq "Dlg"} {after cancel $i}}}
    return $r
}
if {[catch {
    Start $Ord
    set Courant $Ord
    Partie 1 "Superposition" {
	set Courant $Ord; Ferme; Ouvre $Ord
	set lg [Q LongueurDeLAlignement]
	# une colonne où toutes les structures ont un résidu
	set c [Q {
	    set Ls [lmap m $::ListePDB {set ::Sequences([BonNomPDB [lindex $m 0]])}]
	    set r ""
	    for {set i 0} {$i < [string length [lindex $Ls 0]] - 4} {incr i} {
		set ok 1; foreach s $Ls {if {[string match {*[. ]*} [string range $s $i $i+3]]} {set ok 0; break}}
		if {$ok} {set r $i; break}
	    }
	    set r
	}]
	# une colonne vide pour toutes
	set v [Q {
	    set Ls [lmap m $::ListePDB {set ::Sequences([BonNomPDB [lindex $m 0]])}]; set r ""
	    for {set i 0} {$i < [string length [lindex $Ls 0]]} {incr i} {
		set ok 1; foreach s $Ls {if {[string index $s $i] ni {. " "}} {set ok 0; break}}
		if {$ok} {set r $i; break}
	    }
	    set r
	}]
	puts "     colonne commune $c, colonne vide $v"
	set bouge {expr {[info exists ::SupRotTrans] && [llength [array names ::SupRotTrans]] >= 1}}
	Super "aucune colonne" {} all refus
	Super "une colonne" "{$c $c}" all refus
	Super "deux colonnes" "{$c [expr {$c+1}]}" all refus
	Super "trois colonnes" "{$c [expr {$c+2}]}" all ok $bouge
	if {$v ne ""} {Super "colonne sans aucun résidu" "{$v $v}" all refus}
	Super "aucune structure choisie" "{$c [expr {$c+3}]}" 0 libre
	Super "une seule structure choisie" "{$c [expr {$c+3}]}" 1 refus
	Super "deux structures, tout l'alignement" "{0 [expr {$lg-1}]}" 2 ok $bouge
	Cas "retour" {$::FrmBouton.select.dis invoke} ok {expr {[QuelMode] ne "superpose"}}
    }
    Partie 2 "Objets 3D" {
	set Courant $Ord; Ferme; Ouvre $Ord
	foreach {tag nom att} [list vide "" refus blancs "   " refus objname objname refus chiffre 1 ok chiffres 12345 ok accents "été" ok apostrophe "l'objet" ok espaces "un deux" ok accolade "a\x7bb" ok mot_sql select ok long [string repeat o 300] ok tiret - ok doublon select refus doublon_casse SeLect refus] {
	    if {! [Q {winfo exists .ordogl}]} {
		W::fire {probe::answer tk_messageBox ok; VisualiseStructure} 120000
		for {set i 0} {$i < 100 && ! [Q {winfo exists .ordogl}]} {incr i} {after 200}
	    }
	    W::fire {DefineNewObj [lindex $::Liste3dMol 0] {}} 60000
	    Cas "objet <$tag>" "set ::NwOj(Obj) [list $nom]; foreach e \[array names ::NwOjR\] {lset ::NwOjR(\$e) 1 1; lset ::NwOjR(\$e) 2 red}; FinNewObj ok; update" $att
	    Q {catch {FinNewObj cancel}}
	}
	Cas "fermeture du viewer" {if {[winfo exists .ordogl]} QuitteViandox} ok
	Cas "sauver l'ORD avec ces objets" [list SauveLAlignement ORD $Tmp/obj.ord] libre
	Ferme
	set r [Ouvre $Tmp/obj.ord]
	V "ORD relu" {! [Err $r] && [Ouvert]} [Bref $r]
	Cas "viewer rouvert" {probe::answer tk_messageBox ok; VisualiseStructure; update; QuitteViandox} libre
    }
    Partie 3 "Add structure : fichiers fautifs" {
	set pdb {}
	foreach i {1 2 3 4 5} r {ALA GLY SER LEU LYS} {lappend pdb [format "ATOM  %5d  CA  %s A%4d    %8.3f%8.3f%8.3f  1.00 10.00           C" $i $r $i [expr {$i*3.8}] 0 0]}
	set un [lindex $pdb 0]
	foreach {tag nom txt} [list vide vide.pdb "" texte texte.pdb "Bonjour\nrien ici\n" "sans atome" noatom.pdb "HEADER    RIEN\nEND\n" "un seul atome" un.pdb "$un\nEND\n" "seulement des CA" ca.pdb "[join $pdb \n]\nEND\n" "coordonnées non numériques" nan.pdb "[string replace $un 30 37 {     abc}]\n[lindex $pdb 1]\nEND\n" "CIF vide" vide.cif "" "CIF tronqué" coupe.cif "data_X\nloop_\n_atom_site.group_PDB\n_atom_site.id\nATOM 1\nATOM" "nom avec espaces" "ma structure.pdb" "[join $pdb \n]\nEND\n"] {
	    if {! [Donnees s4]} break
	    set f [Ecrit [file join $Tmp $nom] $txt]
	    Cas "structure, $tag" "AjouteSequenceOrPDB pdbfile; set ::TAddS(StrucFileIn) [list $f]; set ::TAddS(chnType) all; set ::TAddS(Align) 0; set ::TAddS(CopySkip) 1; set ::TAddS(Position) end; .was.fbut.ok invoke; update" libre {expr {[llength [NomsAffichesTrim]] > 4}}
	    if {[Ouvert]} {V "structure, $tag : les quatre séquences sont là" {[lrange [Memoire] 0 7] eq [Attendus $Contenu(s4)]} [Memoire]}
	}
    }
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
