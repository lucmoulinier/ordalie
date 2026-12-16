# SQLite de macOS : les guillemets doubles ne sont pas des chaînes (config dqs_dml 0, dqs_ddl 0). Chaque base ouverte
# par Ordalie reçoit ce réglage, puis ouverture, outils, sauvegardes : toute requête fautive donne « no such column ».
# Usage : tclsh8.6 test/statique/sql_strict_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file dirname [file normalize [info script]]]] limites commun_limites.tcl]
Start ""
Q {
    package require sqlite3
    rename ::sqlite3 ::sqlite3_vrai
    set ::NbBases 0
    proc ::sqlite3 {args} {
	set r [uplevel 1 [list ::sqlite3_vrai {*}$args]]
	set b [lindex $args 0]
	if {[llength $args] > 1} {uplevel 1 [list $b config dqs_dml 0]; uplevel 1 [list $b config dqs_ddl 0]; incr ::NbBases}
	return $r
    }
}
V "le réglage refuse bien une chaîne entre guillemets" {[Q {sqlite3 ::essai :memory:; set c [catch {::essai eval {select "abc"}} m]; ::essai close; list $c $m}] eq {1 {no such column: "abc" - should this be a string literal in single-quotes?}}} [Q {sqlite3 ::essai :memory:; set c [catch {::essai eval {select "abc"}} m]; ::essai close; list $c $m}]
foreach f {T_tutorial_maj.ord R_tutorial_maj.ord I_maj.xml D_maj.tfa} {
    file copy -force $Test/$f $Tmp/$f
    Q {catch {FermeFichier nosave}}
    set r [Ouvre $Tmp/$f]
    V "$f : ouverture ([Q {set ::NbBases}] bases)" {! [Err $r] && [Ouvert]} [Bref $r]
    if {! [Ouvert]} continue
    foreach {tag act} {
	"arbre" {ChangeMode arbres; SelectionneToutesColonnes; CalculeUnArbre; ChangeMode feature}
	"conservation" {ChangeMode conservation; set ::Cons(Method) Threshold; LanceCalculConservation; SauveConservation; QuitteModeConservation $::FrmBouton.cons}
	"clustering" {ChangeMode cluster; foreach k [array names ::Clus LCrit,*] {set ::Clus($k) 0}; set ::Clus(LCrit,length) 1; set ::Clus(Method) "hierarchic / secator"; NouveauClustering; QuitteModeClusters $::FrmBouton.clusel}
	"nouvelle instance" {SauveLeMac 1 "l'essai" "d'un \"test\""}
	"renommage" {ClearSelectionNoms; set ::PosInitNom 1.0; SelectNomSeq ctr 2.0; SequencesInformation; set ::TEdit(seqname) "nom'neuf"; CloseInfoSeq .infoseq}
	"Delete" {ClearSelectionNoms; SelectNomSeq ctr 3.0; DeleteSequences}
	"Overwrite" {SauveLeMac 0}
	"autre instance" {MiseAJourMac x [lindex [LesMacs] 1]}
	"suppression de l'instance" {probe::answer tk_dialog 0; DetruitInstance}
	"viewer" {if {[llength $::ListePDB]} {VisualiseStructure; DefineNewObj [lindex $::Liste3dMol 0] {}; set ::NwOj(Obj) essai; FinNewObj ok; QuitteViandox}}
	"Features Editor" {ChangeMode feateditor; update; ChangeMode feature}
	"sauvegarde ORD" {SauveLAlignement ORD @T@/s.ord}
	"réouverture" {FermeFichier nosave; OuvrirFichierAlignementDansOrdali Unk @T@/s.ord}
    } {
	set r [W::fire [string map [list @T@ $Tmp] $act] 300000]
	V "$f : $tag" {! [Err $r] && ! [string match -nocase {*no such*} [Dialogues $r]]} [Bref $r]
	if {[dict get $r state] ne "done"} break
    }
}
catch Stop
Fin
