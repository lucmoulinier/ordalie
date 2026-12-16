# Menu View et Sequences > Names as, lancés par les entrées de menu elles-mêmes ; journal (View Log in browser,
# Save Log as HTML / Text) avec la vraie procédure LogInBrowser, le navigateur seul étant simulé ; calcul SDP
# (ScoreDeSDP, sans bouton aujourd'hui) sur un alignement construit.
# Usage : tclsh8.6 test/fonctions/affichage_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file dirname [file normalize [info script]]]] phase3 commun.tcl]
proc Q {s} {W::ask $s}
# lance l'entrée de menu d'après son chemin de libellés
proc Menu {chemin {sansErreur 1}} {
    foreach e $::Items {if {[string map {"  " " "} [dict get $e path]] eq $chemin} {set it $e}}
    if {! [info exists it]} {V "menu $chemin" 0 "absent"; return}
    set r [W::fire [list [dict get $it menu] invoke [dict get $it index]] 60000]
    V "menu $chemin : sans erreur" {! [Err $r]} $r
    return $r
}
proc Noms {} {Q {lmap n [$::NomNomSeq output all] {set n [string trim $n]; expr {$n eq "" ? [continue] : $n}}}}
proc Lire {f} {set o [open $f]; fconfigure $o -encoding utf-8; set t [read $o]; close $o; return $t}

