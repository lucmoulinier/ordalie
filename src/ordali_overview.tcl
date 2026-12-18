
#
#
# --- ordali_overview.tcl
#
#
# Routines to manage the 'overview' window
#

proc PrintOverview {w {format png}} {
    raise [winfo toplevel $w]
    raise $w
    update idletasks

    package require Img
    set img [image create photo -format window -data $w]
    update idletasks

    set outfile [DemandeEtSauveFichier $format]
    if {$outfile eq ""} {return}

    $img write $outfile -format $format

    image delete $img
    update

    return
}


proc InitCentreOverview {Id {Vue ""}} {
    global Ovw
    # At overview creation,
    # creates the mark on the overview of the center of the 
    # center of the visible zone of the alignment,
    # and the square of the visible region

    set wc [set Ovw(O$Id,w)]
    set Wdt [$wc cget -width]
    set Hgt [$wc cget -height]

    # draw the visible zone of the alignment on the overview
    lassign [VisiblePartOfAlignment $Vue] xm ym xx yx
    # back to canvas coords
    set xcm [expr {round(1.0*$xm/[set Ovw(O$Id,Width)] *$Wdt)}]
    set ycm [expr {round(1.0*$ym/[set Ovw(O$Id,Height)]*$Hgt)}]
    set xcx [expr {round(1.0*$xx/[set Ovw(O$Id,Width)] *$Wdt)}]
    set ycx [expr {round(1.0*$yx/[set Ovw(O$Id,Height)]*$Hgt)}]
    if {[info exists Ovw(O$Id,TagRegion)]} {
	$wc delete [set Ovw(O$Id,TagRegion)]
    }
    set Ovw(O$Id,TagRegion) [$wc create rectangle \
				 $xcm $ycm $xcx $ycx \
				 -dash {3 3} \
				 -outline black \
				 -width 2 \
				 -tag algtRegion]

    # center of the region (already in canvas coords)
    set x [expr {round(($xcm + $xcx)/2.)}]
    set y [expr {round(($ycm + $ycx)/2.)}]
    # create a mark for the new centre on the overview
    if {[info exists Ovw(O$Id,TagCentre)]} {
	$wc delete [set Ovw(O$Id,TagCentre)]
    }
    set Ovw(O$Id,TagCentre) [$wc create oval \
				 [expr {$x-2}] [expr {$y-2}] [expr {$x+2}] [expr {$y+2}] \
				 -fill white \
				 -outline black \
				 -tags algtCentre]

    # keep the Show/Hide choice
    ShowHideOverviewRegion $Id

    return
}


proc ShowHideOverviewRegion {Id} {
    global Ovw
    
    set wc [set Ovw(O$Id,w)]
    if {! [info exists Ovw(O$Id,TagCentre)]} {
	return
    }

    if {$Ovw(O$Id,ShowRegion)} {
	$wc itemconfigure $Ovw(O$Id,TagCentre) -state normal
	$wc itemconfigure $Ovw(O$Id,TagRegion) -state normal
    } else {
	$wc itemconfigure $Ovw(O$Id,TagCentre) -state hidden
	$wc itemconfigure $Ovw(O$Id,TagRegion) -state hidden
    }

    return
}


proc CentreOverview {Id x y} {
    global NomTextSeq NomNomSeq WTexteRegle Ovw

    if {[InSeqlabMode]} {
	return
    }
    if {[set Ovw(O$Id,Mac)] != [MacCourant]} {
	FaireLire "Warning !\nThis overview does not correspond to the actual Instance !\nIt was drawn for another instance of the alignment."
	return
    }
    
    set wc [set Ovw(O$Id,w)]
    set Wdt [$wc cget -width]
    set Hgt [$wc cget -height]

    # re-center alignment window
    set xt [expr {round(1.0*$x/$Wdt*[set Ovw(O$Id,Width)])}]
    set yt [expr {round(1.0*$y/$Hgt*[set Ovw(O$Id,Height)])}]
    # indices of the alignment start at line 1, column 0
    set xt [expr {max(0, min($xt, [set Ovw(O$Id,Width)]-1))}]
    set yt [expr {max(1, min($yt, [set Ovw(O$Id,Height)]))}]
    $NomTextSeq  see $yt.$xt
    $NomNomSeq   see $yt.1
    $WTexteRegle see 1.$xt
    update idletasks

    # draw the visible zone of the alignment and its centre
    InitCentreOverview $Id
    
    return
}


