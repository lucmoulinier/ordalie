# Contrôles du code sans l'exécuter (Windows et macOS ne sont pas testés ici) :
#  1. commandes inconnues : premier mot de chaque commande des ordali_*.tcl chargés, comparé aux procédures
#     définies (Ordalie, Gscope réduit), aux commandes Tcl/Tk et des paquets ; trouve faireLire pour FaireLire ;
#  2. lsearch dans une liste de noms de séquences sans -exact ni « in » : faux avec [ ] * ? dans un nom ;
#  3. file attributes -permissions, exec de commandes Unix, chemins /tmp hors d'un test de plate-forme ;
#  4. SQL : guillemets doubles pris pour des chaînes, refusés par le SQLite de macOS (config dqs_dml 0).
# Les cas connus et admis sont dans connus.txt (une ligne : contrôle, fichier, texte) ; seul un cas NOUVEAU échoue.
# Les commandes des paquets (tcl3d, tdom ...) sont demandées à une instance d'Ordalie, seul usage du banc.
# Usage : tclsh8.6 test/statique/statique_test.tcl ?numéro d'instance? ?-liste?   (-liste : tous les cas, pour connus.txt)
set Ici [file dirname [file normalize [info script]]]
set Racine [expr {[info exists env(ODIR)] ? $env(ODIR) : [file dirname [file dirname $Ici]]}]
fconfigure stdout -buffering line
set Liste [expr {"-liste" in $argv}]
set Cas {}
proc Trouve {controle fichier ligne texte} {lappend ::Cas [list $controle $fichier $ligne [string trim [regsub -all {\s+} $texte " "]]]}
proc Lire {f} {set o [open $f]; fconfigure $o -encoding iso8859-1; set t [read $o]; close $o; return $t}

# fichiers chargés par ordali_source.tcl
set Lf {}
foreach x [regexp -all -inline {ordali_\w+\.tcl} [Lire $Racine/src/ordali_source.tcl]] {
    if {[file exists $Racine/src/$x] && $x ni $Lf} {lappend Lf $x}
}
lappend Lf ordali.tcl
# --- définitions ---
array set Def {}
foreach c [info commands] {set Def($c) 1}
foreach f [concat $Lf LesProcsDeGscope.tcl] {
    foreach {_ n} [regexp -all -inline -line {^\s*proc\s+(\S+)} [Lire $Racine/src/$f]] {set Def([namespace tail $n]) 1; set Def([string trimleft $n :]) 1}
}
foreach n {bind bell bindtags bitmap button canvas checkbutton clipboard console destroy entry event focus font frame grab grid image label labelframe listbox lower menu menubutton message option pack panedwindow photo place radiobutton raise scale scrollbar selection send spinbox text tk tk_chooseColor tk_chooseDirectory tk_dialog tk_focusFollowsMouse tk_focusNext tk_getOpenFile tk_getSaveFile tk_messageBox tk_popup tk_setPalette tk_optionMenu tkwait toplevel winfo wm bgerror
    sqlite3 dom togl biotext fastme Tclcluspack my self next method constructor destructor superclass variable export unexport} {set Def($n) 1}

# --- commandes présentes dans Ordalie en marche, et méthodes des structures ---
set Liste2 $Liste
set N [expr {[string is integer -strict [lindex $argv 0]] ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname $Ici] phase3 commun.tcl]
proc Commande {n} {expr {[info exists ::Def($n)] || [info exists ::Def([namespace tail $n])]}}
Start ""
foreach n [W::ask {
    set r [info commands]
    foreach ns [namespace children ::] {if {$ns in {::tcl ::oo ::probe}} continue; foreach c [info commands ${ns}::*] {lappend r [string trimleft $c :] [namespace tail $c]}}
    lappend r {*}[info class methods Structure -all -private]
    foreach f {mathop mathfunc} {foreach c [info commands ::tcl::${f}::*] {lappend r [namespace tail $c]}}
    set r
}] {set Def($n) 1}
catch Stop
if {[array size Def] < 5000} {puts "FAIL commandes de l'instance : seulement [array size Def]"}

