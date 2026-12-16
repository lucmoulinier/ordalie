# Petits fichiers d'alignement pour les cas limites, écrits dans un dossier temporaire.
#   Genere dossier -> dict étiquette -> fichier ; Contenu(étiquette) = {nom séquence ...} attendus à l'ouverture
proc Ecrit {f txt {enc utf-8}} {
    set o [open $f w]; fconfigure $o -translation binary
    puts -nonewline $o [encoding convertto $enc $txt]; close $o
    return $f
}
# famille de n séquences : base mutée de façon reproductible, sans gap sauf demande
proc Famille {n {lg 60} {prefixe seq}} {
    set base "MKTAYIAKQRQISFVKSHFSRQLEERLGLIEVQAPILSRVGDGTQDNLSGAEKAVQVKVKALPDAQFEVVHSLAKWKRQTLGQHDFSAGEGLYTHMKALRPDEDRL"
    while {[string length $base] < $lg} {append base $base}
    set base [string range $base 0 $lg-1]
    set aa ACDEFGHIKLMNPQRSTVWY
    set g 12345
    set L {}
    for {set i 1} {$i <= $n} {incr i} {
	set s $base
	for {set k 0} {$k < $lg*($i-1)/(2*$n)} {incr k} {
	    set g [expr {($g*1103515245+12345) % 2147483648}]
	    set p [expr {($g/65536) % $lg}]
	    set s [string replace $s $p $p [string index $aa [expr {($g/131) % 20}]]]
	}
	lappend L $prefixe$i $s
    }
    return $L
}
proc Tfa {L {fin "\n"}} {
    set t ""
    foreach {n s} $L {append t ">$n$fin"; foreach m [regexp -all -inline {.{1,60}} $s] {append t $m$fin}}
    return $t
}
proc Genere {dir} {
    global Contenu
    file mkdir $dir
    array unset Contenu
    foreach n {1 2 3 4 8} {set Contenu(s$n) [Famille $n]}
    set Contenu(unecol) {a1 M a2 M a3 L a4 I}
    set Contenu(dixcol) [Famille 4 10]
    set Contenu(identiques) [concat {*}[lmap i {1 2 3 4 5} {list id$i [lindex [Famille 1] 1]}]]
    # longueurs toutes égales mais gaps ; colonne entièrement vide ; première et dernière colonnes
    set L {}
    foreach {n s} [Famille 6] {lappend L $n [string range $s 0 19].[string range $s 20 end]}
    set Contenu(colgap) $L
    # séquence sans résidu dans les colonnes 1 à 30
    set L [Famille 5]; lset L 3 [string repeat . 30][string range [lindex $L 3] 30 end]; set Contenu(vide30) $L
    set Contenu(adn) {dna1 ACGTACGTTAGCACGTACGTTAGCACGTACGTTAGC dna2 ACGTACGATAGCACGTACGATAGCACGTACGTTAGC dna3 ACGAACGTTAGCACGAACGTTAGCACCTACGTTAGC dna4 ACGTACGTTACCACG...GTTACCACGTACGTTAGC}
    set Contenu(arn) {rna1 ACGUACGUUAGCACGUACGUUAGC rna2 ACGUACGAUAGCACGUACGAUAGC rna3 ACGAACGUUAGCACGAACGUUAGC}
    set Contenu(inconnus) {x1 XXXXXXXXXXXXXXXXXXXXXXXX x2 MKTAYIAKQRQISFVKSHFSRQLE x3 MKTAYIXKQRBZSFVKSHXSRQLE x4 MKTAYIAKQRQISFVKSHFSRQLE}
    # noms : caractères spéciaux de Tcl, de SQL, longs, chiffres seuls, accents
    set Ln [list {b[1]} {ac{x}} {st*r} {q?n} {a'b} {dol$x} {100} {-tiret} {a;b} {p(1)} [string repeat N 80]]
    set L {}; foreach n $Ln {_ s} [Famille [llength $Ln]] {lappend L $n $s}; set Contenu(noms) $L
    set Contenu(virgule) {a,1 MKTAYIAKQRQISFVKSHFS b,2 MKTAYIAKQRQISFVKSHFA c,3 MKTWYIAKQRQISFVKAHFS d,4 MRTAYIAKQRQISFVKSHFS}
    set Contenu(accents) [Famille 3 60 é]
    set Contenu(grand) [Famille 12 3000]
    set F [dict create]
    foreach k [array names Contenu] {dict set F $k [Ecrit $dir/$k.tfa [Tfa $Contenu($k)]]}
    # même alignement, écritures différentes
    foreach {k fin} {crlf "\r\n"} {set Contenu($k) $Contenu(s4); dict set F $k [Ecrit $dir/$k.tfa [Tfa $Contenu(s4) $fin]]}
    set Contenu(bom) $Contenu(s4);       dict set F bom [Ecrit $dir/bom.tfa ﻿[Tfa $Contenu(s4)]]
    set Contenu(lignevide) $Contenu(s4); dict set F lignevide [Ecrit $dir/lignevide.tfa \r\n\r\n[Tfa $Contenu(s4) \r\n]]
    set Contenu(minuscules) $Contenu(s4); dict set F minuscules [Ecrit $dir/minuscules.tfa [Tfa [concat {*}[lmap {n s} $Contenu(s4) {list $n [string tolower $s]}]]]]
    set Contenu(chemin) $Contenu(s4);    file mkdir "$dir/mon dossier été"; dict set F chemin [Ecrit "$dir/mon dossier été/ali \[1\] é.tfa" [Tfa $Contenu(s4)]]
    # fichiers fautifs : pas de contenu attendu
    dict set F vide      [Ecrit $dir/vide.tfa ""]
    dict set F blanc     [Ecrit $dir/blanc.tfa "\n\n  \n"]
    dict set F entetes   [Ecrit $dir/entetes.tfa ">a\n>b\n>c\n"]
    dict set F sansnom   [Ecrit $dir/sansnom.tfa ">\nMKTAYIAKQR\n>b\nMKTAYIAKQR\n"]
    dict set F avant     [Ecrit $dir/avant.tfa "MKTAYIAKQR\n>b\nMKTAYIAKQR\n>c\nMKTAYIAKQR\n"]
    dict set F doublons  [Ecrit $dir/doublons.tfa ">a\nMKTAYIAKQR\n>b\nMKTAYIAKQR\n>a\nMKTWWWWKQR\n"]
    dict set F inegales  [Ecrit $dir/inegales.tfa ">a\nMKTAYIAKQRMKT\n>b\nMKTAYIAK\n>c\nMKTAYIAKQR\n"]
    dict set F texte     [Ecrit $dir/texte.tfa "Bonjour, ceci est une lettre.\nRien à voir.\n"]
    dict set F fauxmsf   [Ecrit $dir/fauxmsf.msf [Tfa $Contenu(s4)]]
    dict set F fauxaln   [Ecrit $dir/fauxaln.aln [Tfa $Contenu(s4)]]
    dict set F fauxxml   [Ecrit $dir/fauxxml.xml "<?xml version=\"1.0\"?>\n<racine><autre/></racine>\n"]
    dict set F xmlcoupe  [Ecrit $dir/xmlcoupe.xml "<?xml version=\"1.0\"?>\n<!DOCTYPE macsim SYSTEM \"macsim.dtd\">\n<macsim>\n<alignment>\n<aln-name>x</aln-name>\n<sequence seq-type=\"Protein\">\n<seq-name>a</seq"]
    dict set F fauxord   [Ecrit $dir/fauxord.ord "ceci n'est pas une base sqlite"]
    dict set F ordvide   [Ecrit $dir/ordvide.ord ""]
    return $F
}