proc CalculeOverview {Id {Vue ""}} {
    # Vue : data of an instance which is not displayed (VueDuMac)
    global NomTextSeq Ovw
    
    set wc [set Ovw(O$Id,w)]
    # the whole alignment
    if {$Vue eq ""} {
	set Twdt [LongueurDeLAlignement]
	set Lseqs [$NomTextSeq output all]
	set LNoms $::LNOrdali
    } else {
	set Twdt [dict get $Vue Width]
	set Lseqs [dict get $Vue LSeqs]
	set LNoms [dict get $Vue LNoms]
    }
    set Thgt [llength $Lseqs]
    set Ovw(O$Id,Width)  $Twdt
    set Ovw(O$Id,Height) $Thgt
    # order of the sequences of the overview (annotations)
    set Ovw(O$Id,LNoms) $LNoms
    
    set Ovw(O$Id,WidthOri)  600.
    set Ovw(O$Id,HeightOri) 400.

    set fx [expr {1.* $Ovw(O$Id,WidthOri)/$Twdt}]
    set fy [expr {1.* $Ovw(O$Id,HeightOri)/$Thgt}]
    if {$fx >= 1.} {
	set Ovw(O$Id,WidthOri) $Twdt
	set fx 1.0
    }
    if {$fy >= 1.} {
	set Ovw(O$Id,HeightOri) $Thgt
	set fy 1.0
    }
    set Ovw(O$Id,ScaOriX) [expr {int($fx * 100.)}]
    set Ovw(O$Id,ScaOriY) [expr {int($fy * 100.)}]

    $wc configure -height $Ovw(O$Id,HeightOri) -width $Ovw(O$Id,WidthOri)

    # create original image : one gray byte per residue (PGM format),
    # 10 times faster than 'put' with the list of the colors.
    # Letters in gray (#888), everything else in white (#fff)
    set f \x88
    set b \xff
    set Lmap [list . $b " " $b - $b * $b ~ $b "?" $b]
    foreach c [split ABCDEFGHIJKLMNOPQRSTUVWXYZ ""] {
	lappend Lmap $c $f [string tolower $c] $f
    }
    set Data [binary format a* "P5\n$Twdt $Thgt\n255\n"]
    foreach l $Lseqs {
	set l [string map $Lmap [format "%-*s" $Twdt $l]]
	append Data [binary format a* [regsub -all {[^\x88\xff]} $l $b]]
    }
    set img [image create photo -format ppm -data $Data]
    unset Data
    
    # subsample image if necessary
    LRI::imgtransform $img -scalex [expr {int($fx  * 100)}] -scaley [expr {int($fy * 100.)}]
    if {! [info exists Ovw(O$Id,ScaleTot)] || $Ovw(O$Id,ScaleTot) eq ""} {
	set Ovw(O$Id,ScaleTot) {}
    } else {
	set St [expr int(100*[join [set Ovw(O$Id,ScaleTot)] *])]
	LRI::imgtransform $img -scale $St
	# the canvas keeps the size given by the zoom (+/- buttons)
	set Sc [expr [join [set Ovw(O$Id,ScaleTot)] *]]
	$wc configure \
	    -width  [expr {int($Ovw(O$Id,WidthOri)*$Sc)}] \
	    -height [expr {int($Ovw(O$Id,HeightOri)*$Sc)}]
    }
    update
    
    set TOri [$wc create image 0 0 \
		  -image $img \
		  -anchor nw \
		  -tags algt]
    set Ovw(O$Id,Images) $img
    set Ovw(O$Id,FOri) $TOri
    set Ovw(O$Id,FeatAff) {}

    InitCentreOverview $Id $Vue
    bind $wc <Button-1> [list CentreOverview $Id %x %y]

    return
}