# --- commandes : complete par commande, corps des structures de contrôle analysés à leur tour ---
proc Commandes {script fichier ligne0} {
    # renvoie {ligne mot texte}
    set r {}; set cmd ""; set ld $ligne0; set l $ligne0
    foreach ln [split $script \n] {
	if {$cmd eq "" } {
	    if {[regexp {^\s*(#|$)} $ln]} {
		# commentaire, éventuellement continué
		if {[regexp {^\s*#.*\\$} $ln]} {set cmd "#"; set ld $l}
		incr l; continue
	    }
	    set ld $l
	    set cmd $ln
	} elseif {$cmd eq "#"} {
	    if {! [regexp {\\$} $ln]} {set cmd ""}
	    incr l; continue
	} else {append cmd \n $ln}
	incr l
	if {[string index $cmd end] eq "\\" || ! [info complete $cmd\n]} continue
	lappend r [list $ld $cmd]
	set cmd ""
    }
    return $r
}
proc Decoupe {cmd} {
    # « a ; b » au premier niveau
    set r {}; set t ""
    foreach p [split $cmd ";"] {
	append t [expr {$t eq "" ? "" : ";"}]$p
	if {[info complete $t]} {lappend r $t; set t ""}
    }
    if {$t ne ""} {lappend r $t}
    return $r
}
proc NbLignes {s} {expr {[llength [split $s \n]] - 1}}
proc Analyse {script f l0} {
    foreach c [Commandes $script $f $l0] {
	lassign $c l cmd
	foreach sc [Decoupe $cmd] {
	    set sc [string trim $sc]
	    if {$sc eq "" || [string index $sc 0] eq "#"} continue
	    if {! [regexp {^[^\s\[\$\"\{]+} $sc mot]} {incr l [NbLignes $sc]; continue}
	    set nm [string trimleft $mot :]
	    if {[regexp {^[A-Za-z_][\w:]*$} $nm] && ! [info exists ::Def($nm)] && ! [info exists ::Def([namespace tail $nm])]} {
		if {! [string match *::* $nm]} {Trouve commande $f $l $nm}
	    }
	    # substitutions [commande ...] du premier niveau de la ligne
	    foreach {_ m} [regexp -all -inline {\[([A-Za-z_]\w*)(?=[\s\]])} [regsub -all {\{[^{}]*\}} $sc ""]] {
		if {! [info exists ::Def($m)]} {Trouve commande $f $l $m}
	    }
	    # corps
	    if {$nm in {if elseif else while for foreach catch proc lmap switch namespace uplevel after}} {
		if {! [catch {llength $sc}]} {
		    set i 0
		    foreach a $sc {
			set corps 0
			switch $nm {
			    if      {set corps [expr {$i >= 2 && $i % 1 == 0 && [string first \n $a] >= 0}]}
			    while - foreach - for - lmap - proc - catch {set corps [expr {$i >= 1 && [string first \n $a] >= 0}]}
			}
			if {$corps} {
			    set dec [string first $a $sc]
			    Analyse $a $f [expr {$l + [NbLignes [string range $sc 0 [expr {$dec < 0 ? 0 : $dec}]]]}]
			}
			incr i
		    }
		    if {$nm eq "switch"} {
			set corps [lindex $sc end]
			if {! [catch {llength $corps}] && [llength $corps] % 2 == 0} {
			    foreach {p b} $corps {if {[string first \n $b] >= 0} {Analyse $b $f $l}}
			}
		    }
		}
	    }
	    incr l [NbLignes $sc]
	}
    }
}
foreach f $Lf {Analyse [Lire $Racine/src/$f] $f 1}

# --- lsearch, portabilité, SQL : ligne à ligne ---
foreach f $Lf {
    set l 0
    foreach ln [split [Lire $Racine/src/$f] \n] {
	incr l
	if {[regexp {^\s*#} $ln]} continue
	if {[regexp {lsearch\s+(\$LNOrdali|\$::LNOrdali|\$LNoms|\$LNSeqlab|\$::LNSeqlab|\$ListePDB|\$::ListePDB|\[set LNOrdali\]|\[set LNSeqlab\])\s} $ln]} {Trouve lsearch $f $l $ln}
	if {[regexp {file\s+attrib\w*\s.*-permissions} $ln]} {Trouve unix $f $l $ln}
	if {[regexp {\mexec\s+(rm|cp|mv|ls|cat|grep|sh|csh|bash|chmod|mkdir|ln|which|touch|firefox|netscape|lpr)\M} $ln]} {Trouve unix $f $l $ln}
	if {[regexp {"/tmp} $ln]} {Trouve unix $f $l $ln}
	if {[regexp -nocase {(select|insert|update|delete)\M.*(where|values).*\\"} $ln] || [regexp -nocase {(select|insert|update|delete)\M[^"]*(=|like|values\s*\()\s*\\?"[A-Za-z%]} $ln]} {Trouve sql $f $l $ln}
    }
}
# procédures de Gscope utilisées par Ordalie et non remplacées : mêmes options propres à Unix
set Redef {}; set Mots {}
foreach f $Lf {
    set t [Lire $Racine/src/$f]
    foreach {_ n} [regexp -all -inline -line {^\s*proc\s+(\S+)} $t] {dict set Redef $n 1}
    foreach m [regexp -all -inline {[A-Za-z_]\w*} $t] {dict set Mots $m 1}
}
set cour ""; set l 0
foreach ln [split [Lire $Racine/src/LesProcsDeGscope.tcl] \n] {
    incr l
    if {[regexp {^\s*proc\s+(\S+)} $ln _ n]} {set cour $n}
    if {$cour eq "" || [dict exists $Redef $cour] || ! [dict exists $Mots $cour] || [regexp {^\s*#} $ln]} continue
    if {[regexp {file\s+attrib\w*\s.*-permissions} $ln]} {Trouve unix LesProcsDeGscope.tcl $l "$cour : $ln"}
}
# --- résultat ---
if {$Liste} {foreach c $Cas {lassign $c k f l t; puts "CAS [join [list $k $f $t] " | "]"}; exit}
set Connus {}
if {[file exists $Ici/connus.txt]} {
    foreach ln [split [Lire $Ici/connus.txt] \n] {if {$ln ne "" && ! [string match #* $ln]} {dict set Connus [string trim $ln] 1}}
}
set Echecs 0
foreach k {commande lsearch unix sql} {
    set n 0; set neufs {}
    foreach c $Cas {
	lassign $c kk f l t
	if {$kk ne $k} continue
	incr n
	if {! [dict exists $Connus [string trim [join [list $k $f $t] " | "]]]} {lappend neufs "$f:$l $t"}
    }
    if {$neufs eq ""} {puts "OK   $k : $n cas, tous connus"} else {
	foreach x $neufs {incr Echecs; puts "FAIL $k : [string range $x 0 200]"}
    }
}
puts "BILAN : $Echecs échec(s)"
exit [expr {$Echecs ? 1 : 0}]
