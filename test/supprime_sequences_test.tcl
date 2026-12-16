# "Delete sequences" (menu Sequences) et identité des séquences par instance (2026-12-15).
#  1 refus : mode interdit, rien de sélectionné, tout sélectionné, Cancel ; entrée du menu
#  2 suppression : plus aucune trace du nom en mémoire (noms, features, PCI, infos, groupes, annotations) ; autres
#    instances inchangées ; arbre gardé, feuille grisée et non sélectionnable ; overview à jour
#  3 Reset : tout revient (empreinte identique), arbre et viewer 3D compris
#  4 nom libéré : séquence ajoutée, renommée avec le nom supprimé, avant ET après Overwrite + aller-retour ;
#    chaque instance garde sa propre fiche ; l'arbre garde l'étiquette d'origine
#  5 structures : une chaîne de 1NYR puis l'autre, objets du viewer, structure partagée jamais détruite ; structure
#    ajoutée, supprimée puis enregistrée : détruite
#  6 presse-papiers : coller dans une autre instance une séquence qu'elle n'a pas, copie name__k
#  7 "Create new", "Leave without saving" ; fichier ORD relu identique
# Usage : tclsh8.6 test/supprime_sequences_test.tcl [numéro d'instance]
set N [expr {$argc ? [lindex $argv 0] : 7}]
set argv [list $N]
source [file join [file dirname [file normalize [info script]]] phase3 commun.tcl]
proc Q {s} {W::ask $s}
# réponse au prochain tk_dialog (les réponses non utilisées sont oubliées)
proc Rep {n} {Q "dict set ::probe::Answers tk_dialog $n"}
proc Choisit {Ln} {
    Q "ClearSelectionNoms; set ::PosInitNom 1.0; foreach n {$Ln} {SelectNomSeq ctr \[expr {\[lsearch \[lmap x \$::LNOrdali {string trim \$x}\] \$n\]+1}\].0}"
}
proc Selection {} {Q {lmap n [SequencesSelectionnees] {string trim $n}}}
proc Supprime {Ln {rep 0}} {
    Choisit $Ln
    V "sélection de $Ln" {[lsort [Selection]] eq [lsort $Ln]} [Selection]
    Rep $rep
    return [F "Delete sequences $Ln (réponse $rep)" DeleteSequences]
}
proc Instance {m {rep 0}} {
    Rep $rep
    F "instance $m (réponse $rep)" "\$::WOrdali(combomac) set {$m}; ActionInstance choose"
}
proc Overwrite {} {F "Overwrite" {ActionInstance overwrite}}
proc Present {n} {Q "expr {{$n} in \[NomsAffichesTrim\]}"}
# variables globales où le nom apparaît encore comme clé ou comme élément
proc Traces {n} {
    Q "set ::nomcherche {$n}"
    Q {
	set r {}
	foreach g [info globals] {
	    if {$g in {nomcherche n errorInfo errorCode argv TexteDuLog SeqsSupprimees InfosSeqsHors Abr Ovw OvwORD env Defauts PMMLS _ RowsNum} || [string match "probe*" $g] || [string match "tk_*" $g] || [string match "auto*" $g]} {continue}
	    upvar #0 $g v
	    if {[array exists v]} {
		foreach k [array names v] {
		    if {$nomcherche in [split $k ,]} {lappend r "$g\($k)"; break}
		    if {[catch {llength $v($k)} l]} {continue}
		    if {$l < 2000 && ($nomcherche eq $v($k) || $nomcherche in $v($k))} {lappend r "$g\($k)="; break}
		}
	    } elseif {[info exists v] && ! [catch {llength $v}] && $nomcherche in [lmap x $v {string trim $x}]} {
		lappend r $g
	    }
	}
	set r
    }
}
proc Etat {} {Q ::P3::Empreinte}
proc Infos {n} {Q "InfosEnMemoire {$n}"}
proc Fiche {m n} {Q "\$::db eval {select si.pk_seqinfo, si.access, si.description from ln_snapshot_seqali l join seqali s on s.pk_seqali=l.pk_seqali join seqinfo si on si.pk_seqinfo=s.pk_seqinfo where l.pk_snap=$m and s.seqname='$n'}"}
# fenêtre "Edit Seq. information" : renomme n en m
proc Renomme {n m} {
    Choisit $n
    F "Edit Seq. information de $n" SequencesInformation
    Q "set ::TEdit(seqname) {$m}"
    return [F "fermeture avec le nom $m" {CloseInfoSeq .infoseq}]
}
proc NomDe {n} {Q "set ::TDesSeqnames($n)"}
proc Ajoute {nom seq} {
    set f [file join $::Tmp aj_$nom.tfa]
    set o [open $f w]; puts $o ">$nom\n$seq"; close $o
    F "fenêtre Add sequences from file" {AjouteSequenceOrPDB seqfile}
    Q "set ::TAddS(SeqFileIn) {$f}; set ::TAddS(Align) 0; set ::TAddS(CopySkip) 1; set ::TAddS(Position) end"
    F "ajout de $nom" {.was.fbut.ok invoke}
    V "$nom ajoutée" {[Present $nom]}
}
proc Feuille {A n} {
    Q "set c \$::Abr($A,PAD); set i \[\$c find withtag {feuille-$n}\]; if {\$i eq {}} {list absente} {list \[string trim \[\$c itemcget \$i -text\]\] \[\$c itemcget \$i -fill\]}"
}
proc Choix {A} {Q "\$::Abr($A,CbLTag) cget -values"}
proc Viewer {} {
    Q "probe::answer tk_messageBox ok"
    F "ouverture du viewer" VisualiseStructure
    for {set i 0} {$i < 100 && ! [Q {winfo exists .ordogl}]} {incr i} {after 200}
    after 1000
}
# boutons d'objets montrés par le viewer
proc Boutons {} {
    Q {lsort [concat {*}[lmap f [winfo children $::pgl(frObjc)] {lmap b [winfo children $f] {expr {[string match "*.bto*" $b] ? [string trim [$b cget -text]] : [continue]}}}]]}
}
proc Objets {mol} {Q "lsort \[$mol _ListeObjets\]"}