proc DessineFeatureSurOverview {Id w ft {Show 1} {DeBtn 0} {Vue ""}} {
    # Vue : data of an instance which is not displayed (VueDuMac)
    global TabSF Ovw

    if {$DeBtn && ( [set Ovw(O$Id,Feat)] ne "automatic" ) } {
	return
    }
    
    set wc [set Ovw(O$Id,w)]
    set Ovft [set Ovw(O$Id,Feat)]

    if {$Ovft ne "automatic" || ( $ft eq "None" && $Ovft eq "automatic") } {
	set FOri [set Ovw(O$Id,FOri)]
	$wc raise $FOri
	MonteAnnotationsOverview $Id
	update
	if {$ft eq "None"} {
	    return
	}
    }
    if {! $DeBtn && $ft eq "automatic"} {
	return
    }

    # Feature deja calculee, monte ou descend
    if {[info exists Ovw(O$Id,$ft)]} {
	if {! $Show} {
	    $wc lower [set Ovw(O$Id,$ft)]
	    set lf [set Ovw(O$Id,FeatAff)]
	    set i [lsearch -exact $lf $ft]
	    set lf [lreplace $lf $i $i]
	    set Ovw(O$Id,FeatAff) [linsert $lf 0 $ft]
	} else {
	    $wc raise [set Ovw(O$Id,$ft)]
	}
	MonteAnnotationsOverview $Id
	update idletasks

	return
    }

    # the image is computed from the data of the current instance :
    # never for an overview of another instance
    if {$Vue eq "" && $Ovw(O$Id,Mac) != [MacCourant]} {
	return
    }
    if {$Vue ne ""} {
	array set Tft [dict get $Vue Feats $ft]
    }

    # Calcul image de la feature
    # adjacent features of the same color are merged into runs
    # (color first last), one list per sequence, in the order of the
    # features
    set Lrows {}
    foreach n $Ovw(O$Id,LNoms) {
	set Lruns {}
	if {[string trim $n] eq ""} {
	    set Lelt {}
	} elseif {$Vue ne ""} {
	    set Lelt [expr {[info exists Tft($n)] ? $Tft($n) : {}}]
	} else {
	    set Lelt [expr {[info exists TabSF($n,$ft)] ? $TabSF($n,$ft) : {}}]
	}
	if {$Lelt ne {}} {
	    set rd ""
	    foreach e $Lelt {
		# as DecortiqueUneFeature (100000 calls for a Cons-)
		lassign $e k d k f k col
		if {$col eq ""} {continue}
		if {$rd ne "" && $col eq $rc && $d == $rf + 1} {
		    set rf $f
		    continue
		}
		if {$rd ne ""} {
		    lappend Lruns $rc $rd $rf
		}
		lassign [list $col $d $f] rc rd rf
	    }
	    if {$rd ne ""} {
		lappend Lruns $rc $rd $rf
	    }
	}
	lappend Lrows $Lruns
    }
    set img [ImageDesPlages $Lrows]
    LRI::imgtransform $img -scalex $Ovw(O$Id,ScaOriX) -scaley $Ovw(O$Id,ScaOriY)
    if {[set Ovw(O$Id,ScaleTot)] != {}} {
	set St [expr int(100*[join [set Ovw(O$Id,ScaleTot)] *])]
	LRI::imgtransform $img -scale $St
    }

    set tag [$wc create image 0 0 \
		 -image $img \
		 -anchor nw \
		 -tags [list FX_${ft} ImgFeature]]
    lappend Ovw(O$Id,Images) $img
    set Ovw(O$Id,$ft) $tag
    if {$ft ne "automatic"} {
	set Ovw(O$Id,FeatAff) {}
    }
    lappend Ovw(O$Id,FeatAff) $ft

    MonteAnnotationsOverview $Id
    update idletasks

    return
}


proc ImageDesPlages {Lrows} {
    # transparent image with, for each line, colored runs : list of
    # color, first and last column. The last ones are drawn over the
    # first ones. The image stops at the last colored line and column.
    # Built as a PNG (palette, color 0 transparent) : a 'put' takes
    # 100 us, and a Cons- feature needs several thousands of them
    set wdt 0
    set hgt 0
    set y 0
    foreach Lruns $Lrows {
	incr y
	foreach {c d f} $Lruns {
	    if {! [info exists Ic($c)]} {
		set Ic($c) [expr {[array size Ic] + 1}]
	    }
	    if {$f >= $wdt} {
		set wdt [expr {$f + 1}]
	    }
	    set hgt $y
	}
    }
    if {! $hgt} {
	return [image create photo]
    }
    if {[array size Ic] > 255} {
	# more colors than a palette
	set img [image create photo]
	set y -1
	foreach Lruns $Lrows {
	    incr y
	    foreach {c d f} $Lruns {
		$img put $c -to $d $y [expr {$f+1}] [expr {$y+1}]
	    }
	}
	return $img
    }

    set Pal(0) [binary format ccc 0 0 0]
    foreach c [array names Ic] {
	set Pal($Ic($c)) [binary format ccc {*}[lmap v [winfo rgb . $c] {expr {$v/256}}]]
    }
    set pal ""
    for {set i 0} {$i <= [array size Ic]} {incr i} {
	append pal $Pal($i)
    }

    set z [zlib stream compress -level 1]
    set Lprev "-"
    foreach Lruns [lrange $Lrows 0 $hgt-1] {
	if {$Lruns ne $Lprev} {
	    set Lprev $Lruns
	    set row ""
	    set lg 0
	    foreach {c d f} $Lruns {
		set x [format %c $Ic($c)]
		if {$d >= $lg} {
		    append row [string repeat \x00 [expr {$d-$lg}]] [string repeat $x [expr {$f-$d+1}]]
		    set lg [expr {$f+1}]
		} elseif {$f >= $d} {
		    # over the runs already drawn
		    if {$f >= $lg} {
			append row [string repeat \x00 [expr {$f+1-$lg}]]
			set lg [expr {$f+1}]
		    }
		    set row [string range $row 0 $d-1][string repeat $x [expr {$f-$d+1}]][string range $row $f+1 end]
		}
	    }
	    # filter 0, then one byte per pixel
	    set row [binary format ca$wdt 0 [binary format a* $row]]
	}
	$z put $row
    }
    $z finalize
    set png [binary format c* {137 80 78 71 13 10 26 10}]
    foreach {t d} [list \
		       IHDR [binary format IIccccc $wdt $hgt 8 3 0 0 0] \
		       PLTE $pal \
		       tRNS [binary format c 0] \
		       IDAT [$z get] \
		       IEND ""] {
	set d [binary format a4a* $t $d]
	append png [binary format I [expr {[string length $d]-4}]] $d [binary format I [zlib crc32 $d]]
    }
    $z close

    return [image create photo -format png -data $png]
}


