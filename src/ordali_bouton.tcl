#
# ordali_bouton.tcl
#
# Boutons sous macOS Aqua.
#
# Sous Tk Aqua, un "button" ignore -background et -activebackground : le
# fond reste blanc (boutons de features verts/rouges, boutons noirs de la
# vue 3D...). Sous Aqua seulement, InstalleBoutonsAqua remplace donc la
# commande "button" : un bouton y est un "label", qui accepte les
# couleurs, et qui se comporte comme un bouton :
#   - les options propres aux boutons (-command, -default, -overrelief,
#     -repeatdelay, -repeatinterval) sont gardees dans ::BtnAqua ;
#   - un label Aqua ignore aussi -activebackground/-activeforeground et
#     l'etat "active" : l'etat (-state), et les couleurs normales
#     (-background, -foreground) sont donc gardes dans ::BtnAqua, et
#     BoutonAquaAffiche montre les couleurs actives quand la souris est
#     sur le bouton, comme Tk. Une commande qui change -bg/-fg pendant le
#     survol change les couleurs normales, comme avec un vrai bouton ;
#   - la commande du widget connait invoke, flash, configure et cget ;
#   - les bindings de la classe BoutonAqua copient ceux de Tk sous Unix
#     (tk::ButtonEnter/Leave/Down/Up) : au relachement, le relief d'avant
#     le clic est remis AVANT de lancer la commande, si bien que les procs
#     qui lisent -relief (EtatDuBouton, ChangeEtatBouton) voient le vrai
#     etat du bouton.
# Sous X11 (Linux, ou Tk X11 sur Mac) et sous Windows, rien ne change.
#

proc InstalleBoutonsAqua {} {
    if {[info commands ::tk] eq "" || [tk windowingsystem] ne "aqua"} {
	return 0
    }
    if {[info commands ::BoutonTkOrigine] ne ""} {
	return 1
    }
    set ::BtnAqua(presse) ""
    set ::BtnAqua(dedans) ""
    rename ::button ::BoutonTkOrigine
    proc ::button {w args} {
	return [BoutonAqua $w {*}$args]
    }
    BindingsBoutonAqua

    return 1
}


proc OptionsPropresAuxBoutons {} {
    return {-command -default -overrelief -repeatdelay -repeatinterval}
}


proc OptionsGereesBoutonAqua {} {
    # options dont la valeur est gardee dans ::BtnAqua, et non lue sur
    # le label
    return [list {*}[OptionsPropresAuxBoutons] -background -foreground -state]
}


proc NomOptionBoutonAqua {o} {
    switch -- $o {
	"-bg" {return "-background"}
	"-fg" {return "-foreground"}
    }
    return $o
}


proc EstUnBoutonAqua {w} {
    return [info exists ::BtnAqua($w,-command)]
}


proc BoutonAqua {w args} {
    global BtnAqua

    if {[llength $args] % 2} {
	return -code error "value for \"[lindex $args end]\" missing"
    }

    # options propres aux boutons, gardees / options passees au label
    foreach o [OptionsPropresAuxBoutons] {
	set Garde($o) ""
    }
    set Llab {}
    foreach {o v} $args {
	if {[info exists Garde($o)]} {
	    set Garde($o) $v
	} else {
	    lappend Llab $o $v
	}
    }

    # valeurs par defaut d'un bouton X11, corrigees par la base
    # d'options (option add *Button.background ..., voir ChangeTkOptions) :
    # un vrai bouton, cree un instant, donne les valeurs de la base.
    array set Def {
	-background #d9d9d9
	-foreground #000000
	-activebackground #ececec
	-activeforeground #000000
	-disabledforeground #a3a3a3
    }
    if {! [catch {::BoutonTkOrigine $w} msg]} {
	foreach o [array names Def] {
	    set v [$w cget $o]
	    if {! [string match -nocase "system*" $v]} {
		set Def($o) $v
	    }
	}
	set Def(-font) [$w cget -font]
	destroy $w
    }

    set Lopt [list \
		  -relief raised -borderwidth 1 \
		  -padx 3m -pady 1m \
		  -highlightthickness 1]
    foreach o [array names Def] {
	lappend Lopt $o $Def($o)
    }
    set parent [string range $w 0 [expr {[string last . $w] - 1}]]
    if {$parent eq ""} {
	set parent .
    }
    if {[winfo exists $parent] && ! [catch {$parent cget -background} pbg]} {
	lappend Lopt -highlightbackground $pbg
    }

    label $w {*}$Lopt
    if {[catch {$w configure {*}$Llab} msg]} {
	destroy $w
	return -code error $msg
    }

    foreach o [OptionsPropresAuxBoutons] {
	set BtnAqua($w,$o) $Garde($o)
    }
    set BtnAqua($w,-background) [$w cget -background]
    set BtnAqua($w,-foreground) [$w cget -foreground]
    set BtnAqua($w,-state) [$w cget -state]
    set BtnAqua($w,actif) [expr {$BtnAqua($w,-state) eq "active"}]
    set BtnAqua($w,relief) [$w cget -relief]

    rename ::$w ::_BtnAqua$w
    interp alias {} ::$w {} BoutonAquaCmd $w
    bindtags $w [list $w BoutonAqua [winfo toplevel $w] all]
    BoutonAquaAffiche $w

    return $w
}


