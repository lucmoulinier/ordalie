#
#
# --- ordali_supprseq.tcl
#
# 1. Record of each sequence of the displayed instance (table seqinfo)
# 2. "Delete sequences" of the Sequences menu
#
# The sequence names are the keys of every table in memory. A name
# belongs to the INSTANCE, not to the file : two instances may use the
# same name for two different sequences. The tables TD* (information of
# the sequences) hold only the sequences of the displayed instance, and
# PkSeqinfo tells which record of the db each one comes from :
#   PkSeqinfo(n) = {pk_seqinfo seqname own}
#     seqname : name in the db (TDesSeqnames(n) is the new one after a
#               renaming, until the instance is saved)
#     own     : 0 if the record is the one of another sequence (copy
#               name__k made by the older versions)
# No PkSeqinfo(n) : sequence never saved yet.
#


######################################################################
#
# Records of the sequences
#
######################################################################

proc ColonnesSeqinfo {} {
    # tables TD* <-> columns of seqinfo
    return {
	TDesSeqnames     seqname
	TDesAccess       access
	TDesBId          bid
	TDesDescriptifs  description
	TDesOrganismes   organism
	TDesTaxId        taxid
	TDesFragment     fragment
	TDuGroupeDesSeqs cgroup
	TDesEC           ec
	TDesComplex      complex
	TDesPhylum       phylum
	TDesGO           go
	TDuLineage       lineage
	TDesHydro        hydrophobicity
	TDespI           isoelectric
	TDesMolW         molweight
    }
}


proc MotifExact {n} {
    # name -> pattern of array names/unset : names may have brackets
    return [string map {\\ \\\\ * \\* ? \\? [ \\[ ] \\]} $n]
}


proc FinDeCle {k nom} {
    # key "nom,xxx" -> xxx : the name may have commas
    return [string range $k [string length $nom]+1 end]
}


proc DebutDeCle {k fin} {
    # key "xxx,fin" -> xxx
    return [string range $k 0 end-[expr {[string length $fin]+1}]]
}


proc NomsDesPCI {aT} {
    # names of a table of identities T(n1,n2), from its keys "n,n" :
    # a key can not be split, the names may have commas
    upvar $aT T

    set Ln {}
    foreach k [array names T] {
	set m [expr {[string length $k]/2}]
	if {[string index $k $m] eq "," && [string range $k 0 $m-1] eq [string range $k $m+1 end]} {
	    lappend Ln [string range $k 0 $m-1]
	}
    }

    return [lsort -unique $Ln]
}


proc NomsAffichesTrim {} {
    # names (keys) of the sequences displayed, without separators
    if {[InSeqlabMode]} {
	set L $::LNSeqlab
    } else {
	set L $::LNOrdali
    }
    return [lmap n $L {
	set n [string trim $n]
	if {$n eq ""} {continue}
	set n
    }]
}


proc NomsPris {} {
    # names that a new sequence can not take : keys and Sequence Names
    # (different after a renaming not saved yet)
    global TDesSeqnames

    set Lpris [NomsAffichesTrim]
    foreach n $Lpris {
	if {[info exists TDesSeqnames($n)] && $TDesSeqnames($n) ne $n} {
	    lappend Lpris $TDesSeqnames($n)
	}
    }
    return $Lpris
}


proc TablesInfosSeqs {{Lt ""}} {
    # tables of information of the sequences. The procs below are called
    # for each sequence of an instance : the caller gives them this list
    # (Lt), asked once ("info globals" looks at all the variables of
    # Ordalie : 3 s for 5000 sequences)
    if {$Lt ne ""} {
	return $Lt
    }
    return [info globals "TD*"]
}


proc DefautsInfosSeq {n {Lt ""}} {
    # default information for what is not known of sequence n
    foreach t [TablesInfosSeqs $Lt] {
	global $t
	# (TDesCompos and TDesLength are computed when they are missing)
	if {$t in {TDesPCI TDesCompos TDesLength}} {
	    continue
	}
	if {[info exists ${t}($n)]} {
	    continue
	}
	switch -- $t {
	    TDesFragment - TDesComplex - TDesTaxId {set v 0}
	    TDesHydro - TDesMolW - TDespI          {set v 0.0}
	    TDesAccess - TDesSeqnames - TDesBId    {set v $n}
	    TDesSeqnamesOri                        {set v $n}
	    TDesOrganismes                         {set v "Unknown"}
	    default                                {set v ""}
	}
	set ${t}($n) $v
    }

    return
}


proc InfosEnMemoire {n {Lt ""}} {
    # everything the tables TD* know about sequence n : {table value ...}
    set L {}
    foreach t [TablesInfosSeqs $Lt] {
	global $t
	if {$t eq "TDesPCI"} {
	    continue
	}
	foreach k [list $n $n,aa $n,pc] {
	    if {[info exists ${t}($k)]} {
		lappend L [list $t [string range $k [string length $n] end]] [set ${t}($k)]
	    }
	}
    }

    return $L
}