proc MonteAnnotationsOverview {Id} {
    # annotations above the features, region and centre on top
    global Ovw

    set wc $Ovw(O$Id,w)
    $wc raise AnnoOvw
    $wc raise $Ovw(O$Id,TagCentre)
    $wc raise $Ovw(O$Id,TagRegion)

    return
}


proc DessineAnnotationsSurOverview {Id} {
    # annotations of the instance of the overview, as rectangles
    # (one per sequence segment) with their text in a balloon
    global Ovw db

    set wc $Ovw(O$Id,w)
    $wc delete AnnoOvw
    if {! [info exists Ovw(O$Id,ShowAnno)] || ! $Ovw(O$Id,ShowAnno)} {
	return
    }

    # same scale as the region (InitCentreOverview)
    set sx [expr {1.0*[$wc cget -width] /$Ovw(O$Id,Width)}]
    set sy [expr {1.0*[$wc cget -height]/$Ovw(O$Id,Height)}]
    # current instance : its annotations in memory (AnnoMac, maybe not
    # saved yet). Other instances : as saved in the db
    set pkmac $Ovw(O$Id,Mac)
    if {$pkmac == [MacCourant] && [info exists ::AnnoMac]} {
	set Lanno [concat {*}$::AnnoMac]
    } else {
	set Lanno [$db eval {select pk_annotation, annotation, color, zone from annotation where pk_snap = $pkmac order by pk_annotation}]
    }
    foreach {pk_annotation annotation color zone} $Lanno {
	set tag "AnnoOvw_$pk_annotation"
	foreach e $zone {
	    if {[regexp {^[0-9]+\.[0-9]+$} [lindex $zone 0]]} {
		# zone of older versions : "y.x1 y.x2" ...
		break
	    }
	    lassign $e nom x1 x2
	    set y [lsearch -exact $Ovw(O$Id,LNoms) $nom]
	    if {$y == -1} {
		continue
	    }
	    # at least 2 pixels : visible when the overview is small
	    set cx1 [expr {$x1*$sx}]
	    set cx2 [expr {max(($x2+1)*$sx, $cx1+2)}]
	    set cy1 [expr {$y*$sy}]
	    set cy2 [expr {max(($y+1)*$sy, $cy1+2)}]
	    $wc create rectangle $cx1 $cy1 $cx2 $cy2 \
		-fill $color -outline black -width 1 \
		-tags [list AnnoOvw $tag]
	}
	if {$annotation ne ""} {
	    $wc bind $tag <Enter> [list BulleAnnotationOverview $wc $annotation %x %y]
	    $wc bind $tag <Leave> [list after 1 $wc delete cballoon]
	}
    }
    MonteAnnotationsOverview $Id

    return
}


proc BulleAnnotationOverview {w text x y} {
    # balloon beside the pointer, and not pickable : under the
    # pointer, it would make the pointer leave the rectangle
    # (Leave deletes the balloon, Enter shows it again ... endlessly)
    ShowBalloonOnItem $w $text [expr {$x+12}] [expr {$y-6}]
    $w itemconfigure cballoon -state disabled

    return
}


proc RafraichitAnnotationsOverviews {} {
    # annotations of the current instance changed (annotation
    # mode left with Return) : redraw them on its overviews
    global Ovw

    if {! [info exists Ovw(Liste)]} {
	return
    }
    foreach Id $Ovw(Liste) {
	if {$Ovw(O$Id,Mac) == [MacCourant]} {
	    DessineAnnotationsSurOverview $Id
	}
    }

    return
}


proc ChangeEchelleOverview {Id quoi} {
    global Ovw

    set wc [set Ovw(O$Id,w)]
    if {$quoi eq "moins"} {
	# inverse of "plus" : + then - gives the size back
	set Scale [expr {1/1.2}]
    } else {
	set Scale 1.2
    }

    set Ch [expr {int([$wc cget -height]*$Scale)}]
    set Cw [expr {int([$wc cget -width] *$Scale)}]
    # taille minimale et maximale de la fenetre
    if {$Cw <= 300 || $Cw > 4000} {return}

    lappend Ovw(O$Id,ScaleTot) $Scale
    set Ovw(O$Id,Scale) $Scale

    $wc configure -width $Cw -height $Ch

    # Scale toute les images
    foreach i [$wc find all] {
	if {[$wc type $i] eq "image"} {
	    set img [$wc itemcget $i -image]
	    LRI::imgtransform $img -scale [expr {int($Scale*100)}]
	    $wc itemconfigure $i -image $img
	} else {
	    $wc delete $i
	}
    }
    
    # overview of another instance : its images are only scaled, the
    # visible region is the one of the current instance
    if {$Ovw(O$Id,Mac) == [MacCourant]} {
	DessineFeatureSurOverview $Id $wc [set Ovw(O$Id,Feat)]

	# region and centre have been deleted : draw them again
	InitCentreOverview $Id
    }
    # annotations too
    DessineAnnotationsSurOverview $Id
    
    return
}


