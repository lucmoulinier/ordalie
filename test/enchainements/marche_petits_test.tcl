# Marches aléatoires (phase4/marche.tcl) sur les petits fichiers des tests de limites : 2 à 4 séquences, une colonne,
# séquences identiques, ADN, noms spéciaux. Graines fixes : une marche en échec se rejoue avec la commande affichée.
# Usage : tclsh8.6 test/enchainements/marche_petits_test.tcl [instance] [pas par marche] [graines]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set Pas [expr {$argc > 1 ? [lindex $argv 1] : 25}]
set Graines [expr {$argc > 2 ? [lindex $argv 2] : "1 2"}]
set Test [file dirname [file dirname [file normalize [info script]]]]
source [file join $Test limites genere.tcl]
fconfigure stdout -buffering line
set Tmp [file join [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp"}] marches_[pid]]
set Fic [Genere $Tmp]
set Echecs 0
# bug J1 (clustering secator, valeurs égales : Ordalie se ferme) : il arrêterait presque toutes les marches.
# A retirer quand J1 sera corrigé.
if {! [info exists env(MARCHE_SANS)]} {set env(MARCHE_SANS) {^clustering}}
foreach k {s2 s3 s4 s8 unecol dixcol identiques adn noms} {
    foreach g $Graines {
	set s $Tmp/$k.$g.log
	catch {exec timeout 900 [info nameofexecutable] $Test/phase4/marche.tcl $N $g $Pas [dict get $Fic $k] $s >& $s.out}
	catch {exec $env(HOME)/.cache/claude-ordalie-tests/probe/gui_instance.sh stop $N >& /dev/null}
	set o [open $s]; set t [read $o]; close $o
	set n [regexp -all {=> OK} $t]
	if {[regexp {ECHEC} $t] || $n < $Pas} {
	    incr Echecs
	    set d [lindex [regexp -all -inline -line {^(?:PAS|ACTION|SCRIPT) .*$} $t] end]
	    regexp -line {^.*=> (?:ERREUR|INVARIANT).*$} $t d
	    puts "FAIL $k graine $g, pas [expr {$n+1}] : [string range [string map {\n " | "} $d] 0 600]"
	} else {puts "OK   $k graine $g : $n pas"}
    }
}
file delete -force $Tmp
puts "BILAN : $Echecs échec(s)"
exit [expr {$Echecs ? 1 : 0}]