proc RemetInfosEnMemoire {n L} {
    foreach {ts v} $L {
	lassign $ts t suffixe
	global $t
	set ${t}($n$suffixe) $v
    }

    return
}


proc OublieInfosSeq {n {Lt ""}} {
    # removes sequence n from the tables of information
    global PkSeqinfo Warn

    foreach t [TablesInfosSeqs $Lt] {
	global $t
	if {$t eq "TDesPCI"} {
	    continue
	}
	unset -nocomplain ${t}($n) ${t}($n,aa) ${t}($n,pc)
    }
    unset -nocomplain PkSeqinfo($n)

    # unusual residues
    if {[info exists Warn($n)]} {
	unset Warn($n)
	foreach k {B Z U X J O Numbers} {
	    if {[info exists Warn($k)]} {
		set Warn($k) [lsearch -all -inline -exact -not $Warn($k) $n]
		if {$Warn($k) == {}} {
		    unset Warn($k)
		}
	    }
	}
    }

    return
}


proc RangeInfosSeq {n {Lt ""}} {
    # sequence n is not in the displayed instance : its information is
    # put aside, with what is not in the db (score, status ...), for
    # the instances that have it
    global PkSeqinfo InfosSeqsHors

    if {[info exists PkSeqinfo($n)]} {
	lassign $PkSeqinfo($n) pk sqn propre
	set InfosSeqsHors($pk,$sqn) [InfosEnMemoire $n $Lt]
    }
    OublieInfosSeq $n $Lt

    return
}


proc LitInfosSeqDansBase {n pk sqn {Lt ""}} {
    # record pk -> tables TD* for sequence n, named sqn in the instance
    set Lt [TablesInfosSeqs $Lt]
    global db PkSeqinfo InfosSeqsHors {*}$Lt

    OublieInfosSeq $n $Lt
    if {[info exists InfosSeqsHors($pk,$sqn)]} {
	RemetInfosEnMemoire $n $InfosSeqsHors($pk,$sqn)
	unset InfosSeqsHors($pk,$sqn)
	set TDesSeqnames($n) $sqn
	set propre [$db eval {select count(*) from seqinfo where pk_seqinfo=$pk and seqname=$sqn}]
	set PkSeqinfo($n) [list $pk $sqn $propre]
	DefautsInfosSeq $n $Lt
	return
    }

    set Ltc [dict keys [ColonnesSeqinfo]]
    set Lc [dict values [ColonnesSeqinfo]]
    set Lv [$db eval "select [join $Lc ,] from seqinfo where pk_seqinfo=\$pk"]
    foreach t $Ltc v $Lv {
	set ${t}($n) $v
    }
    set propre [expr {$TDesSeqnames($n) eq $sqn}]
    set TDesSeqnames($n) $sqn
    set TDesSeqnamesOri($n) $n
    set GenreEspece [regexp -all -inline {\S+} [string map {"." " "} $TDesOrganismes($n)]]
    lassign $GenreEspece Genre Espece
    set TDesGS($n) "[string range $Genre 0 3].[string range $Espece 0 3]"
    set PkSeqinfo($n) [list $pk $sqn $propre]
    DefautsInfosSeq $n $Lt

    return
}


proc ChargeInfosSeqsDuMac {} {
    # tables TD* = sequences of the current instance (CreeVue)
    global db PkSeqinfo TDesSeqnames TDesFragment ListeDesFragments

    # the trees of the instance displayed until now keep their labels
    MemoriseInfosArbres

    set pkm [MacCourant]
    set ::MacDesInfos $pkm
    # first instance displayed : the tables filled by the reading of
    # the file (MACSIM ...) are kept, with what is not in the db
    set Premier [expr {! [array exists PkSeqinfo] || [array size PkSeqinfo] == 0}]

    set L [$db eval {select sa.seqname, sa.pk_seqinfo, si.seqname from ln_snapshot_seqali as lms
	join seqali as sa on lms.pk_seqali=sa.pk_seqali
	left join seqinfo as si on si.pk_seqinfo=sa.pk_seqinfo
	where lms.pk_snap=$pkm}]
    array set Dedans {}
    foreach {sqn pk nom} $L {
	set Dedans($sqn) 1
    }

    set Lt [TablesInfosSeqs]
    foreach n [array names TDesSeqnames] {
	if {! [info exists Dedans($n)]} {
	    RangeInfosSeq $n $Lt
	}
    }
    foreach {sqn pk nom} $L {
	if {$Premier} {
	    if {[info exists TDesSeqnames($sqn)]} {
		set PkSeqinfo($sqn) [list $pk $sqn [expr {$nom eq $sqn}]]
		continue
	    }
	} elseif {[info exists PkSeqinfo($sqn)] && [lrange $PkSeqinfo($sqn) 0 1] eq [list $pk $sqn]} {
	    # already there. A renaming not saved is dropped
	    set TDesSeqnames($sqn) $sqn
	    continue
	} elseif {[info exists PkSeqinfo($sqn)]} {
	    # another sequence has this name in this instance
	    RangeInfosSeq $sqn $Lt
	}
	LitInfosSeqDansBase $sqn $pk $sqn $Lt
    }

    if {[TypeAli] eq "ORD"} {
	set ListeDesFragments {}
	foreach {sqn pk nom} $L {
	    if {[info exists TDesFragment($sqn)] && [string is true -strict $TDesFragment($sqn)]} {
		lappend ListeDesFragments $sqn
	    }
	}
    }

    return
}