proc DetruitOverview {{Id ""}} {
    global Ovw ListeTypesDeFeatures

    if {$Id eq ""} {
	set Lids [set Ovw(Liste)]
    } else {
	set Lids $Id
    }

    foreach id $Lids {
	set i [lsearch -exact [set Ovw(Liste)] $id]
	set Ovw(Liste) [lreplace [set Ovw(Liste)] $i $i]
	
	if {[info exists Ovw(O$id,Images)]} {
	    foreach img $Ovw(O$id,Images) {
		catch {image delete $img}
	    }
	}
	array unset Ovw "O$id,*"
	if {[winfo exists ".overview$id"]} {
	    wm protocol ".overview$id" WM_DELETE_WINDOW ""
	    destroy ".overview$id"
	}
    }

    if {$Ovw(Liste) == {}} {
	unset -nocomplain Ovw
	
	trace remove variable ListeTypesDeFeatures write MetAJourFeaturesOverview
	trace remove execution MetAJourNomsEtSeqs leave MetAJourOverview
    }

    update idletasks

    return
}


proc MetAJourOverviewNo {i} {
    global Ovw

    if {[InSeqlabMode]} {
	return
    }

    if {[set Ovw(O$i,Mac)] != [MacCourant]} {
	return
    }

    # start again from scratch : delete drawings and images
    set lf [lreverse [set Ovw(O$i,FeatAff)]]
    [set Ovw(O$i,w)] delete all
    foreach img $Ovw(O$i,Images) {
	catch {image delete $img}
    }
    set Ovw(O$i,Images) {}
    foreach j $lf {
	unset -nocomplain Ovw(O$i,$j)
    }
    unset -nocomplain Ovw(O$i,TagCentre) Ovw(O$i,TagRegion)

    CalculeOverview $i
    set Ovw(O$i,FeatAff) {}
    foreach j $lf {
	DessineFeatureSurOverview $i "" $j 1
    }
    DessineAnnotationsSurOverview $i
    
    return
}


proc MetAJourOverview {n1 n2 n3 op} {
    global Ovw LNDG SDG

    if {! [info exists Ovw]} {
	return
    }

    if {$LNDG eq ""} {
	return
    }

    # Consider overviews of the current Mac
    set macCurrent [MacCourant]
    set Lids {}
    foreach id [set Ovw(Liste)] {
	if {[set Ovw(O$id,Mac)] == $macCurrent} {
	    lappend Lids $id
	}
	}

    FaireAttendre "Please Wait ...\nUpdating overviews ..."
    foreach id $Lids {
	# redraw only if groups have changed
	set diff 0
	if {! [lequal $LNDG $Ovw(O$id,LGroupes)]} {
	    set diff 1
	} else {
	    unset -nocomplain Og
	    array set Og [set Ovw(O$id,LSeqGroupes)]
	    foreach g $LNDG {
		if {! [info exists Og($g)] || ! [info exists SDG($g)] || [lor $SDG($g) $Og($g)] != {}} {
		    set diff 1
		    break
		}
	    }
	}
	if {$diff == 0} {
	    continue
	}

	MetAJourOverviewNo $id

	set Ovw(O$id,LGroupes) $LNDG
	set Ovw(O$id,LSeqGroupes) [array get SDG]
    }

    FaireLaSuite

    return
}


proc MetAJourDessinOverview {Id w {f None} {etat 1}} {
    global Ovw
    
    # No overview windows
    set Ltoplevels [winfo children .]
    if {[lsearch -regexp $Ltoplevels {\.overview}] == -1} {
	return
    }
    if {[InSeqlabMode]} {
	return
    }
    if {! [info exists Ovw]} {
	return
    }

    if {$Id == -1} {
	set DeBtn 1
	set Li [set Ovw(Liste)]
    } else {
	set DeBtn 0
	set Li $Id
	set f [set Ovw(O$Id,Feat)]
	# features of an overview of another instance can not be
	# computed : the list goes back to the feature displayed
	if {$Ovw(O$Id,Mac) != [MacCourant]} {
	    set Ovw(O$Id,Feat) $Ovw(O$Id,FeatPrec)
	    set nm [lindex [NomDeMac $Ovw(O$Id,Mac)] 0]
	    FaireLire "Warning !\nThis overview does not correspond to the actual Instance !\nIt was drawn for another instance of the alignment ($nm).\nDisplay this instance to show its features."
	    return
	}
	set Ovw(O$Id,FeatPrec) $f
    }

    # Determine Overview ACTIVE
    set ni {}
    foreach i $Li {
	if {[set Ovw(O$i,Mac)] == [MacCourant]} {
	    lappend ni $i
	}
    }
    if {$ni == {}} {
	return
    } else {
	set Li $ni
    }

    if {$f eq "automatic"} {
	# one overview at a time
	foreach i $Li {
	    DessineFeatureSurOverview $i "" "None" $etat $DeBtn
	}
	set Lf [LesBoutonsEnfonces]
    } else {
	set Lf $f
    }

    foreach Id $Li {
	foreach f $Lf {
	    DessineFeatureSurOverview $Id "" $f $etat $DeBtn
	}
    }

    return
}