proc BoutonAquaAffiche {w} {
    # montre l'etat et les couleurs du bouton sur le label
    global BtnAqua

    set cmd ::_BtnAqua$w
    if {$BtnAqua($w,-state) eq "disabled"} {
	$cmd configure -state disabled \
	    -background $BtnAqua($w,-background) \
	    -foreground $BtnAqua($w,-foreground)
    } elseif {$BtnAqua($w,actif)} {
	$cmd configure -state normal \
	    -background [$cmd cget -activebackground] \
	    -foreground [$cmd cget -activeforeground]
    } else {
	$cmd configure -state normal \
	    -background $BtnAqua($w,-background) \
	    -foreground $BtnAqua($w,-foreground)
    }

    return
}


proc BoutonAquaCmd {w args} {
    global BtnAqua

    set cmd ::_BtnAqua$w
    if {$args eq {}} {
	return -code error "wrong # args: should be \"$w option ?arg ...?\""
    }
    set args [lassign $args sub]
    switch -- $sub {
	"invoke" {
	    if {$BtnAqua($w,-state) eq "disabled"} {
		return
	    }
	    if {$BtnAqua($w,-command) eq ""} {
		return
	    }
	    return [uplevel #0 $BtnAqua($w,-command)]
	}
	"flash" {
	    if {$BtnAqua($w,-state) eq "disabled"} {
		return
	    }
	    set actif $BtnAqua($w,actif)
	    foreach e {1 0 1 0} {
		set BtnAqua($w,actif) $e
		BoutonAquaAffiche $w
		update idletasks
		after 50
		if {! [winfo exists $w]} {
		    return
		}
	    }
	    set BtnAqua($w,actif) $actif
	    BoutonAquaAffiche $w
	    return
	}
	"cget" {
	    if {[llength $args] != 1} {
		return -code error "wrong # args: should be \"$w cget option\""
	    }
	    set o [NomOptionBoutonAqua [lindex $args 0]]
	    if {$o in [OptionsGereesBoutonAqua]} {
		return $BtnAqua($w,$o)
	    }
	    return [$cmd cget $o]
	}
	"configure" - "config" {
	    return [BoutonAquaConfigure $w {*}$args]
	}
	default {
	    return [$cmd $sub {*}$args]
	}
    }
}


proc BoutonAquaConfigure {w args} {
    global BtnAqua

    set cmd ::_BtnAqua$w
    set Lpropres [OptionsPropresAuxBoutons]
    set Lgerees  [OptionsGereesBoutonAqua]

    # interrogation : liste de Tk, avec les valeurs gardees
    if {[llength $args] <= 1} {
	if {$args eq {}} {
	    set Lres {}
	    foreach e [$cmd configure] {
		set o [lindex $e 0]
		if {[llength $e] == 5 && $o in $Lgerees} {
		    lset e 4 $BtnAqua($w,$o)
		}
		lappend Lres $e
	    }
	    foreach o $Lpropres {
		lappend Lres [EntreeConfigBoutonAqua $w $o]
	    }
	    return $Lres
	}
	set o [NomOptionBoutonAqua [lindex $args 0]]
	if {$o in $Lpropres} {
	    return [EntreeConfigBoutonAqua $w $o]
	}
	set e [$cmd configure $o]
	if {$o in $Lgerees} {
	    lset e 4 $BtnAqua($w,$o)
	}
	return $e
    }

    # modification
    if {[llength $args] % 2} {
	return -code error "value for \"[lindex $args end]\" missing"
    }
    set Llab {}
    foreach {o v} $args {
	set o [NomOptionBoutonAqua $o]
	if {$o in $Lgerees} {
	    if {$o eq "-state"} {
		if {$v ni {normal active disabled}} {
		    return -code error "bad state \"$v\": must be active, disabled, or normal"
		}
		set BtnAqua($w,actif) [expr {$v eq "active"}]
	    }
	    if {$o in {-background -foreground}} {
		# la couleur doit etre valide, comme pour un vrai bouton
		winfo rgb $w $v
	    }
	    set BtnAqua($w,$o) $v
	} else {
	    lappend Llab $o $v
	}
    }
    if {$Llab ne {}} {
	$cmd configure {*}$Llab
    }
    BoutonAquaAffiche $w

    return
}


proc EntreeConfigBoutonAqua {w o} {
    # entree de "configure" pour une option propre aux boutons
    set nom [string range $o 1 end]
    set classe [string toupper [string index $nom 0]][string range $nom 1 end]

    return [list $o $nom $classe {} $::BtnAqua($w,$o)]
}


proc BindingsBoutonAqua {} {
    bind BoutonAqua <Enter>           {BoutonAquaEntre %W}
    bind BoutonAqua <Leave>           {BoutonAquaSort %W}
    bind BoutonAqua <ButtonPress-1>   {BoutonAquaEnfonce %W}
    bind BoutonAqua <ButtonRelease-1> {BoutonAquaRelache %W}
    bind BoutonAqua <Key-space>       {%W invoke}
    bind BoutonAqua <<Invoke>>        {%W invoke}
    bind BoutonAqua <Destroy>         {BoutonAquaDetruit %W}

    return
}


proc BoutonAquaEntre {w} {
    global BtnAqua

    set cmd ::_BtnAqua$w
    set BtnAqua(dedans) $w
    if {$BtnAqua($w,-state) eq "disabled"} {
	return
    }
    # comme tk::ButtonEnter : l'etat passe a "active"
    set BtnAqua($w,-state) active
    set BtnAqua($w,actif) 1
    BoutonAquaAffiche $w
    if {$BtnAqua(presse) eq $w} {
	$cmd configure -relief sunken
	BoutonAquaRepete $w
    } elseif {$BtnAqua($w,-overrelief) ne ""} {
	set BtnAqua($w,relief) [$cmd cget -relief]
	$cmd configure -relief $BtnAqua($w,-overrelief)
    }

    return
}


proc BoutonAquaSort {w} {
    global BtnAqua

    set cmd ::_BtnAqua$w
    set BtnAqua(dedans) ""
    if {$BtnAqua($w,-state) ne "disabled"} {
	set BtnAqua($w,actif) 0
	if {$BtnAqua($w,-state) eq "active"} {
	    set BtnAqua($w,-state) normal
	}
	BoutonAquaAffiche $w
    }
    if {$BtnAqua(presse) eq $w || $BtnAqua($w,-overrelief) ne ""} {
	$cmd configure -relief $BtnAqua($w,relief)
    }
    after cancel [list BoutonAquaRepete $w]

    return
}


proc BoutonAquaEnfonce {w} {
    global BtnAqua

    set cmd ::_BtnAqua$w
    if {$BtnAqua($w,-state) eq "disabled"} {
	return
    }
    set BtnAqua(presse) $w
    if {$BtnAqua($w,-overrelief) eq ""} {
	set BtnAqua($w,relief) [$cmd cget -relief]
    }
    $cmd configure -relief sunken
    if {$BtnAqua($w,-repeatdelay) ne "" && $BtnAqua($w,-repeatdelay) > 0} {
	after $BtnAqua($w,-repeatdelay) [list BoutonAquaRepete $w]
    }

    return
}


proc BoutonAquaRelache {w} {
    global BtnAqua

    if {$BtnAqua(presse) ne $w} {
	return
    }
    set BtnAqua(presse) ""
    after cancel [list BoutonAquaRepete $w]

    # comme tk::ButtonUp : le relief d'avant le clic est remis AVANT la
    # commande (qui peut le lire et le changer, cf ChangeEtatBouton)
    set cmd ::_BtnAqua$w
    if {$BtnAqua($w,-overrelief) ne "" && $BtnAqua(dedans) eq $w} {
	$cmd configure -relief $BtnAqua($w,-overrelief)
    } else {
	$cmd configure -relief $BtnAqua($w,relief)
    }
    if {$BtnAqua(dedans) eq $w && $BtnAqua($w,-state) ne "disabled"} {
	uplevel #0 [list $w invoke]
    }

    return
}


proc BoutonAquaRepete {w} {
    global BtnAqua

    if {! [winfo exists $w] || $BtnAqua(presse) ne $w || $BtnAqua(dedans) ne $w} {
	return
    }
    if {$BtnAqua($w,-repeatinterval) eq "" || $BtnAqua($w,-repeatinterval) <= 0} {
	return
    }
    uplevel #0 [list $w invoke]
    if {[winfo exists $w]} {
	after $BtnAqua($w,-repeatinterval) [list BoutonAquaRepete $w]
    }

    return
}


proc BoutonAquaDetruit {w} {
    global BtnAqua

    after cancel [list BoutonAquaRepete $w]
    array unset BtnAqua "$w,*"
    foreach v {presse dedans} {
	if {[info exists BtnAqua($v)] && $BtnAqua($v) eq $w} {
	    set BtnAqua($v) ""
	}
    }
    if {[info commands ::$w] ne ""} {
	catch {interp alias {} ::$w {}}
    }

    return
}