proc OublieSeqsNonAffichees {} {
    # instance saved : the sequences which are no more in it (Cut) free
    # their name
    global TDesSeqnames

    array set Ici {}
    foreach n [NomsAffichesTrim] {
	set Ici($n) 1
    }
    set Lt [TablesInfosSeqs]
    foreach n [array names TDesSeqnames] {
	if {! [info exists Ici($n)]} {
	    RangeInfosSeq $n $Lt
	}
    }

    return
}


proc EffaceLesEnregistrements {} {
    # file closed, or about to be opened
    unset -nocomplain ::PkSeqinfo ::InfosSeqsHors ::SeqsSupprimees ::MacDesInfos

    return
}


proc RetrouveEnregistrement {n s ParAccession} {
    # sequence n (amino acids s) is added to the instance : record of
    # the same sequence in another instance {pk_seqinfo seqname}, or {}.
    # ParAccession : n comes from a data bank, its accession is enough
    global db

    set s [string toupper [string map {" " "" "." "" "-" "" "~" ""} $s]]
    set Lok {}
    $db eval {select distinct si.pk_seqinfo as pk, si.seqname as nom, si.access as acc, si.seqori as ori
	from seqinfo as si
	join seqali as sa on sa.pk_seqinfo=si.pk_seqinfo
	join ln_snapshot_seqali as lms on lms.pk_seqali=sa.pk_seqali
	where (si.seqname=$n or si.access=$n) and sa.seqname=si.seqname} r {
	if {[string toupper $r(ori)] eq $s} {
	    return [list $r(pk) $r(nom)]
	}
	if {$ParAccession && $r(acc) eq $n} {
	    lappend Lok [list $r(pk) $r(nom)]
	}
    }

    return [lindex $Lok 0]
}


proc PrepareNouvelleSequence {n s ParAccession} {
    # sequence n is about to be added to the displayed instance.
    # Returns the name it takes. Its information is the one of the same
    # sequence if another instance has it, otherwise nothing remains of
    # a former sequence of this name.
    global Sequences TabSF TDesSeqnames

    set Lpris [NomsPris]
    if {$n in $Lpris} {
	return $n
    }
    # same sequence, cut and not saved : everything is kept
    if {[info exists TDesSeqnames($n)] && $TDesSeqnames($n) eq $n && [info exists Sequences($n)]} {
	set m {" " "" "." "" "-" "" "~" ""}
	if {[string equal -nocase [string map $m $Sequences($n)] [string map $m $s]]} {
	    return $n
	}
    }

    lassign [RetrouveEnregistrement $n $s $ParAccession] pk nom
    if {$pk ne "" && $nom ni $Lpris} {
	if {$nom ne $n} {
	    OublieSequence $n
	}
	OublieSequence $nom
	LitInfosSeqDansBase $nom $pk $nom
	return $nom
    }
    OublieSequence $n

    return $n
}


proc OublieSequence {args} {
    # these sequences are no more in memory (information, features,
    # residues)
    global Sequences TabSF LesPoidsDesSequences GroupeDeLaSequence SeqsOut

    foreach n $args {
	OublieInfosSeq $n
	unset -nocomplain Sequences($n) LesPoidsDesSequences($n) GroupeDeLaSequence($n) SeqsOut($n)
    }
    if {[array exists TabSF]} {
	foreach n $args {
	    array unset TabSF "[MotifExact $n],*"
	}
    }

    return
}


######################################################################
#
# Clipboard : the copied sequences carry their information, as they may
# be pasted in an instance that does not have them
#
######################################################################

proc InfosPourPressePapier {n} {
    global TabSF PkSeqinfo

    set n [string trim $n]
    set Lf {}
    if {[array exists TabSF]} {
	set lg [string length $n]
	foreach k [array names TabSF "[MotifExact $n],*"] {
	    lappend Lf [string range $k $lg+1 end] $TabSF($k)
	}
    }
    return [dict create \
		mac  [MacCourant] \
		pk   [expr {[info exists PkSeqinfo($n)] ? $PkSeqinfo($n) : ""}] \
		info [InfosEnMemoire $n] \
		feat $Lf]
}