proc MetAJourFeaturesOverview {{Id ""} {n2 ""} {op ""} {Vue ""}} {
    # Vue : data of an instance which is not displayed (VueDuMac)
    global Ovw ListeTypesDeFeatures

    # if called from a 'trace' statement
    if {$Id eq "ListeTypesDeFeatures"} {
	set Id ""
    }
    
    if {$Vue eq ""} {
	set LFeat $ListeTypesDeFeatures
    } else {
	set LFeat [dict get $Vue Types]
    }
    set LFeat [linsert $LFeat 0 "None" "automatic"]
    set ic [lsearch $LFeat "Clear"]
    if {$ic != -1} {
	set LFeat [lreplace $LFeat $ic $ic]
    }
    set CmbWdt [PlusLongEltDe $LFeat]

    if {$Id ne ""} {
	set Lids $Id
    } elseif {[info exists Ovw(Liste)]} {
	set Lids {}
	foreach Id $Ovw(Liste) {
	    if {$Ovw(O$Id,Mac) == [MacCourant]} {
		lappend Lids $Id
	    }
	}
    } else {
	set Lids {}
    }
    foreach Id $Lids {
	set Ovw(O$Id,FeatWidth) $CmbWdt
	set Ovw(O$Id,LFeat) $LFeat
	# update the combobox of an existing overview window
	set cb ".overview$Id.btn.combo"
	if {[winfo exists $cb]} {
	    $cb configure -values $LFeat -width $CmbWdt
	}
    }

    return
}


proc VisiblePartOfAlignment {{Vue ""}} {
    lassign [$::NomTextSeq xview] fxm fxx
    lassign [$::NomTextSeq yview] fym fyx
    if {$Vue ne ""} {
	# instance not displayed : what the window would show of it,
	# from its first sequence and column
	set nx [dict get $Vue Width]
	set ny [llength [dict get $Vue LNoms]]
	if {$fxm == 0. && $fxx == 1.} {
	    # whole sequences seen : size of the window in characters
	    set vx [expr {[winfo width $::NomTextSeq]/max(1, [font measure [$::NomTextSeq cget -font] "A"])}]
	} else {
	    set vx [expr {round(($fxx-$fxm)*[LongueurDeLAlignement])}]
	}
	if {$fym == 0. && $fyx == 1.} {
	    set vy [expr {[winfo height $::NomTextSeq]/max(1, [font metrics [$::NomTextSeq cget -font] -linespace])}]
	} else {
	    set vy [expr {round(($fyx-$fym)*[llength $::LNOrdali])}]
	}
	return [list 0. 0. [expr {min($vx, $nx)}] [expr {min($vy, $ny)}]]
    }
    set Lgt [LongueurDeLAlignement]
    set xm [expr {$Lgt*$fxm}]
    set xx [expr {$Lgt*$fxx}]
    set Nseq [llength $::LNOrdali]
    set ym [expr {$Nseq*$fym}]
    set yx [expr {$Nseq*$fyx}]

    return [list $xm $ym $xx $yx]
}

