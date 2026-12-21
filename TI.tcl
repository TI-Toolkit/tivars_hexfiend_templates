# TI graphing calculator file parser Hex Fiend template
# Version 2.1
# (c) 2021-2026 LogicalJoe
# .types = (
# .42g, 42k, 42l, 42s, 42u, c2u,
# .43u,
# .     73b, 73c, 73d, 73e,      73g,      73i,      73l, 73m, 73n,      73p,      73s, 73t, 73v, 73w, 73y,      73z,
# .     82b,      82d,           82g,      82i,      82l, 82m, 82n,      82p,      82s, 82t,      82w, 82y,      82z,
# .     83b, 83c, 83d,           83g,      83i,      83l, 83m, 83n,      83p,      83s, 83t,      83w, 83y,      83z,
# .     8xb, 8xc, 8xd, 8xe,      8xg,      8xi,      8xl, 8xm, 8xn, 8xo, 8xp,      8xs, 8xt, 8xv, 8xw, 8xy,      8xz,
# .     85b, 85c, 85d, 85e,      85g,      85i, 85k, 85l, 85m, 85n,      85p, 85r, 85s, 85t, 85v, 85w, 85y,      85z,
# .     86b, 86c, 86d, 86e,      86g,      86i, 86k, 86l, 86m, 86n,      86p, 86r, 86s, 86t, 86v, 86w, 86y,      86z,
# .89a, 89b, 89c, 89d, 89e, 89f, 89g, 89h, 89i,      89l, 89m, 89n,      89p, 89r, 89s, 89t,           89x, 89y, 89z,
# .92a, 92b, 92c, 92d, 92e, 92f, 92g, 92h, 92i,      92l, 92m, 92n,      92p, 92r, 92s, 92t,           92x, 92y, 92z,
# .9xa, 9xb, 9xc, 9xd, 9xe, 9xf, 9xg, 9xh, 9xi,      9xl, 9xm, 9xn,      9xp, 9xr, 9xs, 9xt,           9xx, 9xy, 9xz,
# .v2a, v2b, v2c, v2d, v2e, v2f, v2g, v2h, v2i,      v2l, v2m, v2n,      v2p, v2r, v2s, v2t,           v2x, v2y, v2z,
# .73q, 8cq, 8eq, 8xq, 89q, 92q, 9xq, v2q,
# .73k, 8ck, 8ek, 8xk, 89k, 9xk, v2k,
# .73u, 82u, 86u, 89u, 8cu, 8eu, 8pu, 8xu, 8yu, 92u, 9xu, v2u,
# .b83, b84, tig, tib,
# .8ca, 8cb, 8cg, 8ci, idl, 8xidl, clk, fol, dvi, cbl);

variable CurDir [file dirname [file normalize [info script]]]

if {[info comm hf_min_version_required] ne ""} {
	hf_min_version_required 2.17
} else {
	puts stderr "Template must be used in Hex Fiend"
	return
}

proc len_field {{l Data} {w 2}} {
	entry "$l length" [set s [uint[expr $w*8]]]\ byte[expr $s-1?"s":""] $w [expr [pos]-$w]
	set s
}

proc require_parser {command path} {
	if {[info comm $command] eq ""} {
		variable CurDir
		uplevel #0 [list source [file join $CurDir $path]]
	}
}

proc BAZIC {len {magic "**TI83F*"}} {
	if {$magic == "**TI73**"} {
		require_parser BAZIC73 BAZIC/BAZIC73.tcl
		BAZIC73 $len
	} else {
		require_parser BAZIC83 BAZIC/BAZIC83.tcl
		BAZIC83 $len
	}
}

proc ReadAppVar {datasize} {
	if {$datasize} {
		bytes $datasize Data
	} else {
		entry Data ""
	}
}
set b [file join $CurDir ReadAppVar.tcl]
if {[file exists $b]} { source $b }

proc hex_peek {{offset 0} {count 1}} {
	set saved_position [pos]
	move $offset
	set value [hex $count]
	goto $saved_position
	return $value
}

proc ReadAsm83 {datalen {magic "**TI83F*"}} {
	if {$datalen < 2} { return 0 }
	set assembly [hex_peek 0 2]
	if {$magic != "**TI83F*" || $assembly ni {0xBB6D 0xEF69 0xEF7B}} { return 0 }
	section -collapsed Code {
		hex 2 "Asm token"
		if {$datalen > 2} {
			bytes [expr {$datalen - 2}] Assembly
		} else {
			entry Assembly ""
		}
	}
	return 1
}
proc ReadAsm85 {datalen magic datatype} {
	if {$magic != "**TI86**" || $datatype != 0x12 || $datalen < 2} { return 0 }
	set assembly [hex_peek 0 2]
	if {$assembly != 0x8E28} { return 0 }
	section -collapsed Code { bytes $datalen Assembly }
	return 1
}
foreach a {Assembly83 Assembly85} {
	set b [file join $CurDir BAZIC $a.tcl]
	if {[file exists $b]} { source $b }
}

# entryd label value length dict
# returns $value else [dict get] if [dict exists]
proc entryd {a b c d} {
	if [dict exists $d [set f [set e $b]]] {
		set	f $b\ ([set e [dict get $d $b]])
	}
	entry	$a $f $c [expr [pos]-$c]
	return	$e
}

# MaskRead value mask dict ?bytes?
proc MaskRead {f b s {a 1}} {
	set d Mask\ [format 0x%0[expr $a*2]X $b]
	set f [format 0x%0[expr $a*2]X [expr $b&$f]]
	if {($b&-$b)==$b} {
		set d Bit\ [expr (0x439268C15A7DBEF0>>(4*((0x9AF0/$b)&15)))&15]
		set f [expr $f?1:0]
	}
	if [expr [llength $s]==1] {
		set s [dict create $f $s]
	}
	entryd $d $f $a $s
}

proc whiless {a b} {
	set	c [pos]
	while {[pos]<$c+$a} {
		uplevel	1 $b
	}
}

proc for_n {n b {a 0}} {
	while {[incr a]<=$n} {
		uplevel	1 $b
	}
}