proc ColleInfosSeq {new Infos Copie} {
    # sequence of the clipboard pasted with the name new.
    # Copie : new sequence (name__k), with its own record
    global PkSeqinfo TDesSeqnames TabSF ListeTypesDeFeatures LesPoidsDesSequences

    # same weight for all (AssigneLesPoids), read by the conservation
    set LesPoidsDesSequences($new) 1.

    set pk [dict get $Infos pk]
    set deja [expr {! $Copie && [info exists TDesSeqnames($new)] && \
			$pk eq [expr {[info exists PkSeqinfo($new)] ? $PkSeqinfo($new) : ""}]}]
    if {! $deja} {
	OublieInfosSeq $new
	RemetInfosEnMemoire $new [dict get $Infos info]
	if {! $Copie && $pk ne ""} {
	    set PkSeqinfo($new) $pk
	}
	if {$Copie} {
	    set TDesSeqnames($new) $new
	}
	DefautsInfosSeq $new
    }

    # the features are positions of the columns of their instance
    if {[dict get $Infos mac] == [MacCourant] && [array names TabSF "[MotifExact $new],*"] == {}} {
	foreach {ft L} [dict get $Infos feat] {
	    if {$ft in $ListeTypesDeFeatures} {
		set TabSF($new,$ft) $L
	    }
	}
    }

    return
}


######################################################################
#
# Trees : a deleted sequence stays in the trees of its instance, in
# grey, and can not be selected anymore.
#   Abr($AId,Supprimees) : deleted leaves
#   Abr($AId,LSeqTout)   : list of the leaves before the deletions
#   Abr($AId,Infos)      : leaf -> {field value ...}, information to
#                          display when the tables TD* do not hold (the
#                          right) one : deleted leaf, or other instance
#
######################################################################

proc ChampsFeuille {} {
    return {"Seq.Name" TDesSeqnames "Accession" TDesAccess "BankId" TDesBId
	"Organism" TDesOrganismes "Description" TDesDescriptifs "Phylum" TDesPhylum}
}


proc FeuilleSupprimee {AId n} {
    global Abr

    return [expr {[info exists Abr($AId,Supprimees)] && $n in $Abr($AId,Supprimees)}]
}


proc InfoFeuille {AId n champ} {
    # information of leaf n of a tree, or "" if unknown
    global Abr

    set t [dict get [ChampsFeuille] $champ]
    global $t
    set Ici [expr {! [info exists Abr($AId,Mac)] || $Abr($AId,Mac) == [MacDesInfos]}]
    if {$Ici && ! [FeuilleSupprimee $AId $n] && [info exists ${t}($n)]} {
	return [set ${t}($n)]
    }
    if {[info exists Abr($AId,Infos)] && [dict exists $Abr($AId,Infos) $n $champ]} {
	return [dict get $Abr($AId,Infos) $n $champ]
    }
    if {! [FeuilleSupprimee $AId $n] && [info exists ${t}($n)]} {
	return [set ${t}($n)]
    }

    return ""
}


proc MacDesInfos {} {
    # instance whose sequences are in the tables TD*
    if {[info exists ::MacDesInfos]} {
	return $::MacDesInfos
    }
    return [MacCourant]
}


proc ArbresDuMac {} {
    # trees of the current instance
    global Abr

    if {! [info exists Abr(Liste)]} {
	return {}
    }
    return [lmap AId $Abr(Liste) {
	if {! [info exists Abr($AId,Mac)] || $Abr($AId,Mac) != [MacDesInfos]} {continue}
	set AId
    }]
}


proc MemoriseInfosArbres {} {
    # before the tables TD* change (other instance, deletion) :
    # the trees of the current instance keep what they display
    global Abr TDesSeqnames

    foreach AId [ArbresDuMac] {
	if {! [info exists Abr($AId,LSeqOri)]} {
	    continue
	}
	set d [expr {[info exists Abr($AId,Infos)] ? $Abr($AId,Infos) : {}}]
	foreach n $Abr($AId,LSeqOri) {
	    if {! [info exists TDesSeqnames($n)] || [FeuilleSupprimee $AId $n]} {
		continue
	    }
	    foreach {champ t} [ChampsFeuille] {
		global $t
		if {[info exists ${t}($n)]} {
		    dict set d $n $champ [set ${t}($n)]
		}
	    }
	}
	set Abr($AId,Infos) $d
    }

    return
}


proc MetAJourChoixFeuille {AId} {
    # list of the "Tag" leaf of the tree window
    global Abr

    if {! [info exists Abr($AId,LSeqTout)]} {
	return
    }
    set Abr($AId,LSeq) [lmap n $Abr($AId,LSeqTout) {expr {[FeuilleSupprimee $AId $n] ? [continue] : $n}}]
    set Abr($AId,LSeqOri) $Abr($AId,LSeq)
    if {[info exists Abr($AId,LeafSel)] && $Abr($AId,LeafSel) ni $Abr($AId,LSeq)} {
	set Abr($AId,LeafSel) [lindex $Abr($AId,LSeq) 0]
    }
    if {[info exists Abr($AId,CbLTag)] && [winfo exists $Abr($AId,CbLTag)]} {
	$Abr($AId,CbLTag) configure -values $Abr($AId,LSeq)
    }

    return
}