proc AfficheFenetreOverview {Id} {
    global Ovw

    set w ".overview$Id"
    toplevel $w
    set inst ""
    if {[info exists Ovw(O$Id,Mac)]} {set pkm $Ovw(O$Id,Mac)}
    if {[info exists pkm] && ! [catch {$::db onecolumn {select name from snapshot where pk_snap = :pkm}} nm] && $nm ne ""} {
	set inst " - Instance $nm"
    }
    wm title $w "Overview No $Id$inst"
    wm iconname $w "Overview $Id"
    wm protocol $w WM_DELETE_WINDOW KillParLaCroix
    wm resizable $w 0 0

    grid columnconfig $w 0 -weight 1
    grid rowconfig    $w 0 -weight 1
    
    set Ovw(O$Id,w) "$w.c"
    set wc "$w.c"
    canvas $w.c \
	-height 400 \
	-width  600 \
	-background white
    frame $w.btn
    grid $w.c   -row 0 -column 0 -sticky news
    grid $w.btn -row 1 -column 0 -sticky ew -pady 10

    grid columnconfig $w.btn all -weight 0
    ttk::combobox $w.btn.combo \
	-background white \
	-state readonly \
	-height 0 \
	-textvariable Ovw(O$Id,Feat) \
	-values $Ovw(O$Id,LFeat) \
	-width $Ovw(O$Id,FeatWidth)
    $w.btn.combo index 0
    bind $w.btn.combo <<ComboboxSelected>> "MetAJourDessinOverview $Id %W"
    frame $w.btn.fpm
    button $w.btn.fpm.btm \
	-text "-" \
	-background cyan \
	-command [list ChangeEchelleOverview $Id "moins"]
    button $w.btn.fpm.btp \
	-text "+" \
	-background cyan \
	-command [list ChangeEchelleOverview $Id "plus"]
    grid $w.btn.fpm.btm -row 0 -column 0
    grid $w.btn.fpm.btp -row 0 -column 1

    checkbutton $w.btn.cksh \
	-text "Show/Hide region" \
	-relief flat \
	-background white \
	-onvalue 1 \
	-offvalue 0 \
	-variable Ovw(O$Id,ShowRegion) \
	-command [list ShowHideOverviewRegion $Id]

    checkbutton $w.btn.ckann \
	-text "Annotations" \
	-relief flat \
	-background white \
	-onvalue 1 \
	-offvalue 0 \
	-variable Ovw(O$Id,ShowAnno) \
	-command [list DessineAnnotationsSurOverview $Id]

    button $w.btn.btprt \
	-text "Print" \
	-background yellow \
	-command "PrintOverview $wc png"

    button $w.btn.btclose \
	-text "Close" \
	-background green1 \
	-command [list DetruitOverview $Id]
    grid $w.btn.combo   -row 0 -column 0
    grid $w.btn.fpm     -row 0 -column 1
    grid $w.btn.cksh -row 0 -column 2
    grid $w.btn.ckann   -row 0 -column 3
    grid $w.btn.btprt   -row 0 -column 4
    grid $w.btn.btclose -row 0 -column 5
    grid columnconfig $w.btn all -weight 1

    return $w
}


proc VueDuMac {mac Lft} {
    # What is needed to draw an overview of an instance without displaying
    # it, read in the db as CreeVue does :
    #   Mac LNDG SDG       instance, groups
    #   LNoms LSeqs Width  lines of the alignment (names, sequences), columns
    #   Types              features of the instance
    #   Feats              feature (those of Lft) -> sequence -> elements
    # Returns an empty string when CreeVue must compute something (feature
    # of a conservation which is not in the db).
    global db ListeTypesDeFeatures

    set LNDG [ReordonneGroupes [GroupesDuMac $mac SDG]]
    foreach {n s} [$db eval {select sa.seqname, sa.seq from seqali as sa, ln_snapshot_seqali as lms where lms.pk_snap=$mac and lms.pk_seqali=sa.pk_seqali}] {
	set Sequences($n) $s
    }
    lassign [NomsEtSeqsParGroupe $LNDG SDG Sequences] LNoms LSeqs
    set wdt [tcl::mathfunc::max {*}[lmap s $LSeqs {string length $s}]]

    set Types [lsort [$db eval {select distinct fi.ftype from ln_snapshot_seqali as lms
	cross join ln_seqali_featali as lsf cross join featali as fi
	where lms.pk_snap=$mac and lsf.pk_snap=$mac and lsf.pk_seqali=lms.pk_seqali and fi.pk_featali=lsf.pk_featali}]]
    foreach nom [$db eval {select name from colmeasure where pk_snap=$mac}] {
	if {[string range $nom 0 3] ne "Cons"} {
	    set nom "Cons-$nom"
	}
	if {$nom ni $Types} {
	    return ""
	}
    }

    set Feats [dict create]
    foreach ft $Lft {
	if {$ft ni $Types} {
	    continue
	}
	unset -nocomplain T
	$db eval {select sa.seqname as n, fi.fstart as d, fi.fstop as f, fi.fcolor as c, fi.fscore as s, fi.fnote as t, fi.fcsys as y
	    from ln_snapshot_seqali as lms cross join seqali as sa
	    cross join ln_seqali_featali as lsf cross join featali as fi
	    where lms.pk_snap=$mac and sa.pk_seqali=lms.pk_seqali
	    and lsf.pk_snap=$mac and lsf.pk_seqali=lms.pk_seqali
	    and fi.pk_featali=lsf.pk_featali and fi.ftype=$ft
	    order by lsf.pk_snap, lsf.pk_seqali, lsf.pk_featali} {
	    lappend T($n) [list fstart $d fstop $f fcolor $c fscore $s fnote $t fcsys $y]
	}
	if {[string match "Cons-*" $ft]} {
	    # ORD saved before the fix of the doubled conservation
	    # features (CreeVue) : each element once, order kept
	    foreach n [array names T] {
		if {[llength [lsort -unique $T($n)]] != [llength $T($n)]} {
		    set Vu [dict create]
		    foreach e $T($n) {
			dict set Vu $e 1
		    }
		    set T($n) [dict keys $Vu]
		}
	    }
	}
	dict set Feats $ft [array get T]
    }

    return [dict create Mac $mac LNDG $LNDG SDG [array get SDG] \
		LNoms $LNoms LSeqs $LSeqs Width $wdt Types $Types Feats $Feats]
}