if {[catch {
    Start $Test/T_tutorial_maj.ord
    set Items [W::menuitems]
    puts "=== Names as"
    foreach {lib tab} {"Accession Number" TDesAccess "Database ID" TDesBId "Full Organism Name" TDesOrganismes "Genus.species abbreviation" "" "Sequence Name" TDesSeqnames} {
	set ch [lindex [lsearch -all -inline [lmap e $Items {dict get $e path}] "*$lib"] 0]
	Menu $ch
	set aff [Noms]
	set att [Q "lmap n \[lsearch -all -inline -not -exact \[lmap x \$::LNOrdali {string trim \$x}\] {}\] {expr {\[info exists ::${tab}(\$n)\] ? \$::${tab}(\$n) : {}}}"]
	if {$tab ne ""} {
	    set faux [lmap a $aff b $att {expr {$b in {"" Unknown} || [string match "[string map {\\ \\\\ \[ \\\[ \] \\\] * \\* ? \\?} [string range [string trim $b] 0 9]]*" $a] || [string match "*[string range [string trim $b] 0 4]*" $a] ? [continue] : "$b -> $a"}}]
	    V "$lib : chaque ligne montre la valeur de sa séquence ([llength $aff])" {[llength $aff] == [llength $att] && $faux eq ""} [lrange $faux 0 3]
	} else {V "$lib : une ligne par séquence" {[llength $aff] == [llength $att]}}
	Inv $lib
    }
    puts "=== police, barres, bascules : deux fois la même entrée = état de départ"
    set Etat {list $::Defauts(SeqFontSize) [winfo exists $::FrmToolBar] [winfo exists $::FrmSequence.csc] [winfo ismapped $::FrmBouton] $::Defauts(AffPhy) $::Defauts(AffGrp) $::Defauts(AffSS) [$::NomTextSeq output all] [info exists ::GeomAvantPleinEcran] [lsort [$::NomNomSeq tag names]]}
    set e0 [Q $Etat]
    foreach {a b cle} {"View > Bigger font" "View > Smaller font" 0 "View > Toggle Full-screen mode" "" 8 "View > Show/Hide Icon Bar" "" 1 "View > Show/Hide Scores" "" 2 "View > Show/Hide Features" "" 3 "View > Show/Hide Sec. Str." "" 6 "View > Show/Hide group colors" "" 5 "View > Show/Hide Phylum" "" 4} {
	set av [Q $Etat]
	Menu $a
	set mi [Q $Etat]
	V "$a : effet" {[lindex $mi $cle] ne [lindex $av $cle]} "[string range [lindex $av $cle] 0 80] -> [string range [lindex $mi $cle] 0 80]"
	Menu [expr {$b eq "" ? $a : $b}]
	set ap [Q $Etat]
	V "$a, puis retour : état de départ" {[lindex $ap $cle] eq [lindex $av $cle]} "[string range [lindex $av $cle] 0 80] -> [string range [lindex $ap $cle] 0 80]"
	Inv $a
    }
    puts "=== journal"
    # vraie LogInBrowser ; seul le lancement du navigateur est remplacé
    Q {rename ::LogInBrowser ::bouchon; rename ::probe_orig_LogInBrowser ::LogInBrowser
	proc ::browser_exists {} {return 1}; proc ::open_browser {u} {set ::Ouvert $u}; set ::Ouvert ""}
    F "Conservation, pour remplir le journal" {ChangeMode conservation; set ::Cons(Method) Threshold; LanceCalculConservation; QuitteModeConservation $::FrmBouton.cons}
    F "clustering" {ChangeMode cluster; set ::Clus(LCrit,length) 1; set ::Clus(Method) "kmeans / DPC"; NouveauClustering; QuitteModeClusters $::FrmBouton.clusel}
    Menu "View > View Log > in browser"
    set u [Q {set ::Ouvert}]
    set f [string range $u 7 end]
    V "le navigateur reçoit le fichier écrit" {[string match file://* $u] && [file exists $f]} $u
    set h [Lire $f]
    V "page HTML complète" {[regexp -nocase {<html} $h] && [regexp -nocase {</html>\s*$} $h]} [string range $h end-100 end]
    foreach b {table tr ul div} {V "balises <$b> équilibrées" {[regexp -all -nocase "<$b\[ >\]" $h] == [regexp -all -nocase "</$b>" $h]} "[regexp -all -nocase "<$b\[ >\]" $h] / [regexp -all -nocase "</$b>" $h]"}
    V "pas de texte Tcl brut dans la page" {! [regexp {@(begin|end|title|text|row)\M} $h]} [regexp -inline {.{0,40}@(?:begin|end|title|text|row)\M.{0,40}} $h]
    foreach fmt {HTML Text} {
	# écrit à côté du fichier ouvert, sans dialogue
	set j [Q {file rootname $::Defauts(FichierORD)}].[string tolower $fmt]
	file delete $j
	Menu "View > Save Log file > as $fmt"
	V "Save Log as $fmt : écrit" {[file exists $j] && [file size $j] > 200} $j
    }
    Q {proc ::browser_exists {} {return 0}; package forget browser_info}
    set r [Menu "View > View Log > in browser"]
    Menu "View > View Log > in Console"
    Menu "View > View Log > in Console"

    puts "=== calcul SDP : colonnes construites"
    # trois groupes de 8 ; colonne 5 spécifique (D, K, W), colonne 12 conservée, colonne 20 en gaps à 50 %
    Q {
	expr {srand(7)}
	set ::aa [split ACDEFGHIKLMNPQRSTVWY ""]; set Ls {}; set Lg {}
	foreach g {0 1 2} r {D K W} {for {set i 0} {$i < 8} {incr i} {
	    set s ""; for {set p 0} {$p < 40} {incr p} {append s [expr {$p == 5 ? $r : $p == 12 ? "G" : $p == 20 && $i % 2 ? "." : [lindex $::aa [expr {int(rand()*20)}]]}]}
	    lappend Ls $s; lappend Lg $g
	}}
	set ::Sdp [lindex [ScoreDeSDP $Ls $Lg -nshuffle 300 -seed 1] 0]
	set ::Sdp2 [lindex [ScoreDeSDP [lreverse $Ls] [lreverse $Lg] -nshuffle 300 -seed 1] 0]
    }
    set z [Q {lmap e $::Sdp {lindex $e 0}}]
    V "SDP : la colonne spécifique a le meilleur score" {[lindex [lsort -real -decreasing -indices $z] 0] == 5} $z
    V "SDP : colonne conservée à 0, colonne de gaps non analysée" {[lindex $z 12] == 0.0 && [lindex $z 20] == -999.0} "[lindex $z 12] [lindex $z 20]"
    V "SDP : l'ordre des séquences ne change pas l'information mutuelle" {[Q {set d 0; foreach a $::Sdp b $::Sdp2 {if {[llength $a] == 2 && abs([lindex $a 1]-[lindex $b 1]) > 1e-9} {incr d}}; set d}] == 0}
    Stop
} m]} {V "déroulement du test" 0 "$m\n$::errorInfo"; catch Stop}
Fin