variable ProdIDs [dict create \
	0x01 "TI-92 Plus" \
	0x02 "TI-73" \
	0x03 "TI-89" \
	0x04 "TI-83 Plus" \
	0x08 "TI-Voyage 200" \
	0x09 "TI-89 Titanium" \
	0x0A "TI-84 Plus" \
	0x0B "TI-82 Advanced" \
	0x0F "TI-84 Plus CSE" \
	0x13 "TI-84 Plus CE / TI-83 Premium CE" \
	0x15 "TI-82 Advanced Edition Python" \
	0x1B "TI-84 Plus T" \
]

proc TITypeDict {device} {
	if {[string is integer -strict $device]} { set device [format 0x%02X $device] }
	# flash 0x27 is the request ID for 0x25
	set flash {
		0x23 OS 0x24 {Flash Application} 0x25 Certificate 0x26 ID-List
		0x27 {Certificate Memory} 0x28 {Unit Certificate}
		0x3E {Flash License} 0xF0 Information
	}
	switch -exact -- $device {
		**TI83** - 0x83 { return {
			0x00 Real 0x01 {Real list} 0x02 Matrix 0x03 Equation
			0x04 String 0x05 Program 0x06 {Protected program} 0x07 Picture
			0x08 {Graph database} 0x0B {New equation} 0x0C Complex
			0x0D {Complex list} 0x0E Undefined 0x0F {Window setup}
			0x10 {Zoom settings} 0x11 TableSet 0x12 ScreenShot
			0x13 Backup 0x19 Directory 0x1E Nonexistent
		} }
		**TI83F* - 0x73 {
			return [dict merge [dict remove [TITypeDict 0x83] 0x1E] $flash {
				0x15 AppVar 0x16 Temporary 0x17 Group 0x18 {Real Fraction}
				0x1A Image 0x1B {Complex Fraction} 0x1C {Real radical}
				0x1D {Complex radical} 0x1E {Complex pi} 0x1F {Complex pi fraction}
				0x20 {Real pi} 0x21 {Real pi fraction} 0x29 Clock
			}]
		}
		**TI82** - 0x82 {
			return [dict merge [dict remove [TITypeDict 0x83] \
				0x04 0x10 0x11 0x13 0x19 0x1E] {
				0x0B {Window setup} 0x0C {Recall Window} 0x0D TableSet
				0x0F Backup 0x1F Group
			}]
		}
		**TI73** - 0x74 {
			return [dict merge [dict remove [TITypeDict 0x83] \
				0x02 0x08 0x0C 0x10 0x1E] $flash {
				0x0D {Categorical list} 0x14 {Reduced simple fraction}
				0x15 {Reduced mixed fraction} 0x16 {Simple fraction}
				0x17 {Mixed fraction} 0x18 Category 0x1A AppVar 0x1B Temporary
			}]
		}
		**TI85** - 0x85 { return {
			0x00 Real 0x01 Complex 0x02 {Real vector} 0x03 {Complex vector}
			0x04 {Real list} 0x05 {Complex list} 0x06 {Real matrix}
			0x07 {Complex matrix} 0x08 {Real constant} 0x09 {Complex constant}
			0x0A Equation 0x0C String 0x0D {Function GDB} 0x0E {Polar GDB}
			0x0F {Parametric GDB} 0x10 {Differential GDB} 0x11 Picture
			0x12 Program 0x14 ScreenShot 0x15 {Full Directory}
			0x17 {Function range} 0x18 {Polar range} 0x19 {Param range}
			0x1A {DifEq range} 0x1B {User zoom range} 0x1D Backup
			0x1E ScreenShot 0x1F Group
		} }
		**TI86** - 0x86 {
			return [dict merge [TITypeDict 0x85] {
				0x14 {New equation} 0x16 OS 0x92 {Protected program}
			}]
		}
		**TI92** - 0x89 { return {
			0x00 Expression 0x04 List 0x06 Matrix 0x0A Data 0x0B Text
			0x0C String 0x0D {Graph database} 0x0E Figure 0x10 Picture
			0x12 Program 0x13 Function 0x14 Macro 0x19 {Full Directory}
			0x1B {Local Directory} 0x1D Backup 0x1E {Screen Snapshot} 0x1F Folder
		} }
		**TI89** - **TI92P* - 0x98 - 0x88 {
			return [dict merge [TITypeDict 0x89] [dict remove $flash 0x26 0x27 0x28] {
				0x18 Clock 0x1A {Filter Directory} 0x1C AppVar
				0x20 {Certificate Memory} 0x21 {Assembly Program} 0x22 ID-List 0x24 {Flash Application}
			}]
		}
		0x42 { return {
			0x07 String 0x08 List 0x0A Setup 0x0D {Normal data list}
			0x1F {Full Directory} 0x23 OS 0x29 {User Flash Application}
			0x2A {Archive record} 0xF0 Information
		} }
		**CBL2** {
			return [dict merge [TITypeDict 0x42] {
				0x01 DMSupPgm 0x02 FlashApp 0x03 Program 0x04 DMSupApp
				0x09 DMProgram 0x0B DMFlash 0x0C Sample
			}]
		}
		**TICBL* { return {
			0x11 DMSupPgm 0x22 FlashApp 0x23 BaseCode 0x29 DMFlash
			0x33 Program 0x44 DMSupApp 0x77 DMStrTbl 0x88 DMDatTbl
			0x99 DMProgram 0xAA DMSetup 0xBB DMFlash 0xCC Sample
			0xDD List
		} }
		0x43 { return {0x1F {Full Directory} 0x23 OS 0xF0 Information} }
		default { return {} }
	}
}

# 0x11 is only seen in TI's py2appvar 1.2.1+
proc ReadVer {} {
	set	s TI-83\ Plus
	set	t TI-84\ Plus
	set	Vers [dict create \
		0x01 $s 0x02 "$s 1.15+" 0x03 "$s 1.16+" \
		0x04 $t 0x05 "$t 2.30+" 0x06 "$t 2.53MP+" 0x07 "$t 2.55MP+" \
		0x0A "$t CSE+" \
		0x0B "$t CE 5.0-5.2+" 0x0C "$t CE 5.3+" \
		0x10 Exact \
		0x11 "5.5+ Python AppVar" 0x12 "5.5+ AppVar"]
	section -collapsed Version {
		set	v [format 0x%02X [expr [set F [hex 1]]&223]]
		set	r [entryd Version $v 1 $Vers]
		MaskRead $F 32 {0 Does\ not\ require\ RTC 1 Requires\ RTC}
		sectionvalue $F[expr {$r!=$v||$F&32?" ([expr {$r!=$v?"$r[expr {$F&32?", ":""}]":""}][expr $F&32?"RTC":""])":""}]
	}
}