proc GriseFeuillesSupprimees {AId} {
    # called each time the leaves are drawn or coloured
    global Abr

    if {! [info exists Abr($AId,Supprimees)] || ! [info exists Abr($AId,PAD)] || ! [winfo exists $Abr($AId,PAD)]} {
	return
    }
    set PAD $Abr($AId,PAD)
    foreach n $Abr($AId,Supprimees) {
	foreach id [$PAD find withtag "feuille-[TagNom $n]"] {
	    # drawn as an image in the old circular trees
	    if {[$PAD type $id] eq "text"} {
		$PAD itemconfigure $id -fill gray60
	    }
	}
	foreach id [$PAD find withtag "Rfeuille-[TagNom $n]"] {
	    # (no more frame if it was tagged)
	    $PAD itemconfigure $id -outline [$PAD itemcget $id -fill] -width 0
	    $PAD dtag $id Rtagged
	}
    }

    return
}


proc SupprimeDesArbres {Lnoms} {
    # {AId leaf ...} of what was done, for AnnuleSuppressions
    global Abr

    set Lfait {}
    foreach AId [ArbresDuMac] {
	set t $Abr(Arbre,$AId)
	if {! [info exists Abr($AId,LSeq)]} {
	    continue
	}
	set Change 0
	foreach n $Lnoms {
	    if {$n ni $Abr($AId,LSeq)} {
		continue
	    }
	    if {! [info exists Abr($AId,LSeqTout)]} {
		set Abr($AId,LSeqTout) $Abr($AId,LSeq)
	    }
	    lappend Abr($AId,Supprimees) $n
	    lappend Lfait $AId $n
	    set Change 1
	}
	if {$Change} {
	    MetAJourChoixFeuille $AId
	    GriseFeuillesSupprimees $AId
	}
    }

    return $Lfait
}


proc RemetDansLesArbres {Lfait} {
    global Abr

    set Lid {}
    foreach {AId n} $Lfait {
	if {! [info exists Abr($AId,Supprimees)]} {
	    # tree closed in the meantime
	    continue
	}
	set Abr($AId,Supprimees) [lsearch -all -inline -exact -not $Abr($AId,Supprimees) $n]
	if {$Abr($AId,Supprimees) == {}} {
	    unset Abr($AId,Supprimees)
	}
	if {$AId ni $Lid} {
	    lappend Lid $AId
	}
    }
    foreach AId $Lid {
	MetAJourChoixFeuille $AId
	if {[info exists Abr($AId,PAD)] && [winfo exists $Abr($AId,PAD)]} {
	    OnReDessineArbre $AId
	}
    }

    return
}


######################################################################
#
# Structures. A Structure object (and its 3D objects) is shared by all
# the instances and all its chains. Deleting a sequence removes the
# objects of its chain from the 3D viewer ; they are destroyed when the
# instance is saved, if no instance uses the chain anymore.
#
######################################################################

proc EstUneStructureChargee {n} {
    set mol [DonneIdDeAccessPDB $n]
    if {"::$mol" ni [info class instances Structure]} {
	return 0
    }
    return [expr {[DonneChainDeAccessPDB $n] in [$mol _chains]}]
}


proc ChainesUtilisees {mol} {
    # chains of mol used by at least one saved instance
    global db

    set L {}
    foreach n [$db eval {select distinct sa.seqname from seqali as sa join ln_snapshot_seqali as lms on lms.pk_seqali=sa.pk_seqali}] {
	if {[DonneIdDeAccessPDB $n] eq $mol} {
	    set c [DonneChainDeAccessPDB $n]
	} elseif {[string first "__" $n] > 0 && [DonneIdDeAccessPDB [string range $n 0 [string first "__" $n]-1]] eq $mol} {
	    # copy of the sequence of a structure
	    set c [DonneChainDeAccessPDB $n]
	} else {
	    continue
	}
	if {$c ni $L} {
	    lappend L $c
	}
    }

    return $L
}


proc ChainesAbsentes {mol} {
    # chains of mol whose sequence is known in the file, but is not in
    # the displayed instance
    global db SeqsSupprimees LNOrdali

    if {! [info exists LNOrdali]} {
	return {}
    }
    set Lici [NomsAffichesTrim]
    set Lautres [$db eval {select distinct seqname from seqali}]
    if {[info exists SeqsSupprimees(noms)]} {
	lappend Lautres {*}$SeqsSupprimees(noms)
    }
    set Cici {} ; set Cabs {}
    foreach n $Lici {
	if {[DonneIdDeAccessPDB $n] eq $mol} {
	    lappend Cici [DonneChainDeAccessPDB $n]
	}
    }
    foreach n $Lautres {
	if {[DonneIdDeAccessPDB $n] ne $mol} {
	    continue
	}
	set c [DonneChainDeAccessPDB $n]
	if {$c ni $Cici && $c ni $Cabs} {
	    lappend Cabs $c
	}
    }

    return $Cabs
}


