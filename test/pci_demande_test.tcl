# Test du calcul des pourcentages d'identité (PCI) à la demande (2026-12-09) :
#  - au-delà de Defauts(SeuilPCI) séquences (500), les PCI ne sont pas calculés au chargement ;
#  - un outil qui en a besoin (mode Identity, arbre, clustering % identity) pose d'abord la question
#    Yes/No ; No : rien n'est calculé, on reste dans le mode courant ; Yes : calcul puis entrée dans le mode ;
#  - en dessous du seuil : calcul au chargement, aucune question (comportement d'avant).
# L'alignement de test (660 séquences) est fabriqué à partir de D_maj.tfa (165 séquences x 4).
# Usage : DISPLAY=... /home/moumou/tcl/bin/wish8.6 test/pci_demande_test.tcl
set Test [file dirname [file normalize [info script]]]
set ::env(ORDALIDIR) [file dirname $Test]
fconfigure stdout -buffering line
proc bgerror {msg} {puts "BGERROR: $msg\n$::errorInfo"; incr ::Echecs}
set ::Echecs 0
set ::Tmp [file join [expr {[info exists ::env(TMPDIR)] ? $::env(TMPDIR) : "/tmp"}] pci_[pid]]
file mkdir $::Tmp

# alignement de 660 séquences
set i [open [file join $Test D_maj.tfa]] ; set tfa [read $i] ; close $i
set Gros [file join $::Tmp gros.tfa]
set o [open $Gros w]
foreach k {1 2 3 4} {
    puts -nonewline $o [regsub -all -line {^>(\S+)} $tfa ">\\1_c$k"]
}
close $o
set argv [list $Gros]

proc V {tag ok {info ""}} {
    set ok [uplevel 1 [list expr $ok]]
    puts "[expr {$ok ? {OK  } : {FAIL}}] $tag [string range $info 0 400]"
    if {! $ok} {incr ::Echecs}
    return $ok
}
# réponse aux questions OuiOuNon (tk_dialog) : 0 = Yes, 1 = No
proc Reponse {r} {
    set ::Rep $r
    set ::Questions {}
    proc ::tk_dialog {w titre msg args} {
	lappend ::Questions $msg
	# OuiOuNon configures .ouiounon.msg after idle
	catch {toplevel $w ; label $w.msg ; wm withdraw $w}
	update idletasks
	return $::Rep
    }
}

proc Act {} {
    set n [NombreDeSeqsPCI]
    puts "=== chargement de $n séquences (seuil [SeuilPCI])"
    V "plus de 500 séquences" {$n > 500} $n
    V "PCI non calculés au chargement" {! [PCIDisponibles] && ! [info exists ::TDesPCI]}

    puts "=== mode Identity, réponse No"
    Reponse 1
    set m0 [QuelMode]
    set c0 [expr {[info exists ::CurrentMode] ? $::CurrentMode : ""}]
    ChangeMode donnepci
    V "question posée" {[llength $::Questions] == 1 && [string match "Warning !*$n sequences*" [lindex $::Questions 0]]} $::Questions
    V "mode inchangé" {[QuelMode] eq $m0 && $::CurrentMode eq $c0} "[QuelMode] / $::CurrentMode"
    V "toujours pas de PCI" {! [PCIDisponibles]}

    puts "=== mode Identity, réponse Yes"
    Reponse 0
    set t0 [clock milliseconds]
    ChangeMode donnepci
    set dt [expr {[clock milliseconds] - $t0}]
    V "question posée" {[llength $::Questions] == 1}
    V "mode Identity" {[QuelMode] eq "donnepci"} [QuelMode]
    V "PCI calculés ($dt ms)" {[PCIDisponibles] && [array size ::TDesPCI] == $n * $n} [array size ::TDesPCI]
    V "TPCI du mode rempli" {[array size ::TPCI] == $n * $n} [array size ::TPCI]
    RetourModePCI
    V "retour au mode précédent" {[QuelMode] eq $m0} [QuelMode]

    puts "=== PCI déjà calculés : plus de question"
    Reponse 1
    ChangeMode donnepci
    V "pas de question" {[llength $::Questions] == 0} $::Questions
    V "mode Identity" {[QuelMode] eq "donnepci"} [QuelMode]
    RetourModePCI

    puts "=== changement d'instance (MiseAJourMac reset) : PCI invalidés"
    MiseAJourMac reset
    V "PCI effacés" {! [PCIDisponibles]}
    set err [catch {LogPCI} e]
    V "LogPCI sans erreur" {$err == 0} $e

    puts "=== distances (ComputeDistanceMatrix), réponse No"
    Reponse 1
    V "matrice vide" {[ComputeDistanceMatrix] eq {}}
    V "question posée" {[llength $::Questions] == 1}

    puts "=== arbre, réponse No"
    Reponse 1
    set ::ZoneSelect [list [list 0 0 10 [expr {$n - 1}]]]
    CalculeUnArbre
    V "question posée, arbre abandonné" {[llength $::Questions] == 1 && ! [winfo exists .fattendre]} $::Questions
    set ::ZoneSelect {}

    puts "=== seuil relevé à 1000 : calcul au chargement, sans question"
    LesDefauts SeuilPCI 1000
    Reponse 1
    MiseAJourMac reset
    V "PCI calculés" {[PCIDisponibles] && [array size ::TDesPCI] == $n * $n}
    ChangeMode donnepci
    V "pas de question" {[llength $::Questions] == 0} $::Questions
    V "mode Identity" {[QuelMode] eq "donnepci"} [QuelMode]
    RetourModePCI
    V "ConfirmeCalculPCI sous le seuil : pas de question" {[ConfirmeCalculPCI $n] == 1 && [llength $::Questions] == 0}
    LesDefauts SeuilPCI 500

    file delete -force $::Tmp
    puts "BILAN : $::Echecs échec(s)"
    exit [expr {$::Echecs ? 1 : 0}]
}
proc H {args} {trace remove variable ::VariablesAuDepart write H; trace add execution LanceOrdali leave {apply {args {after 500 {if {[catch Act e]} {puts "ERREUR: $e\n$::errorInfo"; exit 2}}}}}}
trace add variable ::VariablesAuDepart write H
after 600000 {puts TIMEOUT; exit 2}
uplevel #0 [list source [file join $::env(ORDALIDIR) src ordali.tcl]]