proc AfficheOverview {{Restore {}} {Vue {}}} {
    # Restore : settings of an overview saved in an ORD file
    # (RestaureFenetresORD) : Feat FeatAff ShowRegion ShowAnno ScaleTot
    # Vue : data of an instance which is not displayed (VueDuMac), the
    # current instance by default
    global Ovw FrmBtnFea LNDG SDG ListeTypesDeFeatures

    # alignement vide
    if {[TypeAli] eq "pasdali"} {
	return
    }
    if {[InSeqlabMode]} {
	FaireLire "Not available in Editor mode !"
	return
    }
    
    FaireAttendre "Please wait ...\nDrawing alignment overview ..."

    # configure features
    if {! [info exists Ovw(Liste)]} {
	set Ovw(Liste) {}
	set Id 1
    } else {
	set Id [expr {[lindex [set Ovw(Liste)] end] + 1}]
    }
    lappend Ovw(Liste) $Id
    
    # define new overview
    set Ovw(O$Id,Feat) "automatic"
    set Ovw(O$Id,ShowRegion) 1
    # annotations shown if they are shown on the alignment
    # ("Annotations" button of the instance bar)
    set Ovw(O$Id,ShowAnno) 0
    if {[info exists ::WOrdali(BoutAnno)] && [winfo exists $::WOrdali(BoutAnno)]} {
	set Ovw(O$Id,ShowAnno) [EtatBouton $::WOrdali(BoutAnno)]
    }
    if {$Vue eq ""} {
	set Ovw(O$Id,Mac) [MacCourant]
	set Ovw(O$Id,LGroupes) $LNDG
	set Ovw(O$Id,LSeqGroupes) [array get SDG]
	set Types $ListeTypesDeFeatures
    } else {
	set Ovw(O$Id,Mac) [dict get $Vue Mac]
	set Ovw(O$Id,LGroupes) [dict get $Vue LNDG]
	set Ovw(O$Id,LSeqGroupes) [dict get $Vue SDG]
	set Types [dict get $Vue Types]
    }
    foreach k {Feat ShowRegion ShowAnno ScaleTot} {
	if {[dict exists $Restore $k]} {
	    set Ovw(O$Id,$k) [dict get $Restore $k]
	}
    }
    if {$Ovw(O$Id,Feat) ni [concat None automatic $Types]} {
	set Ovw(O$Id,Feat) "automatic"
    }
    set Ovw(O$Id,FeatPrec) $Ovw(O$Id,Feat)

    MetAJourFeaturesOverview $Id "" "" $Vue

    # Create overview window
    set w [AfficheFenetreOverview $Id]

    CalculeOverview $Id $Vue
    DessineAnnotationsSurOverview $Id

    # Display the feautres currently displayed on the 
    # alignment (if any) on the overview, or the ones it showed
    # when it was saved
    if {[dict exists $Restore FeatAff]} {
	foreach f [dict get $Restore FeatAff] {
	    if {$f in $Types} {
		DessineFeatureSurOverview $Id "" $f 1 0 $Vue
	    }
	}
	if {! $Ovw(O$Id,ShowRegion)} {
	    ShowHideOverviewRegion $Id
	}
    } elseif {[info exists FrmBtnFea] && [QuelMode] eq "feature"} {
	foreach c [winfo children $FrmBtnFea] {
	    if {[EtatDuBouton $c]} {
		set f [lindex [$c cget -command] 1]
		DessineFeatureSurOverview $Id "" $f 1
	    }
	}
    }

    FaireLaSuite .wover

    # traces are shared by all overviews : add them once
    if {[lsearch -exact [trace info execution MetAJourNomsEtSeqs] {leave MetAJourOverview}] == -1} {
	trace add execution MetAJourNomsEtSeqs leave MetAJourOverview
    }
    if {[lsearch -exact [trace info variable ListeTypesDeFeatures] {write MetAJourFeaturesOverview}] == -1} {
	trace add variable ListeTypesDeFeatures write MetAJourFeaturesOverview
    }

    # position new window
    set h 1
    foreach top [winfo children .] {
	if {[string first ".overview" $top] != 0} {
	    continue
	}
	if {$top eq $w} {
	    continue
	}
	incr h [winfo height $top]
    }
    wm geometry $w +0+$h

    update idletasks

    return $Id
}