proc ReadAxes {is86} {
	set	axes "0x00 t 0x10 Q 0x20 Q'"
	for {set a 1} {$a<10} {incr a} {
		lappend	axes 0x1$a Q$a 0x2$a Q'$a
	}
	foreach a "{FldOff x} {FldOff y} [expr {$is86?"{SlpFld y} {DirFld x} {DirFld y}":""}]" {
		entryd	$a\ axis [hex 1] 1 $axes
	}
	if $is86 {
		foreach a {dTime fldRes EStep} {
			read85Numb $a
		}
	}
}

proc read85Numb {{index ""}} {
	section -collapsed Number\ $index
	proc internalNumber {recursed} {
		section -collapsed [expr $recursed?"Complex":"Real"]
		section -collapsed "Flags" {
			set	Flags [hex 1]
			set	type [format "0x%02X" [expr $Flags & 31]]
			if {$Flags == 255} {
				sectionvalue $Flags\ (Undefined)
			} else {
				sectionvalue $Flags\ ([entryd "Type" $type 1 [TITypeDict 0x85]])
				MaskRead $Flags 32 Unknown
				MaskRead $Flags 64 {1 "Used in last graph" 0 "Not used in last graph"}
				MaskRead $Flags 128 {1 Negative 0 Positive}
			}
		}
		# all flags set means undefined; unclear if exclusive to Diff GDB
		if {$Flags == 255} {
			# garbage from OP1(?)
			set	n [hex 9 Data]\ (Undefined)
		} else {
			set	Sign [expr $Flags & 128?"-":""]
			set	Exp [expr [uint16]-64512]
			entry	Exponent $Exp 2 [expr [pos]-2]
			set	Body [hex 7]
			set	Body [string index $Body 2].[string range $Body 3 15]
			entry	Mantissa $Body 7 [expr [pos]-7]
			set	n $Sign$Body\e$Exp
		}
		sectionvalue $n
		endsection
		if {!$recursed && ($type == 0x01)} {
			set n "$n + [internalNumber 1]i"
		}
		sectionvalue $n
		return $n
	}
	internalNumber 0
	endsection
}

proc readZ80Numb {{index ""} {magic "**TI83F*"}} {
	section -collapsed Number\ $index

	proc readTIFloat {recursed magic} {
		section -collapsed [expr $recursed?"Complex":"Real"]
		section -collapsed "Flags" {
			set	Flags [hex 1]
			set	type [format "0x%02X" [expr $Flags & 63]]
			sectionvalue $Flags\ ([entryd "Type" $type 1 [TITypeDict $magic]])
			MaskRead $Flags 64 {1 "Used in last graph" 0 "Not used in last graph"}
			MaskRead $Flags 128 {1 Negative 0 Positive}
		}
		if {$type in {0x1C 0x1D}} {
			set	Body [hex 8 Body]
			set	Signs [string index $Body 2]
			set	N5 [string range $Body 3 5]
			set	N3 [expr $Signs & 2?"-":"+"][string range $Body 6 8]
			set	N1 [expr $Signs & 1?"-":""][string range $Body 9 11]
			set	N4 [string range $Body 12 14]
			set	N2 [string range $Body 15 17]
			set	n "($N1√$N2$N3√$N4)/$N5"
		} else {
			set	Sign [expr $Flags & 128?"-":""]
			set	Exp [expr [uint8]-128]
			entry	Exponent $Exp 1 [expr [pos]-1]
			set	Body [hex 7]
			set	Body [string index $Body 2].[string range $Body 3 15]
			entry	Mantissa $Body 7 [expr [pos]-7]
			if ![regexp {[A-F]} $Body] {
				set Body [format "%.14g" $Body]
			}
			set	n "$Sign$Body[expr $type>29?"π":""][expr $Exp?"\e$Exp":""][expr $type==14?" (Undefined)":""]"
		}
		sectionvalue $n
		endsection
		if {!$recursed && $type in {0x0C 0x1B 0x1D 0x1E 0x1F}} {
			set n "$n + [readTIFloat 1 $magic]i"
		}
		sectionvalue $n
		return $n
	}

	set a [hex_peek]
	if ![hex 9] {
		entry Real DNE 9 [expr [pos]-9]
		sectionvalue DNE
	} elseif {($a&63) in {20 21 22 23 24} && $magic == "**TI73**"} {
		move	-8
		section -collapsed "Flags" {
			set	type [format "0x%02X" [expr $a & 63]]
			sectionvalue $a\ ([entryd "Type" $type 1 [TITypeDict 0x74]])
			MaskRead $a 64 {1 "Used in last graph" 0 "Not used in last graph"}
			MaskRead $a 128 {1 Negative 0 Positive}
		}
		set	Body [hex 8 Body]
		set	sign [expr $a & 128?"-":""]
		set	den [string range $Body 12 15]
		switch [expr $a & 63] {
			20 -
			22 {
				set	n "$sign[string range $Body 4 9]/$den"
			}
			21 -
			23 {
				set	n "$sign[string range $Body 3 6].[string index $Body 7]_[string range $Body 8 10].[string index $Body 11]/$den"
			}
			24 {
				sectionname Category\ $index
				move	-7
				set	n [ascii 7]
			}
		}
		sectionvalue $n
	} else {
		move	-9
		readTIFloat 0 $magic
	}
	endsection
}

