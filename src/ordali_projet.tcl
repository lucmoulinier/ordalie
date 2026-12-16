proc CommandeOrdalie {} {
    # command launching an other Ordalie
    if {$::InStarPack} {
	return [list [info nameofexecutable]]
    }
    return [list [info nameofexecutable] [file join $::OrdSrcDir ordali.tcl]]
}


proc CheckForProject {p} {
    global OPjt
    
    if {! [file exists $p]} {
	FaireLire "Directory $p does not exists !"
	exit 1
    }

    # the current directory changes : absolute path
    set p [file normalize $p]
    set OPjt(Dir) $p
    cd $OPjt(Dir)

    # common GUI declarations
    # toplevel est "."
    wm title . "Ordalie Project"
    wm iconname . "Project"
    set w ".opjt"
    set OPjt(Window) $w
    font create FntPrjt -size 12 -family Helvetica
    frame $w
    grid $w -row 0 -column 0 -sticky news
    grid columnconfig . all -weight 1
    grid rowconfig    . all -weight 1

    if {[file exists ${p}.opjt]} {
	LoadProject $p
    } else {
	DefineProject $p
    }

    return
}


proc LoadProject {p} {
    global OPjt db

    set db "root"
    sqlite3 $db $OPjt(Dir).opjt
    set Lfroot [$db eval {select fileroot from files where ord=1}]

    set w $OPjt(Window)
    destroy {*}[winfo children $w]

    label $w.ldef \
	    -text "Ordalie project : $p" \
	    -font "Helvetica 14 bold" \
	    -anchor w -justify left
    label $w.ltitle \
	    -text "Click on an alignment to launch Ordalie" \
	    -anchor w -justify left
    # create frame with all files to display
    set wf $w.ffiles
    frame $wf
    grid columnconfig $w.ffiles all -weight 1
    set lg [PlusLongEltDe $Lfroot]
    set sz [SizeOfFont FntPrjt]
    set NbrPerLine [expr {floor(750./($lg * $sz))}]
    set i 0 ; set j 0
    foreach f $Lfroot {
	button $wf.bf${i}_${j} \
		-text "$f" \
		-background green1 \
		-command [list LanceProtDeProjet $f]
	grid $wf.bf${i}_${j} -row $j -column $i -ipady 2 -ipadx 2
	incr i
	if {$i == $NbrPerLine} {
	    set i 0
	    incr j
	}
    }
    
    # buttons
    button $w.bsum \
	    -text "Create Summary" \
	    -background green1 \
	    -command CreateSummaryProject
    button $w.bclose \
	    -text "Close" \
	    -background red \
	    -command {destroy [winfo toplevel %W]}
    grid $w.ldef   -row 0 -column 0 -columnspan 2 -sticky w -padx 5 -pady 10
    grid $w.ltitle -row 1 -column 0 -columnspan 2 -sticky w -padx 5 -pady 5
    grid $wf       -row 2 -column 0 -columnspan 2 -sticky news -padx 5 -pady 5
    grid $w.bclose -row 3 -column 0 -sticky w -pady {20 10} -padx 5
    grid $w.bsum   -row 3 -column 1 -sticky e -pady {20 10} -padx 5

    FenetreAuCentre $w

    return
}


proc DefineProject {p} {
    global OPjt PBV

    set w $OPjt(Window)

    label $w.ldef \
	    -text "Creating new Ordalie project : $p" \
	    -font "Helvetica 14 bold" \
	    -anchor w -justify left
    set OPjt(Label) $w.ltitre
    label $w.ltitre \
	    -text "Processing alignment files ...." \
	    -anchor w -justify left
    set OPjt(Progbar) $w.prg
    ttk::progressbar $w.prg \
	    -variable PBV

    
    grid $w.ldef   -row 0 -column 0 -sticky w  -pady 10 -padx 5
    grid $w.ltitre -row 1 -column 0 -sticky w  -padx 5
    grid $w.prg    -row 2 -column 0 -sticky ew -padx 5 -pady {5 15}
    FenetreAuCentre $w
    update idletasks

    CheckFiles

    return
}


