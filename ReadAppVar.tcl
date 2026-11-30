# TI-AppVar parser Hex Fiend template include
# Version 1.0
# (c) 2021-2026 LogicalJoe
# .hidden = true;


# F347BFA7 - Study cards
# F347BFA8 - Study cards settings
# F347BFAA - Cell Sheet
# F347BFAB - Cell Sheet state
# F347BFAF - Notefolio

proc ReadAppVar {datasize} {
	proc readByLine {codesize {delimiter 10} {terminator 500}} {
		section "Body"
		set start [pos]
		set number 0
		set term 400
		while {[pos] < $codesize+$start && ($term != $terminator)} {
			set linesize 0
			set term 400
			while {($term != $delimiter) && ([pos] < $codesize+$start) && ($term != $terminator)} {
				incr linesize 1
				set term [uint8]
			}
			incr number
			if {$linesize!=0} {
				move -$linesize
				entry Line\ $number [str $linesize utf8] $linesize [expr [pos]-$linesize]
			}
		}
		endsection
	}

	proc uint16l {a {b -1}} {
		if {$b==-1} {
			set	b [uint16]
			entry	$a [format "0x%04X" [set x $b]] 2 [expr [pos]-2]
		} else {
			entry	$a [format "0x%04X" $b] 3 [expr [pos]-2]
		}
		return $b
	}

	set	head 0
	if {$datasize > 4} {
		set	head [str 4 ascii]
		move	-4
	}

	if {$head in {"PYCD" "PYSC" "PYMP"}} {
		set a [pos]
		ascii 4 "Python"
		section -collapsed "Record (NUL)"
		set record_size [uleb128 "Record size"]
		while {$record_size} {
			set record [hex 1]
			set record_name [entryd "Record type" $record 1 [dict create 0x01 Filename 0x02 Menu\ definitions]]
			sectionname "Record ($record_name)"
			if {$record_size==1} {
				entry [expr {$record in {0x01 0x02} ? $record_name:"Data"}] ""
			} elseif {$record==2} {
				readByLine [expr $record_size-1]
			} elseif {$record==1} {
				sectionvalue [str [expr $record_size-1] utf8 "Filename"]
			} else {
				bytes [expr $record_size-1] "Data"
			}
			endsection
			section -collapsed "Record (NUL)"
			set record_size [uleb128 "Record size"]
		}
		endsection
		if {$head=="PYMP"} {
			bytes [expr $datasize+$a-[pos]] "Compiled module"
		} else {
			readByLine [expr $datasize+$a-[pos]]
		}
	} elseif {$head == "IM8C"} {
		#https://github.com/TI-Planet/img2calc/blob/4d5599177229c18f0e28b12f90b881bb09f78b77/index.html#L1153-L1213
		set	start [pos]
		ascii	4 "Python image"
		entry	Width [expr [uint8]+256*[uint8]+256*256*[uint8]] 3 [expr [pos]-3]
		entry	Height [expr [uint8]+256*[uint8]+256*256*[uint8]] 3 [expr [pos]-3]
		section Palette {
			hex	1 0x01
			# bool
			uint8	has\ alpha
			# 0-indexed
			uint8	transparent\ index
			# 565 colors
			set colors [uint8]
			if !$colors {
				set colors 256
			}
			entry	"Palette entry count" $colors 1 [expr [pos]-1]
			section -collapsed Palette {
				set index 0
				while {$colors > 0} {
					uint16l "Index $index"
					incr colors -1
					incr index
				}
			}
		}
		bytes	[expr $start+$datasize-[pos]] "RLE image data"
	} elseif {$head == "\xf3\x47\xbf\xa7"} {
		#Credit to Zeroko
		#https://www.ticalc.org/archives/files/fileinfo/477/47772.html
		#https://www.ticalc.org/pub/text/misc/studycards83.txt

		proc ReadCardItem {} {
			section	-collapsed "Item"
			set	kind [hex 1 "Type"]
			if {$kind == 1} {
				uint8	"Y coord"
				uint8	"X coord"
				sectionvalue Text:\ [cstr ascii "Text"]
			} elseif {$kind == 9} {
				sectionvalue "Image"
				uint8	"Y coord"
				uint8	"X coord"
				set	Height [uint8 "Height"]
				set	Width [uint8 "Width"]
				hex	[expr $Height*-((-$Width)/8)] "Data"
				#hacky way to ceil
			} else {
				sectionvalue "Error"
			}
			endsection
		}
		proc ReadCardScreen {end} {
			section	"Screen"
			set	items [uint8 "Item count"]
			for_n $items {
				ReadCardItem
			}
			# Creator 2.1.0.269 appends 50h, then one property byte per screen item.
			# not used on-calculator
			if {[pos] < $end} {
				if {[uint8] == 0x50} {
					entry "Editor metadata marker" 0x50 1 [expr {[pos]-1}]
					section -collapsed "Element properties" {
						if {[pos]+$items > $end} {
							sectionvalue {Warning: Truncated}
							set items [expr {$end-[pos]}]
						}
						for {set a 1} {$a <= $items} {incr a} {
							section -collapsed "Element $a" {
								sectionvalue [set properties [hex 1 Properties]]
								MaskRead $properties 1 {1 "Soft-wrapped" 0 "Not soft-wrapped"}
								MaskRead $properties 2 {1 "Left-justified" 0 "No left-justify flag"}
								MaskRead $properties 4 {1 "Right-justified" 0 "No right-justify flag"}
								MaskRead $properties 8 {1 "Centered" 0 "No center flag"}
								MaskRead $properties 240 Reserved
							}
						}
					}
				} else {
					move	-1
				}
			}
			endsection
		}
		proc ReadCardSide {end} {
			section	-collapsed "Card side"
			set	start [pos]
			set	screens [uint8 "Screen count"]
			whiless	[expr 2*$screens] {
				lappend	cardscreens [uint16l "offset"]
			}
			set ends [concat [lrange $cardscreens 1 end] [list [expr {$end-$start}]]]
			foreach a $cardscreens b $ends {
				goto	$start
				move	$a
				ReadCardScreen [expr {$start+$b}]
			}
			endsection
		}
		proc ReadCard {Flags number end} {
			section -collapsed "Card $number"
			set	start [pos]
			set	cardsides [uint16l "Card front offset"]
			lappend	cardsides [uint16l "Card back offset"]
			if {[expr 1&$Flags]} {
				uint8	"Level"
			}
			if {[expr 2&$Flags]} {
				uint8	"Choice count"
				uint8	"Correct"
			}
			sectionvalue [cstr ascii "Name"]
			set ends [concat [lrange $cardsides 1 end] [list [expr {$end-$start}]]]
			foreach a $cardsides b $ends {
				goto	$start
				move	$a
				ReadCardSide [expr {$start+$b}]
			}
			endsection
		}

		little_endian
		set	start [pos]
		hex	4 "Study cards"
		uint16l	"Version"
		section Flags {
			set	Flags [format "0x%04X" [uint16]]
			sectionvalue $Flags
			MaskRead $Flags 1 {1 "Use levels" 0 "No levels"} 2
			MaskRead $Flags 2 {1 "Multiple choice" 0 "Self-check"} 2
			MaskRead $Flags 0xFFFC Reserved 2
		}

		section -collapsed "Title text offsets" {
			for {set a 0} {$a < 4} {incr a} {
				set title($a) [uint16l "Offset $a"]
			}
		}

		set r [pos]
		#fix highlighting because section is dumb
		goto	$start
		move	$title(0)
		section "Title strings" {
			for {set a 0} {$a < 4} {incr a} {
				goto $start
				move $title($a)
				cstr ascii "String $a"
			}
		}
		goto $r

		if {[expr 1&$Flags]} {
			uint8	"Level count"
		}
		uint8	"Correct reward"
		uint8	"Incorrect penalty"
		uint8	"Skip penalty"
		set	cardcount [uint8 "Card count"]
		section -collapsed "Card offsets" {
			for {set a 0} {$a < $cardcount} {incr a} {
				lappend cards [uint16l "Offset $a"]
			}
		}

		for {set a 0} {$a < $cardcount} {incr a} {
			goto $start
			move [lindex $cards $a]
			set end [expr {$start+$datasize}]
			if {$a+1 < $cardcount} {
				set end [expr {$start+[lindex $cards [expr {$a+1}]]}]
			}
			ReadCard $Flags $a $end
		}
	} elseif {$head == "\xf3\x47\xbf\xa8"} {
		hex	4 "Study cards settings"
		section Flags {
			set flags [uint8]
			# 0 & 1 are exclusive
			MaskRead $flags 1 {1 "Keep known cards" 0 "Remove known cards"}
			MaskRead $flags 2 {1 "Reintroduce cards" 0 "Do not reintroduce cards"}
			MaskRead $flags 4 {1 "Shuffle cards" 0 "Do not shuffle cards"}
			MaskRead $flags 8 {1 "Ignore levels" 0 "Use levels"}
			MaskRead $flags 16 {1 "Animate flip" 0 "Do not animate flip"}
			MaskRead $flags 32 {1 "5 Box mode: On" 0 "5 Box mode: Off"}
			MaskRead $flags 192 Unknown
		}
		ascii	9 "Current AppVar"
	} elseif {$head == "\xf3\x47\xbf\xab"} {
		hex 4 CelSheet\ State
		ascii 8 Name
		hex 2 Unused
	} elseif {$head == "\xf3\x47\xbf\xaa"} {
		proc cell_ref {title} {
			set location [uint16]
			if {$location} {
				set a [format %c [expr 65+$location/1000]][expr $location%1000]
			} else {
				set a NULL
			}
			entry $title $location\ ($a) 2 [expr [pos]-2]
			return $a
		}
		proc cell_range {label} {
			section -collapsed $label {
				sectionvalue [cell_ref Start]:[cell_ref End]
			}
		}
		proc fixedFieldStr {label size} {
			# TODO: labels are tokens
			section -collapsed $label {
				set a [len_field String]
				# not corrected on load; clamp for display
				if {$a>$size} {set a $size}
				if {$a} {
					sectionvalue [ascii $a String]
				} else {
					entry String ""
				}
				if {$size-$a} {bytes [expr $size-$a] Unused\ buffer}
			}
		}
		hex 4 CelSheet
		ascii 8 Name
		# stored in (iy+$30)
		section Flags {
			sectionvalue [set flags [hex 1]]
			MaskRead $flags 1 {1 "AutoCalc: N" 0 "AutoCalc: Y"}
			MaskRead $flags 2 {1 "Cursor Movement: right" 0 "Cursor Movement: down"}
			MaskRead $flags 4 {1 "Init Help: N" 0 "Init Help: Y"}
			MaskRead $flags 8 {1 "Preview value in editor" 0 "Preview formula in editor"}
			MaskRead $flags 240 Reserved
		}
		# mask 8
		hex 1 Reserved

		section -collapsed "Column Decimal settings" {
			sectionvalue [hex 13]
			move -13
			for {set a 1} {$a < 27} {incr a} {
				set b [expr {$a % 2 ? [uint8] : $b << 4}]
				entryd "Column [format "%c" [expr 64+$a]]" [expr $b>>4&15] 1 [dict create 0 Fix\ 0 1 Fix\ 1 2 Fix\ 2 3 Fix\ 3 4 Fix\ 4 5 Fix\ 5 10 Float]
			}
		}

		foreach t {Scatter Line} {
			section -collapsed "$t Chart" {
				cell_range XRange
				cell_range YRange1
				cell_range YRange2
				cell_range YRange3
				set a [hex 1]
				entry Boolean $a\ ([expr $a?"AxesOff":"AxesOn"]) 1 [expr [pos]-1]
				fixedFieldStr Title 21
			}
		}
		section -collapsed "Pie Chart" {
			cell_range Categories
			cell_range Series
			set a [hex 1]
			entry Boolean $a\ ([expr $a?"Percent":"Number"]) 1 [expr [pos]-1]
			fixedFieldStr Title 10
		}
		section -collapsed "Bar Chart" {
			cell_range Categories
			cell_range Series1
			cell_range Series2
			cell_range Series3
			fixedFieldStr Ser1Name 6
			fixedFieldStr Ser2Name 6
			fixedFieldStr Ser3Name 6
			set a [hex 1]
			entry Boolean $a\ ([expr $a?"Horiz":"Vertical"]) 1 [expr [pos]-1]
			fixedFieldStr Title 21
		}
		big_endian
		while {[set secsiz [uint8]]} {
			move -1
			section -collapsed Cell
			uint8 Record\ size
			sectionvalue [cell_ref Cell\ position]
			set cell_type [uint8]
			section -collapsed "Cell type" {
				set temp [entryd "Cell type" [expr $cell_type&3] 1 [dict create 0 Number 1 String 2 Expression 3 Expression]]
				MaskRead $cell_type 4 [dict create 1 "Invalid record" 0 "Valid record"]
				MaskRead $cell_type 248 Reserved
				sectionvalue $temp\ ([expr $cell_type&4?"Invalid":"Valid"])
			}
			switch -- [expr {$cell_type & 3}] {
				0	{ readZ80Numb }
				1	{ BAZIC [expr $secsiz-8] }
				default	{ readZ80Numb Current
					BAZIC [expr $secsiz-17] }
			}
			hex 2 Insertion\ order
			hex 2 NULs
			endsection
		}
		move -1
		# Cell record with size zero ends cell list
		uint8 "End of cells"
		little_endian
		if {[hex 2]==0x4C08} {
			move -2
			hex 2 "Color Magic 4C08"
			section "Colors" {
				# RGB565 colors
				hex 2 "Scatter YRange1 color" ;# 001F (defaults)
				hex 2 "Scatter YRange2 color" ;# F800
				hex 2 "Scatter YRange3 color" ;# 0000
				hex 2 Unknown ;# preserved, possibly unused
				hex 2 "Line YRange1 color"
				hex 2 "Line YRange2 color"
				hex 2 "Line YRange3 color"
				hex 2 "Bar Series1 color"
				hex 2 "Bar Series2 color"
				hex 2 "Bar Series3 color"
				bytes 24 Buffer
			}
		} else {
			move -2
			hex 2 NULs
		}
	} elseif {$head == "CaJu"} {
		hex 4 CabriJr
		set type [entryd Type [ascii 1] 1 "f File l Language"]
		if {$type == "File"} {
			set struct [hex 1]
			if {$struct==0x04} {
				entry Structure 4\ (Uncompressed) 1 [expr [pos]-1]
				hex 1 Unknown
				uint16 Cursor\ X
				uint8 Cursor\ Y
				set n [uint8 "Block count"]
				for {set a 0} {$a < $n} {incr a} {
					hex 21 Block\ $a
				}
				# cstr
			} else {
				entry Structure $struct\ (Compressed) 1 [expr [pos]-1]
				hex 1 Reserved
				uint8 Maybe\ cursor\ X ;# [expr 2*$n+36]
				uint8 Maybe\ cursor\ Y ;# [expr 2*$n+18]
				# each block is 18 bytes
				set n [uint8 "Block count"]
				for {set a 0} {$a < $n} {incr a} {
					hex 18 Block\ $a
				}
				# what is this?
				# if {$e == 0x20} { uint16 }
			}
		} elseif {$type == "Language"} {
			hex 2 "Unknown (0x015F)"
			ascii 3 "Lang ID"
			set start [pos]
			set start2 [pos]
			set lines [split [ascii [expr $datasize-10]] \x0D]
			goto $start
			set lineIndex -1
			for {set mainMenu 1} {$mainMenu < 6} {incr mainMenu} {
				set submenus ""
				incr lineIndex
				section -collapsed F$mainMenu {
					foreach word [split [lindex $lines $lineIndex] ","] {
						if {$word == ""} {
							lappend submenus $prevWord
						} else {
							entry Word $word [string length $word] $start
						}
						incr start [expr [string length $word]+1]
						move [expr [string length $word]+1]
						set prevWord $word
					}
					set submenus [lsearch -all -inline -regexp $submenus {\S+}]
					foreach menu $submenus {
						incr lineIndex
						section $menu {
							foreach word [split [lindex $lines $lineIndex] ","] {
								entry Word $word [string length $word] $start
								incr start [expr [string length $word]+1]
								move [expr [string length $word]+1]
							}
						}
					}
				}
			}
			move	-1
			# 0D0D2C3B0D is end of menus
			hex 5 Menus\ end
			section -collapsed Texts {
				foreach line [lrange $lines [expr $lineIndex+3] [expr $lineIndex+24]] {
					entry Word $line [string length $line] [pos]
					move [expr [string length $line]+1]
				}
			}
			incr	lineIndex 25
			set count 1
			while {$count} {
				section -collapsed "Help screen" {
					set count [lindex $lines $lineIndex]
					ascii 1 "Line count"
					move 1
					foreach line [lrange $lines [expr $lineIndex+1] [expr $lineIndex+$count]] {
						entry 0 $line [string length $line] [pos]
						move [expr [string length $line]+1]
					}
					incr lineIndex [expr $count+1]
				}
			}
		}
	} elseif {$head == "\xf3\x47\xbf\xaf"} {
		set	start [pos]
		hex	4 NoteFolio
		hex	4 NULs
		ascii	8 Name
		uint16	Size
		hex	6 Unknown
		cstr	ascii Text
		if {$datasize+$start-[pos] != 0} {
			bytes	[expr $datasize-[pos]+$start] Unknown
		}
	} elseif {$datasize > 0} {
		bytes	$datasize "Data"
	} else {
		entry	"Data" ""
	}
}
