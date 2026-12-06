# TI 68k variable parser Hex Fiend template include
# Version 1.0
# (c) 2021-2026 LogicalJoe
# .hidden = true;

source [file join [file dirname [info script]] BAZIC 68kRPN.tcl]

proc Read68kVar {dataSize varName} {
	variable font_map
	big_endian

	set varName [string map $font_map [string trimright $varName \x00]]
	set dataStart [pos]
	goto [expr {$dataStart+$dataSize-1}]

	# display variable contents based on initial tag
	set tag_type [hex_peek]
	switch $tag_type {
		0xD9 { # List
			# also matrix but that's for another time
			hex 1 List
			move -2
			set element 0
			while {[hex_peek] != 0xE5} {
				incr element
				set lineEnd [pos]
				set line [read_RPN_expression]
				entry Element\ $element $line [expr $lineEnd-[pos]] [expr [pos]+1]
			}
		}
		0xDC { # FUNC
			hex 1 Function
			move -2
			section "Flags" {
				set Flags [hex 1]
				sectionvalue $Flags
				MaskRead $Flags 7 [dict create 0x00 Line 0x01 Dot 0x02 Thick\ line 0x03 Animate 0x04 Path 0x05 Shade\ above 0x06 Shade\ below 0x07 Square]
				MaskRead $Flags 8 {1 Untokenized 0 Tokenized}
				MaskRead $Flags 16 {1 "Plot var: yes" 0 "Plot var: no"}
				MaskRead $Flags 32 Unknown
				MaskRead $Flags 64 {1 "Graph 1 plot on" 0 "Graph 1 plot off"}
				MaskRead $Flags 128 {1 "Graph 2 plot on" 0 "Graph 2 plot off"}
			}

			move -2
			hex 1 Link\ flag
			# 0x01 : in use
			move -2
			hex 1 Entry\ count
			move -2

			set lineStart [pos]
			set firstLine "$varName\([read_RPN_arguments]\)"
			set lineNumber 1

			if {$Flags & 8} {
				move -1
				hex 3 Padding
				goto $dataStart
				set lineStart $dataStart
				set sections [split [cstr isolatin1] \x0D]
				foreach line $sections {
					if {$line==""} {
						entry "Line $lineNumber" ""
					} else {
						set display_line [string map $font_map $line]
						if {$lineNumber == 1} {set display_line $varName$display_line}
						entry "Line $lineNumber" $display_line [string length $line] $lineStart
					}
					incr lineNumber
					incr lineStart [expr [string length $line]+1]
				}
				uint16 Cursor
			} else {
				entry Line\ 1 $firstLine [expr $lineStart-[pos]] [expr [pos]+1]
				while {[hex_peek] != 0xE9} {
					incr lineNumber
					set lineEnd [pos]
					set line [read_RPN_expression]
					while {[hex_peek] ni {0xE8 0xE9}} {
						append line [read_RPN_expression]
					}
					if {$lineNumber > 2} {
						incr lineEnd -2
					}
					if {[pos] == $lineEnd} {
						# Empty statements retain the indentation of their E8 marker.
						entry "Line $lineNumber" $line
					} else {
						entry Line\ $lineNumber $line [expr $lineEnd-[pos]] [expr [pos]+1]
					}
				}

				move -1
				# fargo data is after the DC/E9 structure
				if {[pos] > $dataStart} {
					move 1
					set t [expr [pos]-$dataStart]
					goto $dataStart
					bytes $t "Fargo data"
				}
			}
		}
		0xDD { # DATA
		}
		0xDE { # GDB
			hex 1 GDB
			goto $dataStart
			set modeDict [dict create 1 Function 2 Parametric 3 Polar 4 Sequence 5 3D 6 Differential]
			set g_count [uint8 Graph\ count]
			entryd Angle\ mode [uint8] 1 [dict create 1 Radians 2 Degrees 3 Gradians]
			entryd Complex\ mode [uint8] 1 [dict create 1 Real 2 Rectangular 3 Polar]
			entryd Graph\ mode [set graphs [uint8]] 1 $modeDict
			if {$g_count > 1} {
				section Second\ graph {
					uint8 "Active graph index (0-based)"
					lappend graphs [uint8]
					move -1
					entryd Graph\ mode\ 2 [uint8] 1 $modeDict
					entryd Split\ mode [uint8] 1 [dict create 1 Full 2 Top/Bottom 3 Left/Right]
					entryd Split\ ratio [uint8] 1 [dict create 1 1:1 2 1:2 3 2:1]
				}
			}
			set g_count 0
			foreach gmode $graphs {
				incr g_count
				section Graph\ $g_count
				set numbers {xmin xmax xscl ymin ymax yscl Deltax Deltay}
				set EquPtfx ""
				switch $gmode {
					1 {
						lappend numbers xres
						set EquPrfx y
					}
					2 {
						lappend numbers tmin tmax tstep
						set EquPrfx \[xy]t
					}
					3 {
						lappend numbers Thetamin Thetamax Thetastep
						set EquPrfx r
					}
					4 {
						lappend numbers nmin nmax plotstrt plotstep
						set EquPrfx u
					}
					5 {
						lappend numbers zmin zmax zscl eyetheta eyephi eyepsi ncontour scale1 scale2 scale3
						set EquPrfx z
					}
					6 {
						lappend numbers t0 tmax tstep tplot diftol estep fldres ncurves dtime
						set EquPrfx y
						set EquPtfx \'
					}
				}
				section Numbers {
					foreach num $numbers {
						entry $num [read68KNumb] 10 [expr [pos]-10]
					}
				}
				section "Format flags" {
					set Flags [hex 2]
					sectionvalue $Flags
					MaskRead $Flags 0x01 { 1 "Coordinates: Polar" 0 "Coordinates: Rect"} 2
					MaskRead $Flags 0x02 { 1 "Leading Cursor: On" 0 "Leading Cursor: Off"} 2
					MaskRead $Flags 0x04 { 1 "Labels: On" 0 "Labels: Off"} 2
					MaskRead $Flags 0x08 { 1 "3D Axes: Box" 0 "3D Axes: Axes"} 2
					MaskRead $Flags 0x10 { 1 "Axes: Off" 0 "Axes: On"} 2
					MaskRead $Flags 0x20 { 1 "Grid: On" 0 "Grid: Off"} 2
					MaskRead $Flags 0x40 { 1 "Graph Order: Simul" 0 "Graph Order: Seq"} 2
					MaskRead $Flags 0x80 { 1 "Coordinates: Off" 0 "Coordinates: On"} 2
					MaskRead $Flags 0x0100 {1 "Style: Wire Frame" 0 "Style: Hidden Surface"} 2
					MaskRead $Flags 0x0200 Unknown 2
					MaskRead $Flags 0x0400 {1 "Discontinuity Detection: Off" 0 "Discontinuity Detection: On"} 2
					MaskRead $Flags 0x0800 {1 "3D View Expanded" 0 "3D View Not Expanded"} 2
					MaskRead $Flags 0x1000 Unknown 2
					# Sequence flags
					MaskRead $Flags 0x2000 {1 "Build web: Auto" 0 "Build web: Trace"} 2
					MaskRead $Flags 0xC000 [dict create 0x0000 "Axes: Custom" 0x4000 "Axes: Web" 0x8000 "Axes: Time" 0xC000 "Axes: ~Time"] 2
				}
				foreach axis {X Y} {
					set a [int8]
					set b $a
					if {$gmode == 4} {
						set b u
						if {$a == -1} {
							set b n
						} elseif $a {
							set b u$a
						}
					} elseif {$gmode == 6} {
						set b t
						if $a {
							set b "y[expr abs($a)-100?abs($a):""][expr $a<0?"'":""]"
						}
					}
					entry "$axis Axis" $b 1 [expr [pos]-1]
				}
				section "Differential flags" {
					set Flags [hex 2]
					sectionvalue $Flags
					MaskRead $Flags 1 {1 "EULER" 0 "RK"} 2
					MaskRead $Flags 6 [dict create 0x0000 FLDOFF 0x0002 DIRFLD 0x0004 SLPFLD 0x0006 ~SLPFLD] 2
					MaskRead $Flags 16 {1 "Custom Axes" 0 "Uncustom Axes"} 2
					MaskRead $Flags 0xFFE8 Unknown 2
				}
				entryd Style\ 3D [hex 1] 1 [dict create 0x00 Wire\ Frame 0x01 Hidden\ Surface 0x02 Contour\ Levels 0x03 "Wire and Contour" 0x04 Implicit\ Plot]
				hex 1 Reserved
				section Equations {
					set n [uint8 Equation\ count]
					for_n $n {
						set a [uint8]
						move -1
						if {$gmode == 2} {
							set EquPrfx [expr $a & 0x80?"y":"x"]t
							set a [expr $a & 0x7F]
						}
						section $EquPrfx$a$EquPtfx {
							uint8 Equation\ number
							set size [uint16 "Expression size"]
							Read68kVar $size $EquPrfx$a$EquPtfx
						}
					}
				}
				section "Initial Values" {
					set values [uint8 "Initial value count"]
					for_n $values {
						section "" {
							sectionname $EquPrfx\i[uint8 Equation\ number]
							set size [uint16 "Value size"]
							Read68kVar $size ""
						}
					}
				}
				if {$gmode != 5} {
					section Table {
						section "Table flags" {
							set Flags [hex 1]
							sectionvalue $Flags
							MaskRead $Flags 63 Unknown
							MaskRead $Flags 64 {1 "Independent: Ask" 0 "Independent: Auto"}
							MaskRead $Flags 128 {1 "Graph <-> Table: On" 0 "Graph <-> Table: Off"}
						}
						foreach num {tblStart Deltatbl} {
							entry $num [read68KNumb] 10 [expr [pos]-10]
						}
						section tblInput {
							set size [uint16 "List data size"]
							Read68kVar $size ""
						}
					}
				}
				endsection
			}
		}
		0xDF { # PICTURE
			hex 1 Picture
			goto $dataStart
			set height [uint16 Height]
			set width [uint16 Width]
			bytes [expr {$height * (($width+7)/8)}] Data
		}
		0xE0 { # TEXT
			hex 1 Text
			goto $dataStart
			uint16 "Cursor offset"
			set delim 1
			while {$delim} {
				section -collapsed Line {
					set LineStart [pos]
					set delim [hex 1]
					while {$delim ni {0 13}} {
						set delim [uint8]
					}
					move -2
					set lineLen [expr [pos]-$LineStart]
					goto $LineStart
					entryd "Line type" [hex 1] 1 [dict create 0x0C Page\ break 0x20 Normal 0x43 Command 0x50 Print\ object]
					if $lineLen {
						sectionvalue [ascii $lineLen "Line"]
					} else {
						entry Line ""
					}
					entryd Delimiter [hex 1] 1 [dict create 0x00 EOF 0x0D Line\ End]
				}
			}
		}
		0xE1 { # FIGURE
		}
		0xE2 { # MACRO
		}
		0xF3 { # ASM
			hex 1 ASM
			goto $dataStart
			bytes [expr {$dataSize-1}] Data
		}
		0xF8 { # OTHER
			# TODO: base this on the ID instead of AppVar magic (68k-natives might not have this)
			hex 1 OTH
			move -2
			entry Magic [set a [String_68]]
			set endLoc [pos]
			goto $dataStart
			if {$a eq "BOOK"} {
				# Incomplete. TODO: finish
				hex 4 Magic\ BEB
				hex 4 checksum?
				set headOffset [hex 4 Header\ offset]
				set metaOffset [hex 4 Metadata\ offset]
				set dataOffset [hex 4 Data\ offset]
				goto $dataStart
				move $headOffset
				section Head {
					set c [uint32 Entry\ count]
					for_n $c {
						int32 number
						int16 smaller_number
					}
				}
				goto $dataStart
				move $metaOffset
				section Data
				# flags
				# bit 0 nz == small font available
				# bit 1 nz == large font available
				hex 2 Flags
				for_n [uint32 Section\ count] {
					section ""
					set a [entryd Section\ ID [int32] 4 {-6 Text -3 Font\ Sizes -4 Unknown -2 Lines}]
					sectionname $a
					hex 4 Magic
					int32 Unknown
					hex 8 Null
					set b [uint32 "Offset in data"]
					set c [uint32 "Section data size"]
					set d [pos]
					goto $dataStart
					move $dataOffset
					move $b
					if {$a eq "Text"} {
						set textSection [pos]
						bytes $c Text
					} elseif {$a eq "Lines"} {
						while {$dataStart+$dataOffset+$b+$c>[pos]} {
							set pageOffsets {}
							section Text {
								hex 4 magic?
								# flags?
								hex 4 magic\ 2
								set page_count [uint32 Page\ count]
								section -collapsed Page\ offsets {
									for {set a 0} {$a < $page_count} {incr a} {
										lappend pageOffsets [uint32 Page\ offset]
									}
								}
								set pagesStart [pos]
								set page 0
								foreach page_offset $pageOffsets {
									goto [expr {$pagesStart+$page_offset}]
									incr page
									section -collapsed Page\ $page {
										set count [uint32 Line\ count]
										for_n $count {
											section -collapsed Line {
												int32 Unknown
												int32 Unknown
												set textStart [uint32 Text\ start]
												set textEnd [uint32 Text\ end]
												uint32 Pixel\ row
												uint16 Width
												uint16 Height
												if {$textStart-$textEnd} {
													set ret [pos]
													goto $textSection
													move $textStart
													sectionvalue [string map $font_map [str [expr $textEnd-$textStart] isolatin1]]
													goto $ret
												}
											}
										}
									}
								}
							}
						}
					} else {
						# font data:
						# bits: 76543210 S L (font)
						#       00000000 M M
						#       00000001 S M
						#       00000010 M L
						bytes $c data
					}
					goto $d
					endsection
				}
				endsection
			} else {
				ReadAppVar [expr $endLoc-[pos]+1]
			}
			# sometimes AppVars switch endianness
			big_endian
		}
		default {
			set lineEnd [pos]
			set expression [read_RPN_expression]
			entry Line\ 1 $expression [expr $lineEnd-[pos]] $dataStart
		}
	}
	goto [expr $dataStart+$dataSize]
}