proc readGDB {} {
	set	datalen [len_field]
	set	start [pos]
	set	isn82 ![int8]
	move	-1
	if $isn82 {
		uint8	Reserved
	}
	set	Mode [hex 1]
	entry	"Graph mode" "$Mode ([expr $Mode&16?"Function":$Mode&32?"Polar":$Mode&64?"Parametric":"Sequential"])" 1 [expr [pos]-1]
	section "Format flags" {
		set	Flags [hex 1]
		sectionvalue $Flags
		MaskRead $Flags 1 {1 MonoDot 0 MonoConnected}
		MaskRead $Flags 2 {1 Simul 0 Sequential}
		MaskRead $Flags 4 {1 GridOn 0 GridOff}
		MaskRead $Flags 8 {1 PolarGC 0 RectGC}
		MaskRead $Flags 16 {1 CoordOff 0 CoordOn}
		MaskRead $Flags 32 {1 AxesOff 0 AxesOn}
		MaskRead $Flags 64 {1 LabelOn 0 LabelOff}
		MaskRead $Flags 128 {1 GridLine 0 GridDot}
	}
	section "Sequence flags" {
		set	Flags [hex 1]
		sectionvalue $Flags
		MaskRead $Flags 0x1D {0x00 Time 0x01 Web 0x04 uv 0x08 vw 0x10 uw}
		MaskRead $Flags 0x02 {0 !WebVert 1 WebVert}
		MaskRead $Flags 0x20 Unknown
		# 0xC0 reserved
	}
	if $isn82 {
		section "Extended settings" {
			set	Flags [hex 1]
			sectionvalue $Flags
			MaskRead $Flags 1 {1 ExprOff 0 ExprOn}
			MaskRead $Flags 6 {0x00 SEQ(n) 0x02 SEQ(n+1) 0x04 SEQ(n+2) 0x06 SEQ(n+3)}
			# 0xF8 reserved
		}
	}

	set	numbs "Xmin Xmax Xscl Ymin Ymax Yscl"
	if {$Mode & 0x10} {
		set EquSets "Y1 Y2 Y3 Y4 Y5 Y6 Y7 Y8 Y9 Y0"
		if $isn82 { lappend numbs Xres }
	} elseif {$Mode & 0x20} {
		set EquSets "r1 r2 r3 r4 r5 r6"
		lappend numbs thetamin thetamax thetastep
	} elseif {$Mode & 0x40} {
		set EquSets "X1T/Y1T X2T/Y2T X3T/Y3T X4T/Y4T X5T/Y5T X6T/Y6T"
		lappend numbs Tmin Tmax Tstep
	} else {
		set EquSets "u v[expr $isn82?" w":""]"
		append numbs [expr $isn82?{ PlotStart nMax u(nMin) v(nMin) nMin u(nMin+1) v(nMin+1) w(nMin) PlotStep w(nMin+1)}:{ nMin nMax UnStart VnStart nStart}]
	}
	section "Numbers" {
		foreach index $numbs {
			readZ80Numb $index
		}
	}

	if $isn82 {
		section "Styles" {
			foreach index $EquSets {
				entryd	"$index Style" [uint8] 1 [dict create 0 Thin\ line 1 Thick\ line 2 Shade\ above 3 Shade\ below 4 Trace 5 Animate 6 Thick\ dotted\ line 7 Thin\ dotted\ line]
			}
		}
	}

	section Equations
	foreach index [join [split $EquSets /]\ ] {
		section $index {
			section -collapsed "Flags" {
				set	Flags [hex 1]
				sectionvalue "$Flags - [expr $Flags & 32?"S":"Uns"]elected"
				entryd	"Type" [format "0x%02X" [expr $Flags & 31]] 1 [TITypeDict 0x73]
				MaskRead $Flags 32 {1 Selected 0 Unselected}
				MaskRead $Flags 64 {1 "Used in last graph" 0 "Not used in last graph"}
				MaskRead $Flags 128 {1 "Link transfer flag" 0 "!Link transfer flag"}
			}
			BAZIC [len_field Code]
		}
	}
	endsection

	if {[pos]-$start != $datalen} {
		ascii	3 "Color magic"
		section "84C settings"
		set	oscolors [dict create \
		1 BLUE 2 RED 3 BLACK 4 MAGENTA \
		5 GREEN 6 ORANGE 7 BROWN 8 NAVY \
		9 LTBLUE 10 YELLOW 11 WHITE 12 LTGRAY \
		13 MEDGRAY 14 GRAY 15 DARKGRAY 16 Off]

		foreach index $EquSets {
			entryd	"$index color" [uint8] 1 $oscolors
		}
		entryd	"Grid color" [uint8] 1 $oscolors
		entryd	"Axes color" [uint8] 1 $oscolors
		entryd	"Global line style" [uint8] 1 [dict create 0 Thick 1 Dot-Thick 2 Thin 3 Dot-Thin]
		uint8	"Border color"
		section "Extended settings 2" {
			set	Flags [hex 1]
			sectionvalue $Flags
			MaskRead $Flags 1 {1 "Detect Asymptotes Off" 0 "Detect Asymptotes On"}
			# & 0xFE reserved
		}
		endsection
	}
}