proc CheckFiles {} {
    global OPjt PBV

    set Dir $OPjt(Dir)
    # Check for alignment files
    set Lf [lsort -unique [glob -nocomplain -type f *]]
    set nfiles [llength $Lf]
    if {$nfiles == 0} {
	FaireLire "The project directory is empty !\nCan't do anything now ..."
	exit
    }

    # Cree arborescence ...
    file mkdir xml
    file mkdir ord
    file mkdir msf
    file mkdir tfa
    file mkdir aln
    file mkdir Web
    file mkdir Logs
    # checks if a file exists several times in 
    # different formats
    set Lroot [list]
    set ic 0
    set PBV 0.
    foreach f $Lf {
	puts "Treating $f"
	set ext [string tolower [file extension $f]]
	if {$ext eq "." || $ext eq ""} {
	    set ext [string tolower [FormatDuFichierSequence $f]]
	    if {$ext eq "unknown"} {
		FaireLire "Can't find the alignment type contained in\n$f"
		continue
	    }
	} else {
	    set ext [string range $ext 1 end]
	}
	switch $ext {
	    "fasta" - "tfasta" - "fa" {set ext "tfa"}
	    "macsim" {set ext "xml"}
	}
	if {$ext ni {xml ord msf tfa aln}} {
	    FaireLire "The file\n$f\nis not an alignment file : left out !"
	    continue
	}

	set cok [VerifieFormatAlignement $f $ext]
	if {! $cok} {
	    FaireLire "The file\n$f\nis not a [string toupper $ext] file !"
	    continue
	}
	set froot [file tail [file rootname $f]]
	file rename $f [file join $ext $f]

	# convert into ORD file if necessary
	if {$ext ne "ord"} {
	    set ford [file join ord ${froot}.ord]
	    if {[catch {exec {*}[CommandeOrdalie] [file join $ext $f] -convert ORD -outfile $ford 2>@1} Msg] || ! [file exists $ford]} {
		puts "Msg : $Msg"
		FaireLire "Problem converting file $f in Ordalie format !"
		continue
	    }
	}
	lappend OPjt(FType,$ext) [list $f $froot]
	incr ic
	set PBV [expr {$PBV + 100./$nfiles}]
	update idletasks
    }

    CreateProjectDB
    LoadProject $OPjt(Dir)

    return
}


proc CreateProjectDB {} {
    global OPjt db

    set Tbl "
    - files : recap des fichiers presents {
	. pk_files P
	. native_name T
	. nickname T
	. fileroot T
	. tfa I
	. msf I
	. aln I
	. rsf I
	. xml I
	. ord I
    }
    "

    set db [FabriqueDeTables $Tbl root "$OPjt(Dir).opjt"]

    $db eval {begin transaction}
    foreach k [array names OPjt "FType,*"] {
	foreach e {xml tfa msf rsf aln ord} {
	    set $e 0
	}
	lassign [split $k ,] tmp type
	set $type 1
	foreach fr [set OPjt($k)] {
	    lassign $fr file froot 
	    $db eval {insert into files values (NULL,$file,NULL,$froot,$tfa,$msf,$aln,$rsf,$xml,1)}
	}
    }
    $db eval {commit}
    $db close

    return
}


proc LanceProtDeProjet {f} {
    global OPjt

    set file [file join ord ${f}.ord]
    set log  [file join Logs $f]
    set cmd [list {*}[CommandeOrdalie] $file -project $OPjt(Dir) -savelog $log]

    exec {*}$cmd &

    return
}


proc CreateSummaryProject {} {
    global db FAPG

    set Lfroot [$db eval {select fileroot from files where ord=1}]

    FaireAttendre "Please wait ...\nProcessing files ..." 1
    set No 1
    foreach f $Lfroot {
	set FAPG [expr {100. * $No/[llength $Lfroot]}]
	update idletasks
	
	# same report as msainfo
	set fweb [file join Web $f.html]
	set cmd "set ::Logs2Do {LogInfosSeqsGlobales LogSeqInfoGlobales LogInfosClusters LogPCIStats LogLesCompositions}; MSAInfo HTML [list $fweb]"
	if {[catch {exec {*}[CommandeOrdalie] [file join ord $f.ord] -batch 1 -exe $cmd 2>@1} Msg]} {
	    puts "Msg : $Msg"
	}
	if {! [file exists $fweb]} {
	    FaireLire "A problem occured when creating the output file for protein $f"
	}
	incr No
    }
    FaireLaSuite

    return
}