proc ChainesDeLObjet {mol obj} {
    # chains drawn by a 3D object
    return [$mol _dbEval "select distinct c.name from [BonObjName $obj] as o join chains as c on o.pk_chains=c.pk_chains
	where o.surface=1 or o.ribbon=1 or o.catrace=1 or o.atoms=1 or o.cpk=1 or o.pearl=1"]
}


proc ObjetsDesChaines {mol Lchn} {
    # 3D objects which draw only chains of Lchn (an object on several
    # chains stays as long as one of them does)
    set L {}
    if {$Lchn == {}} {
	return $L
    }
    foreach o [$mol _ListeObjets] {
	set Lc [ChainesDeLObjet $mol $o]
	if {$Lc == {}} {
	    continue
	}
	set ok 1
	foreach c $Lc {
	    if {$c ni $Lchn} {
		set ok 0
		break
	    }
	}
	if {$ok} {
	    lappend L $o
	}
    }

    return $L
}


proc ObjetCacheDansViewer {mol obj} {
    # object of a chain which is not in the instance of the 3D viewer
    return [expr {[info exists ::pgl(Caches,$mol)] && [BonObjName $obj] in $::pgl(Caches,$mol)}]
}


proc CalculeObjetsCaches {mol} {
    # (when the instance of the viewer is displayed)
    set ::pgl(Caches,$mol) [ObjetsDesChaines $mol [ChainesAbsentes $mol]]

    return
}


proc ListeMolDuViewer {} {
    return [lsort -unique [lmap e $::pgl(StrucAVoir) {DonneIdDeAccessPDB $e}]]
}


proc MetAJourViewer {{Caches 1}} {
    # 3D viewer after a change of pgl(StrucAVoir). Caches 0 : the hidden
    # objects are already known (pgl(Caches,*))
    global pgl Liste3dMol Mol3dCou

    set Lmol [ListeMolDuViewer]
    foreach mol $Lmol {
	if {$Caches} {
	    CalculeObjetsCaches $mol
	}
	AddFObj $mol
    }
    foreach w [winfo children $pgl(frObjc)] {
	set c [lindex [split $w .] end]
	if {[string index $c 0] eq "f" && [string range $c 1 end] ni $Lmol} {
	    grid forget $w
	    destroy $w
	}
    }
    set Liste3dMol $Lmol
    if {[info exists Mol3dCou] && $Mol3dCou ne ""} {
	# its trace makes the list of the objects again
	set Mol3dCou [expr {$Mol3dCou in $Lmol ? $Mol3dCou : [lindex $Lmol 0]}]
    }
    # labels and distances may be on the atoms of a removed object
    ClearIDs
    ClearDistances
    set pgl(SelectionList) ""
    update idletasks
    $pgl(wogl) postredisplay

    return
}


proc RetireDuViewer {Lnoms} {
    # removes the structures from the 3D viewer of the instance
    global pgl SeqsSupprimees

    if {! [ViewerOuvert] || ! [info exists pgl(Mac)] || $pgl(Mac) != [MacCourant]} {
	return
    }
    set Lmol [lsort -unique [lmap n $Lnoms {DonneIdDeAccessPDB $n}]]
    set Concerne 0
    foreach mol [ListeMolDuViewer] {
	if {$mol in $Lmol} {
	    set Concerne 1
	}
    }
    if {! $Concerne} {
	return
    }

    # state of the viewer before the first deletion, for Reset
    if {! [info exists SeqsSupprimees(viewer)]} {
	set Letat {}
	foreach mol [ListeMolDuViewer] {
	    foreach o [$mol _ListeObjets] {
		lappend Letat $mol $o [$mol _EtatDeObjet $o]
	    }
	}
	set SeqsSupprimees(viewer) [list $pgl(Ouverture) $pgl(StrucAVoir) $Letat [array get pgl "Caches,*"]]
    }

    set pgl(StrucAVoir) [lmap e $pgl(StrucAVoir) {expr {$e in $Lnoms ? [continue] : $e}}]
    if {$pgl(StrucAVoir) == {}} {
	QuitteViandox
	return
    }
    MetAJourViewer

    return
}


proc RemetDansLeViewer {etat} {
    global pgl

    lassign $etat ouv Lstruc Letat Lcaches
    if {! [ViewerOuvert]} {
	return
    }
    if {$pgl(Ouverture) ne $ouv} {
	# another viewer, opened after the deletion
	if {$pgl(Mac) == [MacCourant]} {
	    MetAJourViewer
	}
	return
    }
    set Lmol [info class instances Structure]
    set pgl(StrucAVoir) [lmap e $Lstruc {expr {"::[DonneIdDeAccessPDB $e]" in $Lmol ? $e : [continue]}}]
    foreach {mol o on} $Letat {
	if {"::$mol" in $Lmol && $o in [$mol _ListeObjets]} {
	    $mol [expr {$on ? "ObjetOn" : "ObjetOff"}] $o
	}
    }
    if {$pgl(StrucAVoir) == {}} {
	QuitteViandox
	return
    }
    array unset pgl "Caches,*"
    array set pgl $Lcaches
    MetAJourViewer 0

    return
}


proc OublieSuperposition {Lnoms} {
    # superposition data of the deleted structures
    global StrucAVoir EquivalenceZone SupRotTrans

    if {[info exists StrucAVoir]} {
	# without the reference structure, the others have no meaning
	if {[lindex $StrucAVoir 0] in $Lnoms} {
	    unset -nocomplain EquivalenceZone SupRotTrans
	}
	set StrucAVoir [lmap e $StrucAVoir {expr {$e in $Lnoms ? [continue] : $e}}]
    }
    foreach n $Lnoms {
	unset -nocomplain EquivalenceZone($n) SupRotTrans($n)
    }

    return
}


proc DetruitStructuresInutiles {Lnoms} {
    # sequences definitively deleted : their 3D objects are destroyed if
    # no instance uses their chain, and the structure itself if no
    # instance uses any of its chains
    global HashPDB pgl

    # a structure is destroyed : the viewer must not use it anymore
    foreach n $Lnoms {
	if {! [EstUneStructureChargee $n]} {
	    continue
	}
	set mol [DonneIdDeAccessPDB $n]
	set chn [DonneChainDeAccessPDB $n]
	set Lc [ChainesUtilisees $mol]
	if {$chn in $Lc} {
	    continue
	}
	# the display lists belong to the context of the viewer
	if {[ViewerOuvert]} {
	    catch {$pgl(wogl) makecurrent}
	}
	set Lo [ObjetsDesChaines $mol $chn]
	if {$Lo != {}} {
	    $mol deleteObjects $Lo
	}
	if {$Lc == {}} {
	    if {[ViewerOuvert] && $mol in [ListeMolDuViewer]} {
		QuitteViandox
	    }
	    if {[$mol _ListeObjets] != {}} {
		$mol deleteObjects
	    }
	    $mol destroy
	    if {[info exists HashPDB($mol)]} {
		unset -nocomplain HashPDB($HashPDB($mol))
		unset HashPDB($mol)
	    }
	}
    }

    return
}


######################################################################
#
# Delete
#
######################################################################

proc SupprimeDesPCI {Lnoms} {
    # identity percentages : the other pairs do not change
    global LTPCI TDesPCI TPCI PLesNoms PLesSeqs PLesLong

    unset -nocomplain PLesNoms PLesSeqs PLesLong
    set Lautres [concat [NomsAffichesTrim] $Lnoms]
    foreach t {TDesPCI TPCI} {
	if {! [array exists $t]} {
	    continue
	}
	foreach n $Lnoms {
	    foreach m $Lautres {
		unset -nocomplain ${t}($n,$m) ${t}($m,$n)
	    }
	}
    }
    if {[info exists LTPCI]} {
	set LTPCI [array get TDesPCI]
    }

    return
}


proc SupprimeDesAnnotations {Lnoms} {
    # segments of the deleted sequences, and the annotations which had
    # no other segment
    global AnnoMac

    if {! [info exists AnnoMac]} {
	return 0
    }
    set Lnew {}
    set Change 0
    foreach ann $AnnoMac {
	lassign $ann pk txt col zone
	set z [lmap e $zone {expr {[lindex $e 0] in $Lnoms ? [continue] : $e}}]
	if {[llength $z] == [llength $zone]} {
	    lappend Lnew $ann
	    continue
	}
	set Change 1
	if {[llength $z]} {
	    lappend Lnew [list $pk $txt $col $z]
	}
    }
    set AnnoMac $Lnew

    return $Change
}


proc FaitSupprimeSequences {Lnoms} {
    # Lnoms : names (keys) of sequences of the displayed instance.
    # Everything is in memory until the instance is saved.
    global LNOrdali LSOrdali SeqsSupprimees BufferSeq ListePDB NomsAffiches NombreDeSequences TScrollY Defauts

    set Lstruc [lmap n $Lnoms {expr {[EstUneStructureChargee $n] ? $n : [continue]}}]

    # the trees keep what they display
    MemoriseInfosArbres
    if {! [info exists SeqsSupprimees(groupes)]} {
	set SeqsSupprimees(groupes) {}
	foreach AId [ArbresDuMac] {
	    lappend SeqsSupprimees(groupes) $AId [GroupesDeLArbre $AId]
	}
    }
    array set AncSDG [array get ::SDG]

    # alignment
    set LN {} ; set LS {}
    foreach n $LNOrdali s $LSOrdali {
	if {[string trim $n] in $Lnoms} {
	    continue
	}
	lappend LN $n
	lappend LS $s
    }
    set LNOrdali $LN
    set LSOrdali $LS
    set NombreDeSequences [llength [NomsAffichesTrim]]

    # tables (what is not in the db is put aside, for Reset)
    foreach n $Lnoms {
	RangeInfosSeq $n
    }
    OublieSequence {*}$Lnoms
    SupprimeDesPCI $Lnoms
    set ChAnno [SupprimeDesAnnotations $Lnoms]
    if {[info exists ::ListeDesFragments]} {
	set ::ListeDesFragments [lmap n $::ListeDesFragments {expr {$n in $Lnoms ? [continue] : $n}}]
    }
    FlagFeatureScore 1
    MetAJourGroupes
    # names given to the clusters ("Clusters Names")
    foreach e [array names AncSDG "Equiv,*"] {
	set g [string range $e 6 end]
	if {$AncSDG($e) eq $g || ! [info exists AncSDG($g)]} {
	    continue
	}
	foreach gn $::LNDG {
	    if {$gn ne "GroupeToutLeMonde" && [lindex $::SDG($gn) 0] in $AncSDG($g)} {
		set ::SDG(Equiv,$gn) $AncSDG($e)
	    }
	}
    }
    AssigneLesPoids

    # what Reset, "Leave without saving" or a new instance give back
    lappend SeqsSupprimees(noms) {*}$Lnoms
    lappend SeqsSupprimees(arbres) {*}[SupprimeDesArbres $Lnoms]

    # structures
    MetAJourListePDB
    if {$Lstruc != {}} {
	OublieSuperposition $Lstruc
	RetireDuViewer $Lstruc
    }

    VueEditee 1

    if {! [ModeI]} {
	return
    }

    # display
    lassign [$TScrollY get] ysc tmp
    ClearSelectionNoms
    ChangeNomsAff $Defauts(NomsAffiches)
    AdjustNamesWidgetWidth
    AfficheNomsEtSeqs
    RepeintNomsEtSeqs
    CoupleY moveto $ysc
    if {$ChAnno} {
	RafraichitAnnotations
    }
    if {[info exists ::Ovw(Liste)]} {
	foreach Id $::Ovw(Liste) {
	    if {$::Ovw(O$Id,Mac) == [MacCourant]} {
		MetAJourOverviewNo $Id
		set ::Ovw(O$Id,LGroupes) $::LNDG
		set ::Ovw(O$Id,LSeqGroupes) [array get ::SDG]
	    }
	}
    }
    update idletasks

    return
}


proc DeleteSequences {} {
    # Sequences -> Delete sequences
    global NomSeqSel LNOrdali TDesSeqnames

    if {[TypeAli] eq "pasdali"} {
	return
    }
    if {[ModeInterditInstance "deleting sequences"]} {
	return
    }

    set Lnoms {}
    foreach n [SequencesSelectionnees] {
	set n [string trim $n]
	if {$n ne "" && $n ni $Lnoms} {
	    lappend Lnoms $n
	}
    }
    if {$Lnoms == {}} {
	FaireLire "Please select the sequences to delete first !"
	return
    }
    if {[llength $Lnoms] == [llength [NomsAffichesTrim]]} {
	FaireLire "Error !\nYou can't delete all the sequences of the instance.\nYou must leave at least one sequence in the alignment."
	return
    }

    set nb [llength $Lnoms]
    set Lv [lmap n [lrange $Lnoms 0 9] {expr {[info exists TDesSeqnames($n)] ? $TDesSeqnames($n) : $n}}]
    if {$nb > 10} {
	lappend Lv "..."
    }
    set msg "Delete [expr {$nb == 1 ? "this sequence" : "these $nb sequences"}] from instance \"[MacCourant name]\" ?\n[join $Lv \n]\n"
    if {[lsearch -glob [lmap n $Lnoms {EstUneStructureChargee $n}] 1] >= 0} {
	append msg "\nThe 3D objects of the deleted structures are removed from the 3D viewer."
    }
    if {[ArbresDuMac] != {}} {
	append msg "\nThe trees of the instance are kept : the deleted sequences are shown in grey."
    }
    append msg "\nThe other instances are not changed."
    if {[tk_dialog .delseq "Delete sequences" $msg warning 1 "Delete" "Cancel"] != 0} {
	return
    }

    # windows showing the sequences of the instance
    if {[winfo exists .infoseq]} {
	CloseInfoSeq .infoseq
    }
    if {[winfo exists .was]} {
	destroy .was
    }

    FaitSupprimeSequences $Lnoms

    if {[info commands AuLog] ne ""} {
	AuLog "$nb sequence(s) deleted from instance \"[MacCourant name]\" : [join $Lnoms {, }]"
    }

    return
}


proc ValideSuppressions {} {
    # the displayed instance has been overwritten
    global SeqsSupprimees

    if {! [array exists SeqsSupprimees]} {
	return
    }
    set Lnoms $SeqsSupprimees(noms)
    unset SeqsSupprimees
    DetruitStructuresInutiles $Lnoms

    return
}


proc AnnuleSuppressions {} {
    # the sequences deleted since the last save are in the instance
    # again : Reset, "Leave without saving", or new instance (the former
    # one keeps its sequences)
    global SeqsSupprimees

    if {! [array exists SeqsSupprimees]} {
	return
    }
    array set Avant [array get SeqsSupprimees]
    unset SeqsSupprimees

    # structure added, then deleted, and never saved
    DetruitStructuresInutiles $Avant(noms)
    foreach {AId g} $Avant(groupes) {
	if {[info exists ::Abr($AId,Groupes)]} {
	    set ::Abr($AId,Groupes) $g
	}
    }
    RemetDansLesArbres $Avant(arbres)
    if {[info exists Avant(viewer)]} {
	RemetDansLeViewer $Avant(viewer)
    }

    return
}