proc read85GDB {type {magic "**TI86**"}} {
	len_field
	section "Format flags" {
		set	Flags [hex 1]
		sectionvalue $Flags
		MaskRead $Flags 1 {1 DrawDot 0 DrawLine}
		MaskRead $Flags 2 {1 SimulG 0 SeqG}
		MaskRead $Flags 4 {1 GridOn 0 GridOff}
		MaskRead $Flags 8 {1 PolarGC 0 RectGC}
		MaskRead $Flags 16 {1 CoordsOff 0 CoordsOn}
		MaskRead $Flags 32 {1 AxesOff 0 AxesOn}
		MaskRead $Flags 64 {1 LabelOn 0 LabelOff}
		MaskRead $Flags 128 {1 86GDB 0 85GDB}
		set	GDB86 [expr $Flags >> 7]
	}
	set	StyleCount 100
	set	numbs "xMin xMax xScl yMin yMax yScl"
	switch -- $type {
		0x0D {
			set	EquPrfx y
			if $GDB86 { lappend numbs xRes }
		}
		0x0E {
			set	EquPrfx r
			set	numbs "thetaMin thetaMax thetaStep $numbs"
		}
		0x0F {
			set	EquPrfx \[xy]t
			set	numbs "tMin tMax tStep $numbs"
		}
		0x10 {
			set	EquPrfx Q'
			set	StyleCount 10
			if $GDB86 {
				section "Differential flags" {
					set	Flags [hex 1]
					sectionvalue $Flags
					MaskRead $Flags 0x07 {0x01 SlpFld 0x02 DirFld 0x04 FldOff}
					MaskRead $Flags 0x20 {1 Euler 0 RK}
					MaskRead $Flags 0xD8 Unknown
				}
			}
			set	numbs "difTol tPlot tMin tMax tStep $numbs"
		}
	}

	section Numbers {
		foreach index $numbs {
			read85Numb $index
		}
	}

	if {$type == 0x10} {
		section Differential {
			ReadAxes $GDB86
		}
	}

	set functions [uint8 "Equation count"]
	section Equations
	for_n $functions {
		require_parser BAZIC85 BAZIC/BAZIC85.tcl
		section Equation
		section -collapsed Flags {
			set Flags [hex 1]
			set equid [expr $Flags & 127]
			entry ID $equid 1 [expr [pos]-1]
			sectionvalue "$EquPrfx$equid - [expr $Flags & 0x80?"S":"Uns"]elected"
			MaskRead $Flags 128 {1 Selected 0 Unselected}
		}
		sectionname $EquPrfx$equid
		switch -- $type {
			0x0F {
				foreach a {x y} {
					section ${a}t$equid {
						BAZIC85 [len_field Code] $magic
					}
				}
			}
			0x10 {
				BAZIC85 [len_field Code] $magic
				set initialType 0x00
				if $GDB86 {
					set initialType [hex 1]
					entryd "Initial condition type" $initialType 1 {0x00 Real 0x04 {Real list}}
				}
				if {$initialType == 0x04} {
					section "Initial conditions" {
						set n [uint16 "Element count"]
						for {set a 0} {$a < $n} {incr a} {
							read85Numb [expr {$a + 1}]
						}
					}
				} else {
					read85Numb "Initial condition"
				}
			}
			default {
				BAZIC85 [len_field Code] $magic
			}
		}
		endsection
	}
	endsection
	if $GDB86 {
		section Styles {
			for {set a 1} {$a < $StyleCount} {incr a} {
				set	b [expr {$a % 2 ? [uint8] : $b << 4}]
				entryd	$EquPrfx$a\ Style [expr $b>>4&15] 1 [dict create 0 Solid\ line 1 Thick\ line 2 Shade\ above 3 Shade\ below 4 Trace 5 Animate 6 Dotted\ line]
			}
		}
	}
}

proc 68KreadBody {datatype varName {defaultLen 0}} {
	section -collapsed Data
	switch -- $datatype {
		0x00 -
		0x04 -
		0x06 -
		0x0B -
		0x0C -
		0x0D -
		0x10 -
		0x12 -
		0x13 -
		0x1C -
		0x21 {
			require_parser Read68kVar Read68kVar.tcl
			Read68kVar $defaultLen $varName
		}
		default { bytes $defaultLen Data }
	}
	little_endian
	endsection
}

proc 85readBody {datatype magic {defaultLen 0}} {
	section -collapsed Data
	set	start [pos]

	switch -- $datatype {
		0x00 -
		0x01 -
		0x08 -
		0x09 { read85Numb }
		0x02 -
		0x03 -
		0x06 -
		0x07 {
			set	Width [uint8 "Column count"]
			set	Height [uint8 "Row count"]
			for {set a 0} {$a<$Width*$Height} {incr a} {
				read85Numb "[expr 1+$a/$Width] [expr 1+$a%$Width]"
			}
		}
		0x04 -
		0x05 {
			set	n [uint16 "Element count"]
			for {set a 0} {$n > $a} {incr a} {
				read85Numb [expr $a+1]
			}
		}
		0x0A {
			require_parser BAZIC85 BAZIC/BAZIC85.tcl
			BAZIC85 [len_field Code] $magic
		}
		0x0C {
			set datalen [len_field Code]
			set linenumber 0
			if {![ReadAsm85 $datalen $magic $datatype]} {
				if {$datalen} {
					require_parser 85fontmap BAZIC/BAZIC85.tcl
					set dataStart [pos]
					set sections [split [encoding convertfrom iso8859-1 [bytes $datalen]] \xD6]
					foreach line $sections {
						incr linenumber
						if {$line==""} {
							entry "Line $linenumber" ""
						} else {
							entry "Line $linenumber" [string map [list \x00 {\0}] [85fontmap $line]] [string length $line] $dataStart
						}
						incr dataStart [expr [string length $line]+1]
					}
				} else {
					entry Code ""
				}
			}
		}
		0x12 {
			set datalen [len_field Code]
			if {![ReadAsm85 $datalen $magic $datatype]} {
				set firstword 1
				set firstbyte 1
				if {$datalen > 1} {
					set firstword [hex_peek 0 2]
				}
				if $datalen {
					set firstbyte [uint8]
					move -1
				}
				if !$firstbyte {
					section -collapsed Code {
						hex 1 Untokenized
						incr datalen -1
						if !$firstword {
							hex 1 Locked
							incr datalen -1
						}

						set curPos [pos]
						set linenumber 0
						if $datalen {
							require_parser 85fontmap BAZIC/BAZIC85.tcl
							set sections [split [str $datalen isolatin1] \xD6]
							foreach line $sections {
								incr linenumber
								if {$line==""} {
									entry "Line $linenumber" ""
								} else {
									entry "Line $linenumber" [85fontmap $line] [string length $line] $curPos
								}
								incr curPos [expr [string length $line]+1]
							}
						} else {
							entry "Line 1" ""
						}

					}
				} else {
					require_parser BAZIC85 BAZIC/BAZIC85.tcl
					BAZIC85 $datalen $magic
				}
			}
		}
		0x0D -
		0x0E -
		0x0F -
		0x10 { read85GDB $datatype $magic }
		0x11 { bytes [len_field] "Data" }
		0x17 -
		0x18 -
		0x19 -
		0x1A -
		0x1B {
			len_field
			set numbs "xMin xMax xScl yMin yMax yScl"
			switch -- $datatype {
				0x17 { set numbs "$numbs lower upper" }
				0x18 { set numbs "thetaMin thetaMax thetaStep $numbs" }
				0x19 { set numbs "tMin tMax tStep $numbs" }
				0x1A { set numbs "difTol tPlot tMin tMax tStep $numbs" }
				0x1B { set numbs "zthetaMin zthetaMax zthetaStep ztPlot ztMin ztMax ztStep zxMin zxMax zxScl zyMin zyMax zyScl" }
			}

			if {$datatype != 0x1B} {
				section "Format flags" {
					set Flags [hex 1]
					sectionvalue $Flags
					MaskRead $Flags 1 {1 DrawDot 0 DrawLine}
					MaskRead $Flags 2 {1 SimulG 0 SeqG}
					MaskRead $Flags 4 {1 GridOn 0 GridOff}
					MaskRead $Flags 8 {1 PolarGC 0 RectGC}
					MaskRead $Flags 16 {1 CoordsOff 0 CoordsOn}
					MaskRead $Flags 32 {1 AxesOff 0 AxesOn}
					MaskRead $Flags 64 {1 LabelOn 0 LabelOff}
					# no GDB flag in windows
					MaskRead $Flags 128 Reserved
				}
			}

			foreach index $numbs {
				read85Numb $index
			}

			if {$datatype in {0x17 0x1B} && $magic == "**TI86**"} {
				read85Numb xRes
			}
			# Dif windows have a bunch of extra stuffs attached, so that's fun
			if {$datatype == 0x1A} {
				ReadAxes [expr {$magic != "**TI85**"}]
			}
		}
		default { bytes $defaultLen Data }
	}
	endsection
	if $defaultLen {
		goto [expr $start+$defaultLen]
	}
}