if {[catch {
    set ORD $Test/T_tutorial_maj.ord
    Start $ORD
    set M2 {M2 - macsims alignment}; set M4 {M4 - mito-extended}; set M1 {M1 - original alignment}
    V "instance de départ M4" {[Q MacCourant] == 4}
    set A 3 ; set A2 1
    set Noms4 [Q NomsAffichesTrim]
    # séquence ordinaire, dans l'arbre, présente aussi dans M2, avec des features
    set X [Q "set r {}; foreach n \[NomsAffichesTrim\] {if {\$n ni \$::ListePDB && \$n in \$::Abr($A,LSeq) && \$n in \$::Abr($A2,LSeq) && \[llength \[array names ::TabSF \"\$n,*\"\]\] > 2} {lappend r \$n}}; set r"]
    set X1 [lindex $X 3]; set X2 [lindex $X 10]; set X3 [lindex $X 20]
    puts "séquences : $X1 $X2 $X3"
    set E2 [Q "MiseAJourMac x {$M2}; ::P3::Empreinte"]
    set E1 [Q "MiseAJourMac x {$M1}; ::P3::Empreinte"]
    Q "MiseAJourMac x {$M4}"
    set E4 [Etat]

    puts "\n--- 1. refus"
    V "entrée du menu" {[Q {set m [lindex [winfo children .] 0]; set r 0; foreach w [info commands .*] {if {[catch {winfo class $w} c] || $c ne "Menu"} continue; for {set i 0} {$i <= [$w index end]} {incr i} {if {[$w type $i] eq "command" && [$w entrycget $i -label] eq "Delete sequences" && [$w entrycget $i -command] eq "DeleteSequences"} {set r 1}}}; set r}]}
    Q ClearSelectionNoms
    set r [F "sans sélection" DeleteSequences]
    V "message" {[string match "*select the sequences*" [Dialogues $r]]} [Dialogues $r]
    Choisit $Noms4
    set r [F "toutes les séquences" DeleteSequences]
    V "refusé" {[string match "*can't delete all*" [Dialogues $r]]} [Dialogues $r]
    Supprime $X1 1
    V "Cancel : rien ne change" {[Etat] eq $E4 && ! [Q VueEditee]}
    Choisit $X1
    F "mode cluster" {ChangeMode cluster}
    set r [F "en mode cluster" DeleteSequences]
    V "refusé" {[string match "*leave the current mode*" [Dialogues $r]]} [Dialogues $r]
    F "sortie" {ChangeMode ordali}
    Q {set ::NomSeqSel {}}

    puts "\n--- 2. suppression"
    # annotation sur X1 et une autre, et sur X1 seule ; PCI ; overview
    Q "lappend ::AnnoMac \[list 9001 deux red {{$X1 5 10} {$X3 5 10}}\] \[list 9002 une blue {{$X1 20 30}}\]"
    F "PCI" {CalculeLesPCIDuMac}
    F "overview" AfficheOverview
    set h0 [Q {set ::Ovw(O1,Height)}]
    set inf1 [Infos $X1]
    set lab1 [Feuille $A $X1]
    Q "set ::Abr($A,DoTagLeaf) 1; set ::Abr($A,LeafSel) $X1"
    F "tag de la feuille $X1" "ModeTagLeaf $A"
    Supprime [list $X1 $X2]
    Inv "après suppression"
    V "absentes" {! [Present $X1] && ! [Present $X2]}
    V "instance modifiée" {[Q VueEditee]}
    foreach n [list $X1 $X2] {V "aucune trace de $n en mémoire" {[Traces $n] eq ""} [Traces $n]}
    V "PCI des autres gardés" {[Q PCIDisponibles] && [Q {llength [array names ::TDesPCI]}] == ([llength $Noms4]-2)**2} [Q {llength [array names ::TDesPCI]}]
    set pc [Q "set ::TDesPCI($X3,[lindex $X 5])"]
    V "PCI inchangés par rapport à un recalcul" {[Q "CalculeLesPCIDuMac; set ::TDesPCI($X3,[lindex $X 5])"] eq $pc}
    V "annotation partagée réduite, annotation de $X1 seule retirée" {[Q {lmap a $::AnnoMac {expr {[lindex $a 0] > 9000 ? [lindex $a 3] : [continue]}}}] eq [list [list [list $X3 5 10]]]} [Q {set ::AnnoMac}]
    V "overview redessinée" {[Q {set ::Ovw(O1,Height)}] == $h0-2} "$h0 -> [Q {set ::Ovw(O1,Height)}]"
    V "feuille gardée, même étiquette, grise" {[Feuille $A $X1] eq [list [lindex $lab1 0] gray60]} "$lab1 -> [Feuille $A $X1]"
    V "feuille plus proposée" {$X1 ni [Choix $A] && $X2 ni [Choix $A] && $X3 in [Choix $A]}
    V "feuille sélectionnée remplacée" {[Q "set ::Abr($A,LeafSel)"] ni [list $X1 $X2]}
    V "cadre du tag enlevé" {[Q "\$::Abr($A,PAD) itemcget Rfeuille-$X1 -width"] == 0}
    V "arbre de M2 inchangé" {$X1 in [Choix $A2] && [lindex [Feuille $A2 $X1] 1] ne "gray60"} [Feuille $A2 $X1]
    foreach c {"show clusters" "phylum"} k {ShClusters Phylum} p {PeintParClusters PeintParPhylum} {
	Q "set ::Abr($A,$k) 1"; F "$c" "$p $A"
	V "$c : feuille toujours grise" {[lindex [Feuille $A $X1] 1] eq "gray60"}
	Q "set ::Abr($A,$k) 0"; F "$c off" "$p $A"
	V "$c off : feuille toujours grise" {[lindex [Feuille $A $X1] 1] eq "gray60"}
    }
    set t0 [Q "set ::Abr($A,TypeTree)"]
    foreach t {radial dendrogram} {
	Q "set ::Abr($A,TypeTree) $t"; F "arbre $t" "OnReDessineArbre $A"
	V "$t : grise" {[lindex [Feuille $A $X1] 1] eq "gray60"} [Feuille $A $X1]
    }
    Q "set ::Abr($A,TypeTree) $t0"; F "arbre $t0" "OnReDessineArbre $A"

    puts "\n--- 3. Reset"
    F "Reset" {ActionInstance reset}
    Inv "après Reset"
    Same "M4 après Reset" $E4 [Etat]
    V "infos de $X1 identiques" {[lsort -stride 2 [dict remove [Infos $X1] {TDesCompos {}}]] eq [lsort -stride 2 [dict remove $inf1 {TDesCompos {}}]]} "[lmap {k v} [Infos $X1] {expr {[dict exists $inf1 $k] && [dict get $inf1 $k] eq $v ? [continue] : [list $k $v [expr {[dict exists $inf1 $k] ? [dict get $inf1 $k] : {absent}}]]}}]"
    V "feuille normale et proposée" {[Feuille $A $X1] eq $lab1 && $X1 in [Choix $A]} [Feuille $A $X1]
    V "plus de suppression en attente" {! [Q {array exists ::SeqsSupprimees}]}
    F "fermeture overview" {DetruitOverview 1}

    puts "\n--- 4. nom libéré"
    set seqY MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKVKALPDAQFEVVHSLAKWKRQTLGQHDFSAGEGLYTHMKALRPDEDRL
    set acc1 [Q "set ::TDesAccess($X1)"]
    Supprime $X1
    Ajoute Q5T160 $seqY
    set r [Renomme Q5T160 $X1]
    V "renommage accepté tout de suite" {[NomDe Q5T160] eq $X1 && [Dialogues $r] eq ""} [Dialogues $r]
    Overwrite
    Instance $M1; Instance $M4
    Inv "M4 après aller-retour"
    V "$X1 est la nouvelle séquence (accession Q5T160)" {[Present $X1] && ! [Present Q5T160] && [Q "set ::TDesAccess($X1)"] eq "Q5T160"} [Q "set ::TDesAccess($X1)"]
    V "ses résidus" {[Q "string map {. {} - {} { } {}} \$::Sequences($X1)"] eq $seqY}
    V "base : une fiche par séquence" {[lindex [Fiche 4 $X1] 1] eq "Q5T160" && [lindex [Fiche 1 $X1] 1] eq $acc1 && [lindex [Fiche 4 $X1] 0] != [lindex [Fiche 1 $X1] 0]} "[Fiche 4 $X1] / [Fiche 1 $X1]"
    V "pas de features héritées" {[Q "array names ::TabSF {$X1,*}"] eq ""} [Q "array names ::TabSF {$X1,*}"]
    V "arbre : étiquette d'origine, grise, pas proposée" {[Feuille $A $X1] eq [list [lindex $lab1 0] gray60] && $X1 ni [Choix $A]} [Feuille $A $X1]
    Q "set ::Abr($A,TAff) Accession"; F "étiquettes = accession" "ChangeLabelTree $A"
    V "arbre : accession d'origine" {[lindex [Feuille $A $X1] 0] eq $acc1} [Feuille $A $X1]
    Instance $M2
    V "M2 : $X1 d'origine" {[Q "set ::TDesAccess($X1)"] eq $acc1}
    Same "M2 inchangée" $E2 [Etat]
    V "M2 affichée : l'arbre de M4 garde ses étiquettes" {[lindex [Q "OnReDessineArbre $A; NomAffiche $A $X1"] 0] eq $acc1}
    Instance $M4
    # l'information modifiée ne va que dans la bonne fiche
    Choisit $X1
    F "Edit Seq. information de $X1" SequencesInformation
    Q {$::TEdit(tdes) delete 1.0 end; $::TEdit(tdes) insert end "description de l'ajout"}
    F "fermeture" {CloseInfoSeq .infoseq}
    V "description dans la fiche de M4 seulement" {[lindex [Fiche 4 $X1] 2] eq "description de l'ajout" && [lindex [Fiche 1 $X1] 2] ne "description de l'ajout"} "[Fiche 4 $X1]"

    puts "\n--- 4b. nom libéré après Overwrite et aller-retour"
    Supprime $X2
    Overwrite
    Instance $M1; Instance $M4
    Ajoute Q99999 ${seqY}KKKK
    set r [Renomme Q99999 $X2]
    V "renommage accepté" {[NomDe Q99999] eq $X2 && [Dialogues $r] eq ""} [Dialogues $r]
    set r [Renomme $X3 $X2]
    V "nom d'une séquence de l'instance toujours refusé" {[NomDe $X3] eq $X3 && [string match "*already exists*" [Dialogues $r]]} [Dialogues $r]
    set r [Ajoute Q88888 ${seqY}AAAA]
    Overwrite
    Instance $M1; Instance $M4
    V "noms uniques dans l'instance" {[llength [lsort -unique [Q NomsAffichesTrim]]] == [llength [Q NomsAffichesTrim]]}
    # même séquence remise depuis un fichier : elle retrouve sa fiche
    Supprime $X3
    set s3 [Q "\$::db eval {select seqori from seqinfo where seqname='$X3'}"]
    Ajoute $X3 $s3
    V "$X3 ajoutée à nouveau : ses informations d'origine" {[Q "lindex \$::PkSeqinfo($X3) 0"] == [lindex [Fiche 1 $X3] 0] && [Q "set ::TDesAccess($X3)"] eq [lindex [Fiche 1 $X3] 1]}
    Instance $M1 2 ; Instance $M4
    V "Leave without saving : $X3 revenue avec ses features" {[Present $X3] && [Q "llength \[array names ::TabSF {$X3,*}\]"] > 2} "[Present $X3] [Q "array names ::TabSF {$X3,*}"] ; [Q {list [MacCourant] [VueEditee]}]"

    puts "\n--- 5. structures"
    set L [Q {set ::ListePDB}]
    V "structures de M4 : 1NYR A et B" {{PDB_1NYR_A} in $L && {PDB_1NYR_B} in $L} $L
    Viewer
    set o0 [Objets 1NYR]; set b0 [Boutons]
    V "objets des deux chaînes" {[lsearch $o0 *1NYRA] >= 0 && [lsearch $o0 *1NYRB] >= 0} $o0
    Q {set ::Mol3dCou 1NYR}
    Supprime PDB_1NYR_A
    Inv "chaîne A supprimée"
    set b1 [Boutons]
    V "boutons de la chaîne A partis, ceux de B restés" {[lsearch $b1 *1NYRA] < 0 && [lsearch $b1 *1NYRB] >= 0} $b1
    V "objets de A éteints" {[Q {lsearch [lmap o [1NYR _ListeObjets] {expr {[string match *1NYRA $o] ? [1NYR _EtatDeObjet $o] : [continue]}}] 1}] < 0}
    V "liste Quick mapping sans A" {[Q {lsearch $::ListeMol3dObjets *1NYRA}] < 0 && [Q {llength $::ListeMol3dObjets}] > 0} [Q {set ::ListeMol3dObjets}]
    F "tous les objets allumés" TousObjetsOn
    V "A toujours éteint" {[Q {lsearch [lmap o [1NYR _ListeObjets] {expr {[string match *1NYRA $o] ? [1NYR _EtatDeObjet $o] : [continue]}}] 1}] < 0}
    Supprime PDB_1NYR_B
    V "1NYR sortie du viewer, les autres restent" {[lsearch [Boutons] *1NYR*] < 0 && [llength [Boutons]] > 0 && {1NYR} ni [Q {set ::Liste3dMol}]} [Boutons]
    V "molécule courante" {[Q {set ::Mol3dCou}] ne "1NYR"}
    F "redessin" {$::pgl(wogl) postredisplay; update}
    F "Reset" {ActionInstance reset}
    V "viewer : tout est revenu" {[Boutons] eq $b0} "[Boutons]"
    Supprime [list PDB_1NYR_A PDB_1NYR_B]
    Overwrite
    V "structure gardée (autres instances)" {[Q {expr {"::1NYR" in [info class instances Structure]}}] && [Objets 1NYR] eq $o0}
    V "toujours absente du viewer" {[lsearch [Boutons] *1NYR*] < 0}
    Supprime [Q {set ::ListePDB}]
    V "plus de structure : viewer fermé" {! [Q ViewerOuvert]}
    F "Reset" {ActionInstance reset}
    Viewer
    V "viewer rouvert sans 1NYR" {[lsearch [Boutons] *1NYR*] < 0 && [llength [Boutons]] > 0}
    F "fermeture" QuitteViandox
    Instance $M2
    Viewer
    V "M2 : objets de 1NYR" {! [Q {expr {"PDB_1NYR_A" in $::ListePDB}}] || [lsearch [Boutons] *1NYRA] >= 0} [Boutons]
    F "fermeture" QuitteViandox
    Instance $M4
    # structure propre à cette instance : 1IL2, ajoutée, puis supprimée
    F "fenêtre Add structure from file" {AjouteSequenceOrPDB pdbfile}
    Q "set ::TAddS(StrucFileIn) {[file join $Test 1il2.pdb]}; set ::TAddS(chnType) all; set ::TAddS(Align) 0; set ::TAddS(CopySkip) 1; set ::TAddS(Position) end"
    F "ajout de 1IL2" {.was.fbut.ok invoke}
    set L [Q {lsearch -all -inline $::ListePDB *1IL2*}]
    V "chaînes de 1IL2" {[llength $L] > 1} $L
    Overwrite
    Viewer
    V "objets de 1IL2" {[lsearch [Boutons] *1IL2*] >= 0}
    Supprime [lindex $L 0]
    Overwrite
    set c [string index [lindex $L 0] end]
    V "chaîne $c de 1IL2 : objets détruits, les autres gardés" {[lsearch [Objets 1IL2] *1IL2$c] < 0 && [llength [Objets 1IL2]] > 0} [Objets 1IL2]
    Supprime [lrange $L 1 end]
    Overwrite
    V "1IL2 détruite" {! [Q {expr {"::1IL2" in [info class instances Structure]}}] && ! [Q {info exists ::HashPDB(1IL2)}]}
    Inv "après destruction"
    F "redessin" {$::pgl(wogl) postredisplay; update}
    F "fermeture du viewer" QuitteViandox

    puts "\n--- 6. presse-papiers"
    # X2 d'origine (de M2) collée dans M4, où ce nom est celui d'une autre séquence ; X4 supprimée de M4
    set X4 [lindex $X 25]
    Supprime $X4
    Overwrite
    Instance $M2
    set i4 [Infos $X4]; set pk4 [Q "lindex \$::PkSeqinfo($X4) 0"]
    Q {set ::BufferSeq {}}
    Choisit [list $X2 $X4]
    F "Copy dans M2" CopyLesNoms
    Instance $M4
    Choisit $X3
    F "Paste dans M4" PasteLesNoms
    Inv "après Paste"
    V "$X4 collée avec ses informations et sa fiche" {[Present $X4] && [Q "lindex \$::PkSeqinfo($X4) 0"] == $pk4 && [Q "set ::TDesAccess($X4)"] eq [dict get $i4 {TDesAccess {}}]}
    set k [Q "lsearch -inline \[NomsAffichesTrim\] ${X2}__*"]
    V "$X2 collée sous un autre nom ($k), informations de M2" {$k ne "" && [Q "set ::TDesAccess($k)"] eq [lindex [Fiche 1 $X2] 1]}
    Overwrite
    Instance $M1; Instance $M4
    Inv "après Paste et aller-retour"
    V "copie relue" {[Present $k] && [Q "set ::TDesAccess($k)"] eq [lindex [Fiche 1 $X2] 1] && [Q "set ::TDesSeqnames($k)"] eq $k}
    # couper / coller dans l'instance garde les features
    set f3 [Q "lsort \[array names ::TabSF {$X3,*}\]"]
    Choisit $X3
    Rep 0
    F "Cut $X3" CutLesNoms
    V "Cut : nom toujours réservé" {[Q "info exists ::TDesSeqnames($X3)"]}
    Choisit $X4
    F "Paste" PasteLesNoms
    V "features gardées" {[Present $X3] && [Q "lsort \[array names ::TabSF {$X3,*}\]"] eq $f3}
    # copier, supprimer, coller
    Choisit $X3
    F "Copy $X3" CopyLesNoms
    Supprime $X3
    Choisit $X4
    F "Paste" PasteLesNoms
    F "conservation après collage" {ChangeMode conservation; set ::Cons(Method) Threshold; set ::Cons(Title) colle; LanceCalculConservation; QuitteModeConservation $::FrmBouton.cons}
    V "Copy, Delete, Paste : features et fiche" {[Present $X3] && [Q "lsort \[array names ::TabSF {$X3,*}\]"] eq $f3 && [Q "lindex \$::PkSeqinfo($X3) 0"] == [lindex [Fiche 1 $X3] 0]}
    Overwrite

    puts "\n--- 7. nouvelle instance, fichier"
    set X5 [lindex $X 30]
    Supprime $X5
    set n0 [Q {llength [LesMacs]}]
    F "New instance" {SauveLeMac 1 "sans X5" "essai"}
    V "nouvelle instance sans $X5" {[Q {llength [LesMacs]}] == $n0+1 && ! [Present $X5] && ! [Q VueEditee]}
    V "arbre de M4 : $X5 à nouveau normale" {$X5 in [Choix $A] && [lindex [Feuille $A $X5] 1] ne "gray60"} [Feuille $A $X5]
    Instance $M4
    V "M4 garde $X5" {[Present $X5]}
    # (les objets 3D ont été créés par le viewer, à la partie 5)
    set sansobj {{k v} {expr {! [string match "objets *" $k]}}}
    Same "M1 inchangée" [dict filter $E1 script {*}$sansobj] [dict filter [Q "MiseAJourMac x {$M1}; ::P3::Empreinte"] script {*}$sansobj]
    Q "MiseAJourMac x {$M4}"
    # suppression non enregistrée au moment de sauver : elle est enregistrée avec le fichier
    Supprime $X5
    set ord [file join $Tmp s.ord]
    F "fichier ORD" [list SauveLAlignement ORD $ord]
    set E [Q ::P3::EmpreinteFichier]
    set sup [Q "lsort \$::Abr($A,Supprimees)"]
    Stop
    Start $ord
    Inv "ORD relu"
    set Er [Q ::P3::EmpreinteFichier]
    V "mêmes instances" {[dict keys $E] eq [dict keys $Er]}
    foreach m [dict keys $E] {
	# coordonnées des arbres : dépendent de la taille de la fenêtre
	set a [dict filter [dict get $E $m] script {k v} {expr {! [string match "arbre *" $k]}}]
	set b [dict filter [dict get $Er $m] script {k v} {expr {! [string match "arbre *" $k]}}]
	Same "relu : $m" $a $b
    }
    V "feuilles supprimées relues, grises" {[Q "lsort \$::Abr($A,Supprimees)"] eq $sup && [lindex [Feuille $A $X1] 1] eq "gray60" && $X1 ni [Choix $A]} $sup
    V "étiquette d'origine relue" {[lindex [Feuille $A $X1] 0] eq $acc1} [Feuille $A $X1]
    F "fermeture du fichier" {FermeFichier nosave}
    V "plus rien en mémoire" {! [Q {info exists ::PkSeqinfo}] && ! [Q {info exists ::InfosSeqsHors}] && ! [Q {info exists ::SeqsSupprimees}]}
} err]} {
    V "déroulement du test" 0 "$err\n$::errorInfo"
}
Stop
Fin
