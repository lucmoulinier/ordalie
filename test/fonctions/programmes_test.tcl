# Programmes en ligne de commande (msacut, msaconvert, msainfo, viewtree, viewpdb, ordalie help / puts), lancés
# comme les liens installés. Résultats comparés au fichier FASTA lu par ce test, sans Ordalie.
# Usage : tclsh8.6 test/fonctions/programmes_test.tcl      (écran nécessaire : lance_tout.sh en fournit un)
set Test [file dirname [file dirname [file normalize [info script]]]]
source [file join $Test limites genere.tcl]
set env(ORDALIDIR) [expr {[info exists env(ODIR)] ? $env(ODIR) : [file dirname $Test]}]
if {! [info exists env(GSCOPEDIR)]} {set env(GSCOPEDIR) /home/ripp/gscope}
set Wish /home/moumou/tcl/bin/wish8.6
fconfigure stdout -buffering line
set Echecs 0
proc V {tag ok {info ""}} {
    set ok [uplevel 1 [list expr $ok]]
    puts "[expr {$ok ? {OK  } : {FAIL}}] $tag [string map {\n { | }} [string range $info 0 300]]"
    if {! $ok} {incr ::Echecs}
}
set Tmp [file join [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp"}] prog_[pid]]
file mkdir $Tmp/bin
foreach p {msainfo msacut msaconvert viewtree viewpdb ordalie} {file link -symbolic $Tmp/bin/$p $env(ORDALIDIR)/src/ordali.tcl}
cd $Tmp
# {code sortie} ; code 124 : arrêté au bout de $duree s
proc Lance {duree prog args} {
    set code [catch {exec timeout $duree $::Wish $::Tmp/bin/$prog {*}$args < /dev/null 2>@1} s o]
    if {$code} {
	set e [dict get $o -errorcode]
	set code [expr {[lindex $e 0] eq "CHILDSTATUS" ? [lindex $e 2] : [lindex $e 0] eq "CHILDKILLED" ? "tué [lindex $e 2]" : $code}]
    }
    return [list $code $s]
}
proc Lire {f} {set o [open $f]; set t [read $o]; close $o; return $t}
proc LitTfa {f} {
    set r {}; set n ""
    foreach l [split [Lire $f] \n] {
	set l [string trim $l]
	if {[string index $l 0] eq ">"} {if {$n ne ""} {lappend r $n [string map {- .} [string toupper $s]]}; set n [lindex [split [string range $l 1 end] " "] 0]; set s ""} else {append s $l}
    }
    if {$n ne ""} {lappend r $n [string map {- .} [string toupper $s]]}
    return $r
}
# Ordalie retire les séquences sans résidu
proc SansVides {L} {concat {*}[lmap {n s} $L {expr {[string map {. ""} $s] eq "" ? [continue] : [list $n $s]}}]}
proc SansErreur {s} {expr {! [regexp {while executing|invoked from within|invalid command name} $s]}}

set Src $Tmp/d.tfa
file copy $Test/D_maj.tfa $Src
set D [LitTfa $Src]
set lg [string length [lindex $D 1]]
puts "     [expr {[llength $D]/2}] séquences, $lg colonnes"

puts "=== msacut"
foreach {a b} [list 1 1 $lg $lg 101 180 1 end] {
    set f $Tmp/cut_$a.tfa
    lassign [Lance 120 msacut d.tfa -frompos $a -topos $b -format tfa -outfile $f] c s
    set att [concat {*}[lmap {n q} $D {list $n [string range $q $a-1 [expr {$b eq "end" ? "end" : $b-1}]]}]]
    V "colonnes $a à $b" {$c == 0 && [file exists $f] && [LitTfa $f] eq $att} "code $c ; [string range $s end-150 end]"
}
set f $Tmp/cut_s.tfa
lassign [Lance 120 msacut d.tfa -fromseq 2 -toseq 4 -format tfa -outfile $f] c s
V "séquences 2 à 4" {$c == 0 && [file exists $f] && [LitTfa $f] eq [lrange $D 2 7]} "code $c ; [string range $s end-150 end]"
foreach {tag args} {
    "début > fin" {-frompos 20 -topos 10} "position 0" {-frompos 0 -topos 10} "position négative" {-frompos -5 -topos 10} "après la fin" {-frompos 10 -topos 999999}
    "non numérique" {-frompos abc -topos 10} "sans -topos" {-frompos 10 -format tfa} "séquence inconnue" {-fromseq inconnue -toseq 4} "séquence 0" {-fromseq 0 -toseq 4} "format inconnu" {-frompos 1 -topos 10 -format pdf} "clé inconnue" {-from 1 -to 10}
} {
    file delete $Tmp/non.tfa
    lassign [Lance 60 msacut d.tfa {*}$args -outfile $Tmp/non.tfa] c s
    V "msacut, $tag : refusé avec un message" {$c ni {0 124} && [string match "*rror*" $s] && [SansErreur $s] && ! [file exists $Tmp/non.tfa]} "code $c ; [string range $s end-200 end]"
}

puts "=== msaconvert : chaque format, puis retour en FASTA"
foreach fmt {msf aln xml ord fasta fa macsim macsims} {
    set ext [dict get {msf msf aln aln xml xml ord ord fasta tfa fa tfa macsim xml macsims xml} $fmt]
    set f $Tmp/c_$fmt.$ext
    lassign [Lance 180 msaconvert d.tfa -format $fmt -outfile $f] c s
    V "$fmt : écrit" {$c == 0 && [file exists $f] && [file size $f] > 1000 && [SansErreur $s]} "code $c ; $s"
    if {! [file exists $f]} continue
    set g $Tmp/r_$fmt.tfa
    lassign [Lance 180 msaconvert $f -format tfa -outfile $g {*}[expr {$ext eq "ord" ? {-instance 1} : ""}]] c s
    V "$fmt : mêmes noms et séquences" {[file exists $g] && [LitTfa $g] eq [SansVides $D]} "code $c ; $s"
}
foreach {tag args} {"fichier absent" {nexiste.tfa -format tfa} "sans format" {d.tfa -outfile x.tfa} "format inconnu" {d.tfa -format pdf} "sans argument" {} "ORD sans -instance" {c_ord.ord -format tfa} "ORD, instance inconnue" {c_ord.ord -format tfa -instance 99}} {
    lassign [Lance 60 msaconvert {*}$args] c s
    V "msaconvert, $tag : message" {$c != 124 && [regexp -nocase {error|usage} $s] && [SansErreur $s]} "code $c ; [string range $s end-200 end]"
    if {$args ne ""} {V "msaconvert, $tag : code de sortie d'erreur" {$c != 0} "code $c"}
}

puts "=== petits fichiers, noms et chemins"
set Fic [Genere "$Tmp/petits"]
foreach k {s1 s2 unecol adn noms vide30} {
    set g $Tmp/p_$k.aln
    lassign [Lance 90 msaconvert [dict get $Fic $k] -format aln -outfile $g] c s
    V "$k en ALN" {$c == 0 && [file exists $g] && [SansErreur $s]} "code $c ; $s"
    lassign [Lance 90 msaconvert $g -format tfa -outfile $Tmp/p_$k.tfa] c s
    V "$k en ALN puis FASTA" {[file exists $Tmp/p_$k.tfa] && [LitTfa $Tmp/p_$k.tfa] eq $Contenu($k)} "code $c ; $s"
}
foreach k {vide texte sansnom fauxord xmlcoupe} {
    lassign [Lance 60 msaconvert [dict get $Fic $k] -format aln -outfile $Tmp/q_$k.aln {*}[expr {$k eq "fauxord" ? {-instance 1} : ""}]] c s
    V "fichier fautif $k : se termine, sans erreur Tcl brute" {$c != 124 && ! [string match "tué*" $c] && [SansErreur $s]} "code $c ; [string range $s end-200 end]"
}
file mkdir "$Tmp/avec espace"
file copy $Src "$Tmp/avec espace/mon ali.tfa"
lassign [Lance 60 msaconvert "$Tmp/avec espace/mon ali.tfa" -format aln -outfile $Tmp/esp.aln] c s
V "chemin avec des espaces" {[file exists $Tmp/esp.aln]} "code $c ; $s"

foreach {p args sortie} [list msaconvert {{avec espace/mon ali.tfa} -format=tfa -outfile {avec espace/sor tie.tfa}} "avec espace/sor tie.tfa" \
    msacut {{avec espace/mon ali.tfa} -frompos 1 -topos end -outfile = {avec espace/cut a=b.tfa}} "avec espace/cut a=b.tfa"] {
    lassign [Lance 60 $p {*}$args] c s
    V "$p, entrée et sortie avec espaces et =" {$c == 0 && [file exists $Tmp/$sortie] && [LitTfa $Tmp/$sortie] eq [SansVides $D]} "code $c ; $s"
}
lassign [Lance 60 msainfo "avec espace/mon ali.tfa" -type seq -format text -outfile "avec espace/info a.txt"] c s
V "msainfo, espaces" {$c == 0 && [file exists "$Tmp/avec espace/info a.txt"]} "code $c ; $s"
foreach f {tfa msf aln xml ord} {
    lassign [Lance 60 msaconvert d.tfa -format $f -outfile $Tmp/absent/x.$f] c s
    V "msaconvert, $f impossible à écrire : message et code d'erreur" {$c == 1 && [string match "*can not be written*" $s] && [SansErreur $s]} "code $c ; $s"
}
foreach {p args} {msainfo {nexiste.tfa -type all} msainfo {d.tfa -type all -format pdf} msainfo {d.tfa -format text} viewtree nexiste.ph msacut {nexiste.tfa -frompos 1 -topos 2}} {
    lassign [Lance 60 $p {*}$args] c s
    V "$p $args : code d'erreur" {$c == 1 && [SansErreur $s]} "code $c ; $s"
}

puts "=== ordalie project <dossier>"
# messages notés au lieu d'attendre OK ; chemin relatif avec un espace
Ecrit $Tmp/projet.tcl {
    rename source source0
    proc source args {uplevel 1 [list source0 {*}$args]; if {[string match *ordali_source.tcl $args]} {proc ::FaireLire {m args} {puts "MESSAGE [string map {\n { }} $m]"}}}
    set argv [list project "mon projet"]; set argc 2; set argv0 $env(ORDALIDIR)/src/ordali.tcl
    source0 $argv0
    puts "BOUTONS [lmap c [winfo children .opjt.ffiles] {$c cget -text}]"
    CreateSummaryProject
    exit
}
file mkdir "$Tmp/mon projet"
file copy $Src "$Tmp/mon projet/d un.tfa"
Ecrit "$Tmp/mon projet/note.txt" "bonjour\n"
foreach fois {création réouverture} {
    catch {exec timeout 150 $Wish $Tmp/projet.tcl < /dev/null 2>@1} s
    V "projet, $fois" {[string match "*BOUTONS {d un}*" $s] && [SansErreur $s] && [string match "*MESSAGE*note.txt*" $s] == ($fois eq "création")} $s
    V "projet, $fois : ORD et résumé écrits" {[file exists "$Tmp/mon projet/ord/d un.ord"] && [file exists "$Tmp/mon projet/Web/d un.html"]}
    file delete "$Tmp/mon projet/Web/d un.html"
}

puts "=== msainfo"
foreach fmt {text html} {
    set f $Tmp/info.$fmt
    lassign [Lance 300 msainfo d.tfa -type all -format $fmt -outfile $f] c s
    V "msainfo $fmt : écrit" {$c == 0 && [file exists $f] && [SansErreur $s]} "code $c ; [string range $s end-200 end]"
    if {[file exists $f]} {
	set t [Lire $f]
	V "msainfo $fmt : toutes les séquences" {[lmap {n q} $D {expr {[string first $n $t] >= 0 ? [continue] : $n}}] eq ""} [lmap {n q} $D {expr {[string first $n $t] >= 0 ? [continue] : $n}}]
    }
}
foreach k {s1 s2 unecol adn} {
    lassign [Lance 120 msainfo [dict get $Fic $k] -type all -format text -outfile $Tmp/i_$k.txt] c s
    V "msainfo $k" {$c == 0 && [file exists $Tmp/i_$k.txt] && [SansErreur $s]} "code $c ; [string range $s end-250 end]"
}

puts "=== viewtree, viewpdb : la fenêtre s'ouvre (arrêt par le test)"
proc Fenetre {prog arg motif} {
    set p [exec $::Wish $::Tmp/bin/$prog $arg < /dev/null > $::Tmp/w.log 2> $::Tmp/w2.log &]; set ok 0; set l ""
    for {set i 0} {$i < 60 && ! $ok} {incr i} {
	after 500
	catch {exec xwininfo -root -tree} l
	if {[regexp -nocase $motif $l]} {set ok 1}
	if {! [file exists /proc/$p]} break
    }
    set vivant [file exists /proc/$p]
    catch {exec kill $p}
    return [list $ok $vivant "[Lire $::Tmp/w.log][Lire $::Tmp/w2.log]" $l]
}
lassign [Fenetre viewtree $Test/D_maj.ph {tree|arbre}] ok viv s l
V "viewtree D_maj.ph" {$ok && $viv && [SansErreur $s]} "$s [expr {$ok ? {} : $l}]"
lassign [Fenetre viewpdb $Test/1il2.pdb {structure|viewer|3D|ordogl}] ok viv s l
V "viewpdb 1il2.pdb" {$ok && $viv && [SansErreur $s]} "$s [expr {$ok ? {} : $l}]"
foreach p {viewtree viewpdb} {
    lassign [Lance 40 $p nexiste.xyz] c s
    V "$p, fichier absent : message et fin" {$c != 124 && [SansErreur $s]} "code $c ; [string range $s end-150 end]"
}

puts "=== ordalie"
lassign [Lance 40 ordalie help] c s
V "help" {$c == 0 && [string match "*-threshold*" $s]} "code $c"
lassign [Lance 40 ordalie puts expr 6*7] c s
V "puts expr 6*7" {$c == 0 && [lindex [split [string trim $s] \n] end] eq "42"} "code $c ; $s"
file delete -force $Tmp
puts "BILAN : $Echecs échec(s)"
exit [expr {$Echecs ? 1 : 0}]