proc Z80readBody {datatype {magic "**TI83F*"} {defaultLen 0}} {
	section -collapsed Data
	set	start [pos]

	if { $magic == "**TI73**" } {
		switch -- $datatype {
			0x14 - 0x15 - 0x16 - 0x17 { set datatype 0x00 }
			0x1A { set datatype 0x15 }
			0x18 - 0x1B { set datatype 255 }
		}
	}
	if { $magic == "**TI82**" } {
		if {$datatype>0x0A && $datatype<0x0E} {
			set datatype [format 0x%02X [expr {$datatype + 4}]]
		}
	}

	switch -- $datatype {
		0x00 -
		0x0C -
		0x18 -
		0x1B -
		0x1C -
		0x1D -
		0x1E -
		0x1F -
		0x20 -
		0x21 { readZ80Numb "" $magic }
		0x01 -
		0x0D -
		0x26 {
			set	n [uint16 "Element count"]
			for {set a 0} {$n > $a} {incr a} {
				readZ80Numb [expr $a+1] $magic
			}
		}
		0x02 {
			set	Width [uint8 "Column count"]
			set	Height [uint8 "Row count"]
			for {set a 0} {$a<$Width*$Height} {incr a} {
				readZ80Numb "[expr 1+$a/$Width] [expr 1+$a%$Width]"
			}
		}
		0x03 -
		0x04 -
		0x0B { BAZIC [len_field Code] $magic }
		0x05 -
		0x06 {
			set datalen [len_field Code]
			if {![ReadAsm83 $datalen $magic]} {
				BAZIC $datalen $magic
			}
		}
		0x07 { bytes [len_field] "Data" }
		0x08 { readGDB }
		0x0F -
		0x10 -
		0x11 {
			len_field
			set	numbs {Xmin Xmax Xscl Ymin Ymax Yscl thetamin thetamax thetastep Tmin Tmax Tstep}
			if {$magic == "**TI82**"} {
				lappend numbs nMin nMax UnStart VnStart nStart
			} else {
				lappend numbs PlotStart nMax u(nMin) v(nMin) nMin u(nMin+1) v(nMin+1) w(nMin) PlotStep Xres w(nMin+1)
			}
			switch -- $datatype {
				0x0F { uint8 Reserved }
				0x11 { set numbs "TblStart DeltaTbl" }
			}
			foreach index $numbs {
				readZ80Numb $index
			}
		}
		0x15 { ReadAppVar [len_field] }
		0x17 {
			set	datalen [len_field]
			whiless $datalen {
				SysTab	$datalen $magic
			}
		}
		0x1A {
			set	datalen [len_field]
			hex	1 "Magic 0x81"
			bytes	[expr $datalen-1] "Data"
		}
		default { bytes $defaultLen Data }
	}
	endsection
	if $defaultLen {
		goto [expr $start+$defaultLen]
	}
}

proc CBL2readBody {datatype {magic "**TICBL*"} {defaultLen 0}} {
	section -collapsed Data
	if {!$defaultLen} {
		endsection
		return
	}
	set start [pos]
	if {$magic == "**TICBL*"} {
		switch -- $datatype {
			0x11 - 0x33 - 0x99 { set datatype 0x01 }
			0x22 - 0x44 - 0xBB { set datatype 0x02 }
			0x77 { set datatype 0x07 }
			0x88 { set datatype 0x08 }
			0xAA { set datatype 0x0A }
			0xCC { set datatype 0x0C }
			0xDD { set datatype 0x0D }
			default { set datatype -1 }
		}
	}

	switch -- $datatype {
		0x01 - 0x03 - 0x09 {
			# this is a tokenized entry but apparently the wrapper omits the parent model so we can't detokenize it
			bytes $defaultLen "Program data"
		}
		0x02 - 0x04 - 0x0B {
			if {$defaultLen < 2 || [string range [hex_peek 0 2] 0 4] ni {0x800 0x810}} {
				bytes $defaultLen "Flash data"
			} else {
				set limit [expr {[pos]+$defaultLen}]
				require_parser readCertField TI-flash.tcl
				section "Flash image" {
					while {[pos]+2 <= $limit && [hex_peek 0 2] != 0xFFFF} {
						if {[readCertField $limit] in {022 023}} { break }
					}
					if {[pos] < $limit} { bytes [expr {$limit-[pos]}] "Var remainder" }
				}
			}
		}
		0x07 {
			for {set a 20} {$a <= $defaultLen} {incr a 20} {
				str 20 isolatin1 [expr $a/20]
			}
		}
		0x08 - 0x0A - 0x0D {
			set count [expr {$defaultLen / 4}]
			for {set i 1} {$i <= $count} {incr i} { float $i }
		}
		0x0C { bytes $defaultLen "Sample data" }
		default { bytes $defaultLen Data }
	}
	if {[pos] < $start+$defaultLen} {
		bytes [expr {$start+$defaultLen-[pos]}] "Partial data"
	}
	endsection
	if $defaultLen {
		goto [expr $start+$defaultLen]
	}
}

proc getNameZ80 {title type length {magic ""}} {
	set start [pos]
	set decoder BAZIC83
	if {$magic == "**TI73**"} {
		set decoder BAZIC73
		if {$type==0x1A} {
			set type 0x15
		}
	}
	if {$magic == "**TI82**"} {
		if {$type>0x0A && $type<0x0E} {
			set type [format 0x%02X [expr {$type + 4}]]
		}
	}
	set bint ${decoder}_GetToken
	switch -- $type {
		0x01 -
		0x0D {
			int8
			set a [hex 1]
			move -2
			if {$a < 6} {
				require_parser $bint BAZIC/$decoder.tcl
				set name [$bint [hex 1]]
			} elseif {($a == 0x40) && $magic in {"**TI73**" "**TI83F*"}} {
				set name "|LIDList"
			} else {
				set name [string map {[ θ ] |L} [ascii $length]]
			}
		}
		0x05 -
		0x06 -
		0x15 -
		0x17 -
		0x26 {
			# crude font mapping
			set name [string map {[ θ} [ascii $length]]
		}
		0x0F -
		0x10 -
		0x11 {
			array set r {0x0F Window 0x10 RclWindow 0x11 TblSet}
			set name [ascii $length]
			set name [expr {$name==""?$r($type):"$name ($r($type))"}]
		}
		0x1A {
			# first name byte should be 03Ch
			# then should be 0EF50h + [uint8], but no arbitrary detok
			int8
			set name Image[expr ([uint8]+1)%10]
		}
		default {
			require_parser $bint BAZIC/$decoder.tcl
			set name [$bint [hex 1]]
		}
	}
	goto $start
	entry $title $name $length [pos]
	move $length
	return $name
}

proc SysTab {size magic} {
	set	EntryStart [pos]
	section Entry

	# https://wikiti.brandonw.net/index.php?title=83Plus:OS:System_Table
	section "System table entry"
	section -collapsed "Type" {
		set	Flags [hex 1]
		# legacy Z80 equations use bit 5 for selection
		set	type [format "0x%02X" [expr $Flags & (($Flags & 23) == 3?31:63)]]
		set	typename [entryd "Type" $type 1 [TITypeDict $magic]]
		sectionvalue $Flags\ ($typename)
		if {($Flags & 23) == 3} {
			MaskRead $Flags 32 {1 "Selected Z80" 0 "Unselected Z80"}
		}
		MaskRead $Flags 64 {1 "Used in last graph" 0 "Not used in last graph"}
		# always reset
		MaskRead $Flags 128 {1 "Link transfer flag" 0 "!Link transfer flag"}
	}
	section -collapsed Reserved {
		set	Flags [hex 1]
		sectionvalue $Flags
		MaskRead $Flags 1 {1 "Selected eZ80" 0 "Unselected eZ80"}
		MaskRead $Flags 254 Unknown
	}
	ReadVer
	# garbage in groups
	entry	"Structure pointer" [format "0x%04X" [uint16]] 2 [expr [pos]-2]
	# should be zero in groups to signify RAM
	hex	1 "Page"
	section -collapsed "Name" {
		if {$type in {0x01 0x05 0x06 0x0D 0x15 0x17}} {
			set	length [len_field "Name field" 1]
		} else {
			set	length 3
		}
		if {$type in {0x01 0x0D}} {
			incr length -1
		}
		set	name [getNameZ80 "Name data" $type $length]
		if {$type in {0x01 0x0D}} {
			hex 1 Formula\ index
		}
		sectionvalue $name
	}
	endsection

	Z80readBody $type $magic
	sectionname $typename\ entry
	sectionvalue [expr {$name==""?"":"$name - "}][expr [pos]-$EntryStart]\ bytes

	endsection
}

proc CheckSum {loopStart loopEnd} {
	set	check [pos]
	goto	$loopStart
	set	sum 0
	whiless	[expr $loopEnd-$loopStart] {
		incr	sum [uint8]
	}
	goto	$check
	entry	"Checksum" [format "0x%04X (0x%04X)" [uint16] [expr $sum & 65535]] 2 [expr [pos]-2]
}

little_endian
if {[len] < 8} {
	requires 0 0
}
set	magic [ascii 8 Magic]

if {$magic=="**TIFL**"} {
	source [file join $CurDir TI-flash.tcl]
	ReadFlashVar
} elseif {$magic in {"**TI89**" "**TI92**" "**TI92P*"}} {
	hex	2 "Version"
	ascii	8 "Directory"
	ascii	40 "Comment"
	set	numFiles [uint16 "Variable count"]
	section "Variables"
	for_n $numFiles {
		section Entry
		section "Metadata" {
			sectionvalue "16 bytes"
			set	bodyOffset [uint32 "Body offset"]
			set	datatype [hex_peek 8]
			set	name [ascii 8 [expr $datatype==0x1D?"ROM version":"Name"]]
			set	typeName [entryd "Type" [hex 1] 1 [TITypeDict $magic]]
			# Backup attributes are allegedly only used by TiLP in TI-89 "backup groups"
			# https://github.com/debrouxl/tilibs/blob/master/libtifiles/trunk/src/tifiles.h#L69-L72
			entryd	Attribute [hex 1] 1 [dict create 0x01 Locked 0x02 Protected 0x03 Archived 0x1D "Backup none" 0x26 "Backup Locked" 0x27 "Backup Archived"]
			if {$datatype == 0x1F} {
				uint16 "Directory item count"
			} elseif {$datatype == 0x1D} {
				hex 2 Reserved
			} else {
				entryd Version [hex 1] 1 [dict create \
					0x00 {TI-92} \
					0x01 {Parameter format} \
					0x02 {Internal tags} \
					0x03 {AMS 1.00+} \
					0x04 {TI-89} \
					0x05 {Third-party app} \
					0x06 {AMS 2.04+} \
					0x07 {AMS 2.06+} \
					0x08 {AMS 2.08+} \
					0x09 {TI-89 Titanium} \
					0x0A {AMS 3.10+}]
				hex 1 Reserved
			}
		}
		sectionname $typeName\ entry
		if {$datatype!=0x1F} {
			set retu [pos]
			goto $bodyOffset
			section "Body" {
				if {$datatype == 0x1D} {
					bytes [expr [len]-84] Data
				} else {
					if {$datatype == 0x04} {
						uint16 "CBL list element count"
						hex 2 Reserved
					} elseif {$datatype == 0x06} {
						uint16 "CBL mat row count"
						uint16 "CBL mat column count"
					} else {
						hex 2 Reserved
						hex 2 Reserved
					}
					big_endian
					set Size [len_field]
					little_endian
					68KreadBody $datatype $name $Size
					sectionvalue [expr $Size+8]\ bytes
				}
				CheckSum $bodyOffset [pos]
			}
			sectionvalue "$name"
			goto $retu
		}
		endsection
	}
	endsection
	uint32	"File size"
	hex	2 "Body section magic"
} elseif {$magic in {"**TI73**" "**TI82**" "**TI83**" "**TI83F*" "**TI85**" "**TI86**" "**TICBL*" "**CBL2**"}} {
	set checksumStart 55
	hex 2 "Descriptor"
	entryd "Owner prod ID" [hex 1] 1 $ProdIDs
	ascii 42 "Comment"
	# TI-Connect CE walks to the checksum. Large groups can wrap or store zero.
	# TICBL2Talk writes name length + payload length + 7: one byte short.
	uint16 "Variables section size"
	section "Variables"
	while {[pos] < [len]-2} {
		section Entry
		set name ""
		set typeName ""
		set bodyOffset [uint16 "Body offset"]
		set headStart [pos]
		set datatype [hex_peek 2]
		section "Metadata" {
			if {
			$datatype == 0x0F && $magic == "**TI82**" ||
			$datatype == 0x1D && $magic in {"**TI85**" "**TI86**"} ||
			$datatype == 0x13 && $magic in {"**TI73**" "**TI83**" "**TI83F*"}} {
				set typeName "Backup"
				len_field "Data 1"
				entry "Type" "[hex 1] (Backup)" 1 [expr [pos]-1]
				len_field "Data 2"
				len_field "Data 3"
				if {$magic == "**TI86**"} {
					len_field "Data 4"
				} else {
					uint16 -hex "Address of data 2"
				}
			} else {
				set dataLen [len_field]
				if {$magic in {"**TI85**" "**TI86**" "**TICBL*" "**CBL2**"}} {
					set typeName [entryd "Type" [hex 1] 1 [TITypeDict $magic]]
					set namelen [len_field Name 1]
					if $namelen {
						set name [str $namelen isolatin1]
						if {$magic in {"**TI85**" "**TI86**"}} {
							require_parser 85fontmap BAZIC/BAZIC85.tcl
							set name [85fontmap $name]
						}
						entry Name $name $namelen [expr [pos]-$namelen]
					} else {
						entry Name ""
					}
				} else {
					set typeName [entryd "Type" [hex 1] 1 [TITypeDict $magic]]
					set name [getNameZ80 Name $datatype 8 $magic]
					if {$bodyOffset > 11} {
						ReadVer
						set a [hex 1]
						# TI-Connect reads bit 7 only, TI-Connect CE reads a boolian
						entry Archived $a\ [expr $a?"(A":"(Una"]rchived) 1 [expr [pos]-1]
					}
				}
				# TICBL2Talk reads sequentially, others can have padding
				if {$magic != "**TICBL*"} {
					goto [expr $bodyOffset + $headStart]
				}
			}
		}

		section "Body" {
			if {$typeName=="Backup"} {
				set parts {{System data} {User data} {symTable}}
				if {$magic == "**TI86**"} {
					set parts {{System data} {User data} {User data, overflow} {symTable}}
				}
				set part 0
				foreach label $parts {
					incr part
					set size [len_field "Data $part"]
					set label "Data $part \[$label\]"
					if {$size} {
						bytes $size $label
					} else {
						entry $label ""
					}
				}
			} elseif {$magic == "**TICBL*"} { # Windows
				# TICBL2Talk only checksums the payload
				set checksumStart [expr {[pos]+2}]
				CBL2readBody $datatype $magic [len_field]
			} else {
				# TIFileSupport uses the metadata length. TI-Connect CE rejects mismatches.
				len_field
				if {$magic in {"**TI85**" "**TI86**"}} {
					85readBody $datatype $magic $dataLen
				} elseif {$magic == "**CBL2**"} { # Mac
					CBL2readBody $datatype $magic $dataLen
				} else {
					Z80readBody $datatype $magic $dataLen
				}
			}
		}

		sectionname $typeName\ entry
		sectionvalue [expr {$name==""?"":"$name - "}][expr [pos]-$headStart+2]\ bytes
		endsection
		# this Windows wrapper can only contain one object
		if {$magic == "**TICBL*"} { break }
	}
	endsection
	CheckSum $checksumStart [pos]
} elseif {$magic=="**TI81**"} {
	# NUL is part of the magic on DOS; ignored on Mac
	hex 1 NUL
	set type [hex 1]
	# decimal 11 and 110 :thinking:
	entryd "Type" $type 1 {0x0B MEM 0x6E PRGM}
	if {$type == 0x6E} {
		set size [len_field Code]
		set name ""
		# simplified detok
		for_n 8 {
			set a [uint8]
			set name $name[format %c [expr $a<86?$a+32:$a==115?952:$a>86?$a-24:32]]
		}
		entry Name $name 8 [expr [pos]-8]
		source [file join $CurDir BAZIC BAZIC81.tcl]
		BAZIC81 $size
		CheckSum 12 [pos]
	} elseif {$type == 0xB && [len] == 0x2000} {
		bytes 454 {Prefix padding}
		bytes 7728 State
	} else {
		bytes eof Data
	}
} elseif {[string range $magic 0 3]=="PK\x03\x04"} {
	# Bundles include a _CHECKSUM file with the sum of member CRC32s except its own, modulo 2^32 (lowercase, not zero-padded, ends with CRLF)
	# and a METADATA file with various info
	move -8
	include archives/ZIP.tcl
} else {
	requires 0 0
}
