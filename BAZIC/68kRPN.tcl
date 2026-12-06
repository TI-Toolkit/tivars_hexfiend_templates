# TI 68k RPN parser Hex Fiend template include
# Version 3.0
# (c) 2021-2026 LogicalJoe
# .hidden = true;

proc read68KNumb {} {
	set flags [uint16]
	set digits [string range [hex 7] 2 end]
	move 1
	# AMS tests the first mantissa word for zero, and its first byte for sign.
	if {$flags == 0 || [string range $digits 0 3] eq "0000"} {return 0.}
	if {![regexp {^[0-9]{14}$} $digits]} {error "Invalid 68k BCD mantissa"}
	set sign [expr {($flags & 0x8000) && [string range $digits 0 1] ne "00" ? "⁻" : ""}]
	set exponent [expr {($flags & 0x7FFF)-0x4000}]
	set digits [string trimright $digits 0]
	if {$exponent < -3 || $exponent >= 14} {
		set power [string map {- ⁻} $exponent]
		return "$sign[string index $digits 0].[string range $digits 1 end]ᴇ$power"
	}
	set point [expr {$exponent+1}]
	if {$point <= 0} {
		return "$sign.[string repeat 0 [expr {-$point}]]$digits"
	}
	append digits [string repeat 0 [expr {max(0,$point-[string length $digits])}]]
	return "$sign[string range $digits 0 [expr {$point-1}]].[string range $digits $point end]"
}

# Map of 68k characters which differ from isolatin1
# - Hex Fiend encodes ascii the same as isolatin1
# - UTF-16-only because Tcl 8.5 ships with MacOS
#  - https://core.tcl-lang.org/tips/doc/trunk/tip/600.md
# Note the lack of a return character (typically 0x0D)
variable font_map { \
\x01 ␁ \x02 ␂ \x03 ␃ \x04 ␄ \x05 ␅ \x06 ␆ \x07 [bell] \
\x08 ⌫ \x09 ⇥ \x0A ↴ \x0B ⮵ \x0C ⤒ \x0D ↵ \x0E [lock] \x0F ✓ \
\x10 ■ \x11 ◂ \x12 ▸ \x13 ▴ \x14 ▾ \x15 ← \x16 → \x17 ↑ \
\x18 ↓ \x19 ◀ \x1A ▶ \x1B ⬆ \x1C ∪ \x1D ∩ \x1E ⊂ \x1F ∈ \
\x7F ◆ \
\x80 α \x81 β \x82 Γ \x83 γ \x84 Δ \x85 δ \x86 ε \x87 ζ \
\x88 θ \x89 λ \x8A ξ \x8B ∏ \x8C π \x8D ρ \x8E ∑ \x8F σ \
\x90 τ \x91 φ \x92 ψ \x93 Ω \x94 ω \x95 ᴇ \x96 ℯ \x97 [i] \
\x98 ʳ \x99 ᵀ \x9A x̅ \x9B y̅ \x9C ≤ \x9D ≠ \x9E ≥ \x9F ∠ \
\xA0 … \xA8 √ \xAA ᴳ \xAD ⁻ \
\xB4 ⁻¹ \xB8 ⁺ \xBC ∂ \xBD ∫ \xBE ∞ }

proc format_RPN_integer {value width {radix 10}} {
	set value [string trimleft $value 0]
	if {$value eq ""} {set value 0}
	if {$radix == 10} {
		set digits $value
	} else {
		set digits ""
		while {$value} {
			set digits "[string index 0123456789ABCDEF [expr {$value % $radix}]]$digits"
			set value [expr {$value / $radix}]
		}
		if {$digits eq ""} {set digits 0}
	}
	return "[string repeat 0 [expr {max(0,$width-[string length $digits])}]]$digits"
}

# \0 string \0
proc String_68 {} {
	variable font_map
	move -1
	while {[int8]} {move -2}
	set start [pos]
	set expression [cstr isolatin1]
	goto [expr {$start-2}]
	return [string map $font_map $expression]
}

# read args to 0xE5 or argv[1] args
proc read_RPN_arguments {{n -1} {d ,}} {
	set list {}
	for {set c $n} {$c != 0 && ($c > 0 || [hex_peek] != 0xE5)} {incr c -1} {
		lappend list [read_RPN_expression]
	}
	if {$n < 0} {move -1}
	return [join $list $d]
}

# https://debrouxl.github.io/gcc4ti/estack.html
variable 68kRPN_TAGS [dict create \
	0x01 q \
	0x02 r \
	0x03 s \
	0x04 t \
	0x05 u \
	0x06 v \
	0x07 w \
	0x08 x \
	0x09 y \
	0x0A z \
	0x0B a \
	0x0C b \
	0x0D c \
	0x0E d \
	0x0F e \
	0x10 f \
	0x11 g \
	0x12 h \
	0x13 i \
	0x14 j \
	0x15 k \
	0x16 l \
	0x17 m \
	0x18 n \
	0x19 o \
	0x1A p \
	0x1B q \
	0x24 π \
	0x25 ℯ \
	0x26 \[i\] \
	0x27 {⁻∞} \
	0x28 ∞ \
	0x29 ±∞ \
	0x2A undef \
	0x2B false \
	0x2C true \
	0x2E "" \
	0x2F {cosh⁻¹} \
	0x30 {sinh⁻¹} \
	0x31 {tanh⁻¹} \
	0x32 {sech⁻¹} \
	0x33 {csch⁻¹} \
	0x34 {coth⁻¹} \
	0x35 cosh \
	0x36 sinh \
	0x37 tanh \
	0x38 sech \
	0x39 csch \
	0x3A coth \
	0x3B {cos⁻¹} \
	0x3C {sin⁻¹} \
	0x3D {tan⁻¹} \
	0x3E {sec⁻¹} \
	0x3F {csc⁻¹} \
	0x40 {cot⁻¹} \
	0x44 cos \
	0x45 sin \
	0x46 tan \
	0x47 sec \
	0x48 csc \
	0x49 cot \
	0x4B abs \
	0x4C angle \
	0x4D ceiling \
	0x4E floor \
	0x4F int \
	0x50 sign \
	0x51 {√} \
	0x52 ℯ^ \
	0x53 ln \
	0x54 log \
	0x55 fPart \
	0x56 iPart \
	0x57 conj \
	0x58 imag \
	0x59 real \
	0x5A approx \
	0x5B tExpand \
	0x5C tCollect \
	0x5D getDenom \
	0x5E getNum \
	0x60 cumSum \
	0x61 det \
	0x62 colNorm \
	0x63 rowNorm \
	0x64 norm \
	0x65 mean \
	0x66 median \
	0x67 product \
	0x68 stdDev \
	0x69 sum \
	0x6A variance \
	0x6B unitV \
	0x6C dim \
	0x6D {mat▸list} \
	0x6E newList \
	0x6F rref \
	0x70 ref \
	0x71 identity \
	0x72 diag \
	0x73 colDim \
	0x74 rowDim \
	0x75 ᵀ \
	0x76 ! \
	0x77 % \
	0x78 ʳ \
	0x79 not \
	0x7A ⁻ \
	0x80 {→} \
	0x81 | \
	0x82 " xor " \
	0x83 " or " \
	0x84 " and " \
	0x85 < \
	0x86 {≤} \
	0x87 = \
	0x88 {≥} \
	0x89 > \
	0x8A ≠ \
	0x8B + \
	0x8C { .+ } \
	0x8D - \
	0x8E { .- } \
	0x8F * \
	0x90 { .* } \
	0x91 / \
	0x92 { ./ } \
	0x93 ^ \
	0x94 { .^ } \
	0x96 solve \
	0x97 cSolve \
	0x98 nSolve \
	0x99 zeros \
	0x9A cZeros \
	0x9B fMin \
	0x9C fMax \
	0x9E polyEval \
	0x9F randPoly \
	0xA0 crossP \
	0xA1 dotP \
	0xA2 gcd \
	0xA3 lcm \
	0xA4 mod \
	0xA5 intDiv \
	0xA6 remain \
	0xA7 nCr \
	0xA8 nPr \
	0xA9 {P▸Rx} \
	0xAA {P▸Ry} \
	0xAB {R▸Pθ} \
	0xAC {R▸Pr} \
	0xAD augment \
	0xAE newMat \
	0xAF randMat \
	0xB0 simult \
	0xB1 part \
	0xB2 {exp▸list} \
	0xB3 randNorm \
	0xB4 mRow \
	0xB5 rowAdd \
	0xB6 rowSwap \
	0xB7 arcLen \
	0xB8 nInt \
	0xB9 ∏ \
	0xBA ∑ \
	0xBB mRowAdd \
	0xBC ans \
	0xBD entry \
	0xBE exact \
	0xBF log \
	0xC0 comDenom \
	0xC1 expand \
	0xC2 factor \
	0xC3 cFactor \
	0xC4 ∫ \
	0xC5 ∂ \
	0xC6 avgRC \
	0xC7 nDeriv \
	0xC8 taylor \
	0xC9 limit \
	0xCA propFrac \
	0xCB when \
	0xCC round \
	0xCE left \
	0xCF right \
	0xD0 mid \
	0xD1 shift \
	0xD2 seq \
	0xD3 {list▸mat} \
	0xD4 subMat \
	0xD6 rand \
	0xD7 min \
	0xD8 max \
	0xE7 : \
	0xE8 "" \
	0xEA ± \
	0xEB ± \
	0xED eigVc \
	0xEE eigVl \
	0xEF \' \
	0xF1 deSolve \
	0xF4 isPrime \
	0xF9 rotate \
]

variable 68kRPN_SysTags [dict create \
	0x01 {x̅} \
	0x02 {y̅} \
	0x03 {∑x} \
	0x04 {∑x²} \
	0x05 {∑y} \
	0x06 {∑y²} \
	0x07 {∑xy} \
	0x08 Sx \
	0x09 Sy \
	0x0A σx \
	0x0B σy \
	0x0C nStat \
	0x0D minX \
	0x0E minY \
	0x0F q1 \
	0x10 medStat \
	0x11 q3 \
	0x12 maxX \
	0x13 maxY \
	0x14 corr \
	0x15 {R²} \
	0x16 medx1 \
	0x17 medx2 \
	0x18 medx3 \
	0x19 medy1 \
	0x1A medy2 \
	0x1B medy3 \
	0x1C xc \
	0x1D yc \
	0x1E zc \
	0x1F tc \
	0x20 rc \
	0x21 θc \
	0x22 nc \
	0x23 xfact \
	0x24 yfact \
	0x25 zfact \
	0x26 xmin \
	0x27 xmax \
	0x28 xscl \
	0x29 ymin \
	0x2A ymax \
	0x2B yscl \
	0x2C Δx \
	0x2D Δy \
	0x2E xres \
	0x2F xgrid \
	0x30 ygrid \
	0x31 zmin \
	0x32 zmax \
	0x33 zscl \
	0x34 eyeθ \
	0x35 eyeφ \
	0x36 θmin \
	0x37 θmax \
	0x38 θstep \
	0x39 tmin \
	0x3A tmax \
	0x3B tstep \
	0x3C nmin \
	0x3D nmax \
	0x3E plotStrt \
	0x3F plotStep \
	0x40 zxmin \
	0x41 zxmax \
	0x42 zxscl \
	0x43 zymin \
	0x44 zymax \
	0x45 zyscl \
	0x46 zxres \
	0x47 zθmin \
	0x48 zθmax \
	0x49 zθstep \
	0x4A ztmin \
	0x4B ztmax \
	0x4C ztstep \
	0x4D zxgrid \
	0x4E zygrid \
	0x4F zzmin \
	0x50 zzmax \
	0x51 zzscl \
	0x52 zeyeθ \
	0x53 zeyeφ \
	0x54 znmin \
	0x55 znmax \
	0x56 zpltstep \
	0x57 zpltstrt \
	0x58 seed1 \
	0x59 seed2 \
	0x5A ok \
	0x5B errornum \
	0x5C sysMath \
	0x5D sysData \
	0x5E regEq \
	0x5F regCoef \
	0x60 tblInput \
	0x61 tblStart \
	0x62 Δtbl \
	0x63 fldpic \
	0x64 eyeψ \
	0x65 tplot \
	0x66 diftol \
	0x67 zeyeψ \
	0x68 t0 \
	0x69 dtime \
	0x6A ncurves \
	0x6B fldres \
	0x6C Estep \
	0x6D zt0de \
	0x6E ztmax \
	0x6F ztstep \
	0x70 ztplotde \
	0x71 ncontour \
]

variable 68kRPN_ExTags [dict create \
	0x01 # \
	0x02 getKey \
	0x03 getFold \
	0x04 switch \
	0x05 {▸} \
	0x06 ord \
	0x07 expr \
	0x08 char \
	0x09 string \
	0x0A getType \
	0x0B getMode \
	0x0C setFold \
	0x0D ptTest \
	0x0E pxlTest \
	0x0F setGraph \
	0x10 setTable \
	0x11 setMode \
	0x12 format \
	0x13 inString \
	0x14 & \
	0x15 {▸DD} \
	0x16 {▸DMS} \
	0x17 {▸Rect} \
	0x18 {▸Polar} \
	0x19 {▸Cylind} \
	0x1A {▸Sphere} \
	0x26 ∠ \
	0x27 tmpCnv \
	0x28 ΔtmpCnv \
	0x29 getUnits \
	0x2A setUnits \
	0x2B 0b \
	0x2C 0h \
	0x2D {▸Bin} \
	0x2E {▸Dec} \
	0x2F {▸Hex} \
	0x30 det \
	0x31 ref \
	0x32 rref \
	0x33 simult \
	0x34 getConfg \
	0x35 augment \
	0x36 mean \
	0x37 product \
	0x38 stdDev \
	0x39 sum \
	0x3A variance \
	0x3B ΔList \
	0x46 isClkOn \
	0x47 getDate \
	0x48 getTime \
	0x49 getTmZn \
	0x4A setDate \
	0x4B setTime \
	0x4C setTmZn \
	0x4D dayOfWk \
	0x4E startTmr \
	0x4F checkTmr \
	0x50 timeCnv \
	0x51 getDtFmt \
	0x52 getTmFmt \
	0x53 getDtStr \
	0x54 getTmStr \
	0x55 setDtFmt \
	0x56 setTmFmt \
	0x57 root \
	0x58 exprIO \
	0x59 impDif \
	0x5A stDevPop \
	0x5B isVar \
	0x5C isLocked \
	0x5D isArchiv \
	0x5E ᴳ \
	0x5F {▸Grad} \
	0x60 {▸Rad} \
	0x61 {▸ln} \
	0x62 {▸logbase} \
]

variable 68kRPN_ITags [dict create \
	0x01 ClrDraw \
	0x02 ClrGraph \
	0x03 ClrHome \
	0x04 ClrIO \
	0x05 ClrTable \
	0x06 Custom \
	0x07 Cycle \
	0x08 Dialog \
	0x09 DispG \
	0x0A DispTbl \
	0x0B Else \
	0x0C EndCustm \
	0x0D EndDlog \
	0x0E EndFor \
	0x0F EndFunc \
	0x10 EndIf \
	0x11 EndLoop \
	0x12 EndPrgm \
	0x13 EndTBar \
	0x14 EndTry \
	0x15 EndWhile \
	0x16 Exit \
	0x17 Func \
	0x18 Loop \
	0x19 Prgm \
	0x1A ShowStat \
	0x1B Stop \
	0x1C Then \
	0x1D {Toolbar} \
	0x1E Trace \
	0x1F Try \
	0x20 ZoomBox \
	0x21 ZoomData \
	0x22 ZoomDec \
	0x23 ZoomFit \
	0x24 ZoomIn \
	0x25 ZoomInt \
	0x26 ZoomOut \
	0x27 ZoomPrev \
	0x28 ZoomRcl \
	0x29 ZoomSqr \
	0x2A ZoomStd \
	0x2B ZoomSto \
	0x2C ZoomTrig \
	0x2D DrawFunc \
	0x2E DrawInv \
	0x2F Goto \
	0x30 Lbl \
	0x31 Get \
	0x32 Send \
	0x33 GetCalc \
	0x34 SendCalc \
	0x35 NewFold \
	0x36 PrintObj \
	0x37 RclGDB \
	0x38 StoGDB \
	0x39 ElseIf \
	0x3A If \
	0x3B If \
	0x3C RandSeed \
	0x3D While \
	0x3E LineTan \
	0x3F CopyVar \
	0x40 Rename \
	0x41 Style \
	0x42 Fill \
	0x43 Request \
	0x44 PopUp \
	0x45 PtChg \
	0x46 PtOff \
	0x47 PtOn \
	0x48 PxlChg \
	0x49 PxlOff \
	0x4A PxlOn \
	0x4B MoveVar \
	0x4C DropDown \
	0x4D Output \
	0x4E PtText \
	0x4F PxlText \
	0x50 DrawSlp \
	0x51 Pause \
	0x52 Return \
	0x53 Input \
	0x54 PlotsOff \
	0x55 PlotsOn \
	0x56 Title \
	0x57 Item \
	0x58 InputStr \
	0x59 LineHorz \
	0x5A LineVert \
	0x5B PxlHorz \
	0x5C PxlVert \
	0x5D AndPic \
	0x5E RclPic \
	0x5F RplcPic \
	0x60 XorPic \
	0x61 DrawPol \
	0x62 Text \
	0x63 OneVar \
	0x64 StoPic \
	0x65 Graph \
	0x66 Table \
	0x67 NewPic \
	0x68 DrawParm \
	0x69 CyclePic \
	0x6A CubicReg \
	0x6B ExpReg \
	0x6C LinReg \
	0x6D LnReg \
	0x6E MedMed \
	0x6F PowerReg \
	0x70 QuadReg \
	0x71 QuartReg \
	0x72 TwoVar \
	0x73 Shade \
	0x74 For \
	0x75 Circle \
	0x76 PxlCrcl \
	0x77 NewPlot \
	0x78 Line \
	0x79 PxlLine \
	0x7A Disp \
	0x7B FnOff \
	0x7C FnOn \
	0x7D Local \
	0x7E DelFold \
	0x7F DelVar \
	0x80 Lock \
	0x81 Prompt \
	0x82 SortA \
	0x83 SortD \
	0x84 {Unlock} \
	0x85 NewData \
	0x86 Define \
	0x87 Else \
	0x88 ClrErr \
	0x89 PassErr \
	0x8A DispHome \
	0x8B Exec \
	0x8C Archive \
	0x8D Unarchiv \
	0x8E LU \
	0x8F QR \
	0x90 BldData \
	0x91 DrwCtour \
	0x92 NewProb \
	0x93 SinReg \
	0x94 Logistic \
	0x95 CustmOn \
	0x96 CustmOff \
	0x97 SendChat \
	0x99 Request \
	0x9A ClockOn \
	0x9B ClockOff \
	0x9C SendCalc \
	0x9D GetCalc \
	0x9E {DelType} \
	0x9F {Data▸Mat} \
	0xA0 {Mat▸Data} \
]

proc dictionary_lookup {dictionary key fallback} {
	if {[dict exists $dictionary $key]} {
		return [dict get $dictionary $key]
	}
	return $fallback
}

proc RPN_display_class {tag} {
	if {$tag <= 0x1E || $tag == 0xF0} {return symbol}
	if {$tag <= 0x20} {return integer}
	if {$tag <= 0x22} {return fraction}
	if {$tag == 0x23} {return float}
	if {$tag <= 0x2E} {return literal}
	if {$tag <= 0x74} {return function}
	if {$tag <= 0x7E || $tag in {0xEA 0xEF 0xF2}} {return unary}
	# binding covers internal tag 7F, store (0x80), and "with" (0x81)
	if {$tag <= 0x81} {return binding}
	if {$tag <= 0x84} {return logical}
	if {$tag <= 0x8A} {return comparison}
	if {$tag <= 0x8E || $tag == 0xEB} {return sum}
	if {$tag <= 0x92} {return product}
	if {$tag <= 0x94} {return power}
	return other
}

# Side means its displayed left/right position.
# Unary parents omit side. Parent is a tag, or an extended-token name:
#   indirect E3/01, unit E3/05, concat E3/14, convert E3/15,16,5F,60,61,
#   vector E3/17..1A, radix E3/2D..2F, grad E3/5E, logbase E3/62.
# ROM Ti 3.10: index_below_display_expression_aux (0x872866), display_statements
# (0x873B5A), English, output mode 1, formatting flags 5EF/5F0 clear.
proc read_RPN_operand {parent {side ""}} {
	set child [hex_peek]
	set class [RPN_display_class $child]
	set symbol [expr {$class eq "symbol"}]
	set low [expr {$class in {binding logical comparison sum}}]
	set binary [expr {$class in {binding logical comparison sum product power}}]
	set wrap 0
	switch $parent {
		0x52 {
			# Euler exponentiation uses the same exponent forms as ordinary powers.
			set wrap [expr {!($symbol || $class eq "integer" || $child in {0xD9 0xD5})}]
		}
		0x93 - 0x94 {
			# A negative stored integer is bare as an exponent, but not as a base.
			if {$side eq "left"} {
				set wrap [expr {!($symbol || $child == 0x1F || $class eq "literal" || $child in {0xD9 0xD5})}]
			} else {
				set wrap [expr {!($symbol || $class eq "integer" || $child in {0xD9 0xD5})}]
			}
		}
		0x75 - vector {
			# A literal matrix stays bare; a list or scalar expression does not.
			set matrix [expr {$child == 0xD9 && [hex_peek -1] == 0xD9}]
			set wrap [expr {!($symbol || $matrix)}]
		}
		0x76 - 0x77 - 0x78 - 0xEF {
			# Repeating this suffix stays bare, but mixing suffixes adds grouping.
			set wrap [expr {!($symbol || $child == 0x1F || $child == $parent)}]
		}
		0x79 {set wrap $binary}
		0x7A - 0xEA {set wrap $low}
		0x81 - 0x82 - 0x83 - 0x84 {
			set wrap [expr {$child >= 0x7F && $child < $parent}]
			# The right operand of "with" never gets extra outer parentheses.
			if {$parent == 0x81 && $side eq "right"} {set wrap 0}
		}
		0x85 - 0x86 - 0x87 - 0x88 - 0x89 - 0x8A {
			# (In)?equalities retain grouping against every comparison.
			set wrap [expr {$class in {binding logical} || $child in {0x79 0x87 0x8A} || ($parent in {0x87 0x8A} && $class eq "comparison")}]
		}
		0x8B - 0x8C {
			set wrap [expr {$class in {binding logical comparison} || $child == 0x79}]
		}
		0x8D - 0x8E - 0xEB {
			set wrap [expr {$class in {binding logical comparison} || $child == 0x79 || ($side eq "right" && $class eq "sum")}]
		}
		0x8F - 0x90 {
			set wrap [expr {$low || $child == 0x79}]
			if {$side eq "right"} {
				# Negative literals and ordinary division get extra grouping.
				set negative [expr {$child == 0x20 || ($child == 0x22 && [hex_peek -1])}]
				if {$child == 0x23} {
					# Zero floats have no sign.
					set negative [expr {[hex_peek -7] && ([hex_peek -9 2] & 0x8000)}]
				}
				if {$negative || $child == 0x91} {set wrap 1}
			}
		}
		0x91 - 0x92 {
			if {$side eq "left"} {
				set wrap [expr {$low || $child == 0x79}]
			} else {
				set wrap [expr {!($symbol || $class in {integer power})}]
			}
		}
		0xCD {
			# DMS components group fractions, "not", and every binary family, including powers.
			set wrap [expr {$class eq "fraction" || $child == 0x79 || $binary}]
		}
		0xD5 {set wrap [expr {$child == 0xD5 || $binary}]}
		indirect {set wrap [expr {!($child <= 0x1B || $child in {0xF0 0x2D})}]}
		convert {set wrap [expr {!($symbol || $child == 0x1F)}]}
		grad {
			set same [expr {$child == 0xE3 && [hex_peek -1] == 0x5E}]
			set wrap [expr {!($same || $symbol || $child == 0x1F)}]
		}
		0x7F - 0x80 - unit - concat - radix - logbase {
			# No contextual outer parentheses.
			set wrap 0
		}
		default {error "No RPN grouping rule for parent $parent"}
	}
	set value [read_RPN_expression]
	if {$wrap} {set value "($value)"}
	return $value
}

# read_RPN_operand owns contextual parentheses; read_RPN_expression owns syntax.
proc read_RPN_expression {} {
	variable 68kRPN_TAGS
	variable 68kRPN_SysTags
	variable 68kRPN_ExTags
	variable 68kRPN_ITags
	set tag_id [hex 1]
	set tag_name [dictionary_lookup $68kRPN_TAGS $tag_id $tag_id]
	set expression $tag_name
	move -2
	switch $tag_id {
		0x00 {
			set expression [String_68]
		}
		0x1C {
			set sysTag [hex 1]
			move -2
			set expression [dictionary_lookup $68kRPN_SysTags $sysTag Sys_$sysTag]
		}
		0x1D -
		0x1E {
			set expression @[expr {$tag_id == 0x1E ? "n" : ""}][uint8]
			move -2
		}
		0x1F - 0x20 - 0x21 - 0x22 {
			set count [expr {$tag_id >= 0x21 ? 2 : 1}]
			set values {}
			for {set part 0} {$part < $count} {incr part} {
				set num_bytes [uint8]
				if {$part == 0} {set zero [expr {$num_bytes == 0}]}
				set back [expr {-$num_bytes-1}]
				move $back
				if {$num_bytes} {
					set magnitude_hex 0x[join [lreverse [regexp -all -inline -start 2 .. [hex $num_bytes]]] {}]
					lappend values [format_RPN_integer [expr {$magnitude_hex}] $num_bytes]
				} else {
					lappend values 0
				}
				move $back
			}
			if {$zero} {
				set expression 0
			} else {
				set expression [join $values /]
				if {$tag_id in {0x20 0x22}} {set expression ⁻$expression}
			}
		}
		0x23 {
			move -8
			set expression [read68KNumb]
			move -11
		}
		0x2D {
			set expression \"[string map [list \" \"\"] [String_68]]\"
		}
		0x2F -
		0x30 - 0x31 - 0x32 - 0x33 - 0x34 - 0x35 - 0x36 - 0x37 -
		0x38 - 0x39 - 0x3A - 0x3B - 0x3C - 0x3D - 0x3E - 0x3F -
		0x40 - 0x41 - 0x42 - 0x43 - 0x44 - 0x45 - 0x46 - 0x47 -
		0x48 - 0x49 - 0x4A - 0x4B - 0x4C - 0x4D - 0x4E - 0x4F -
		0x50 - 0x51 -        0x53 - 0x54 - 0x55 - 0x56 - 0x57 -
		0x58 - 0x59 - 0x5A - 0x5B - 0x5C - 0x5D - 0x5E -
		0x60 - 0x61 - 0x62 - 0x63 - 0x64 - 0x65 - 0x66 - 0x67 -
		0x68 - 0x69 - 0x6A - 0x6B - 0x6C - 0x6D - 0x6E - 0x6F -
		0x70 - 0x71 - 0x72 - 0x73 - 0x74 -
		0xED - 0xEE -
		0xF4 - 0xF6 - 0xF7 {
			# tags with one argument and parentheses
			append expression "([read_RPN_arguments 1])"
		}
		0x52 {
			set expression "$tag_name[read_RPN_operand $tag_id]"
		}
		0x75 - 0x76 - 0x77 - 0x78 - 0xEF {
			# postfix tags
			set expression "[read_RPN_operand $tag_id]$tag_name"
		}
		0x79 {
			# not $expression
			set expression $tag_name\ [read_RPN_operand $tag_id]
		}
		0x7A - 0xEA {
			# negation
			set expression $tag_name[read_RPN_operand $tag_id]
		}
		0x7B - 0x7C - 0x7D {
			# skip the outer list and the first component's row list
			move -2
			set components [list [read_RPN_expression]]
			set column [expr {[hex_peek] == 0xE5}]
			if {$column} {move -2}
			lappend components ∠[read_RPN_expression]
			if {$column} {move -1}
			if {[hex_peek] != 0xE5} {
				if {$column} {move -1}
				set angle [expr {$tag_id == 0x7D ? "∠" : ""}]
				lappend components $angle[read_RPN_expression]
				if {$column} {move -1}
			}
			if {$column} {
				set expression "\[\[[join $components \]\[]\]\]"
				move -1
			} else {
				set expression "\[\[[join $components ,]\]\]"
				move -2
			}
		}
		0x7E {
			set expression "([read_RPN_expression])"
		}
		0x95 - 0x96 - 0x97 -
		0x98 - 0x99 - 0x9A - 0x9B - 0x9C - 0x9D - 0x9E - 0x9F -
		0xA0 - 0xA1 - 0xA2 - 0xA3 - 0xA4 - 0xA5 - 0xA6 - 0xA7 -
		0xA8 - 0xA9 - 0xAA - 0xAB - 0xAC - 0xAD - 0xAE - 0xAF -
		0xB0 -        0xB2 - 0xB3 -
		0xF5 {
			# tags with two arguments and parentheses
			append expression "([read_RPN_arguments 2])"
		}
		0x80 - 0x8B - 0x8C - 0x8D - 0x8E - 0x8F -
		0x90 - 0x91 - 0x92 -
		0xEB {
			set right [read_RPN_operand $tag_id right]
			set expression "[read_RPN_operand $tag_id left]$tag_name$right"
		}
		0x7F -
		0x81 - 0x82 - 0x83 - 0x84 - 0x85 - 0x86 - 0x87 -
		0x88 - 0x89 - 0x8A -
		0x93 - 0x94 {
			set expression "[read_RPN_operand $tag_id left]$tag_name[read_RPN_operand $tag_id right]"
		}
		0xB1 - 0xB4 - 0xB5 - 0xB6 - 0xB7 -
		0xB8 - 0xB9 - 0xBA - 0xBB - 0xBC - 0xBD - 0xBE - 0xBF -
		0xC0 - 0xC1 - 0xC2 - 0xC3 - 0xC4 - 0xC5 - 0xC6 - 0xC7 -
		0xC8 - 0xC9 - 0xCA - 0xCB - 0xCC -        0xCE - 0xCF -
		0xD0 - 0xD1 - 0xD2 - 0xD3 - 0xD4 -        0xD6 - 0xD7 -
		0xD8 - 0xDB -
		0xF1 -
		0xF9 {
			# tags with N arguments and parentheses
			append expression "([read_RPN_arguments])"
		}
		0xCD {
			set expression ""
			foreach suffix {° ' \"} {
				append expression [read_RPN_operand $tag_id]$suffix
				if {[hex_peek] == 0xE5} {
					move -1
					break
				}
			}
		}
		0xD5 {
			# the subscript applies to the complete preceding expression
			set expression "[read_RPN_operand $tag_id]\[[read_RPN_arguments]\]"
		}
		0xD9 {
			if {[hex_peek] == 0xD9} {
				set expression "\["
				while {[hex_peek] != 0xE5} {
					move -1
					append expression "\[[read_RPN_arguments]\]"
				}
				move -1
				append expression "\]"
			} else {
				set expression "\{[read_RPN_arguments]\}"
			}
		}
		0xDA {
			set expression [read_RPN_expression]\([read_RPN_arguments]\)
		}
		0xE3 {
			set exTag [hex 1]
			move -2
			set expression [dictionary_lookup $68kRPN_ExTags $exTag Sys_$exTag]

			switch $exTag {
				0x01 {
					set expression "#[read_RPN_operand indirect]"
				}
				0x02 - 0x03 - 0x04 -
				0x11 - 0x12 - 0x13 -
				0x29 -
				0x33 - 0x34 - 0x37 - 0x39 -
				0x46 - 0x47 - 0x48 - 0x49 - 0x4A - 0x4B - 0x4D - 0x4E -
				0x51 - 0x52 - 0x53 - 0x54 - 0x59 - 0x5A {
					append expression "([read_RPN_arguments])"
				}
				0x05 {
					set unit [read_RPN_operand unit right]
					set expression "[read_RPN_operand unit left]$expression$unit"
				}
				0x06 - 0x07 - 0x08 - 0x09 - 0x0A - 0x0B - 0x0C -
				0x2A -
				0x3B -
				0x4C - 0x4F -
				0x50 - 0x55 - 0x56 - 0x58 - 0x5B - 0x5C - 0x5D {
					append expression "([read_RPN_arguments 1])"
				}
				0x0D - 0x0E - 0x0F - 0x10 -
				0x27 - 0x28 -
				0x30 - 0x31 - 0x32 - 0x36 - 0x38 - 0x3A -
				0x57 {
					append expression "([read_RPN_arguments 2])"
				}
				0x14 {
					set expression [read_RPN_operand concat right]
					set expression "[read_RPN_operand concat left]\&$expression"
				}
				0x15 - 0x16 - 0x5F - 0x60 - 0x61 {
					set expression "[read_RPN_operand convert]$expression"
				}
				0x17 - 0x18 - 0x19 - 0x1A {
					set expression "[read_RPN_operand vector]$expression"
				}
				0x26 {
					set angle [read_RPN_expression]
					set expression "([read_RPN_expression] ∠ $angle)"
				}
				0x2B - 0x2C {
					set numeric_tag [hex_peek]
					if {$numeric_tag == 0x23} {
						# floats are printed in decimal even under radix tags
						set expression [read_RPN_expression]
					} else {
						# save the magnitude widths before consuming their bytes
						set widths [list [hex_peek -1]]
						if {$numeric_tag in {0x21 0x22}} {
							lappend widths [hex_peek [expr {-2-[lindex $widths 0]}]]
						}
						set value [read_RPN_expression]
						set sign ""
						# keep a stored negative-zero sign instead of testing its value
						if {[string index $value 0] eq "⁻"} {
							set sign ⁻
							set value [string range $value 1 end]
						}
						# one radix prefix applies to both stored fraction components
						set values [split $value /]
						set radix [expr {$exTag == 0x2B ? 2 : 16}]
						set parts {}
						set index 0
						foreach value $values {
							lappend parts [format_RPN_integer $value [lindex $widths $index] $radix]
							incr index
						}
						set expression $sign$expression[join $parts /]
					}
				}
				0x2D - 0x2E - 0x2F {
					set expression "[read_RPN_operand radix]$expression"
				}
				0x35 {
					append expression "([read_RPN_arguments 2 \;])"
				}
				0x5E {
					set expression "[read_RPN_operand grad]$expression"
				}
				0x62 {
					set base [read_RPN_expression]
					set expression "[read_RPN_operand logbase]$expression\($base\)"
				}
			}
		}
		0xE4 {
			set iTag [hex 1]
			move -2
			set expression [dictionary_lookup $68kRPN_ITags $iTag ITag_$iTag]

			switch $iTag {
				0x07 - 0x0E - 0x11 - 0x15 - 0x16 {
					# skip compiled branch data
					move -2
				}
				0x2D - 0x2E - 0x2F -
				0x30 - 0x31 - 0x32 - 0x33 - 0x34 - 0x35 - 0x36 - 0x37 -
				0x38 - 0x3A - 0x3C - 0x3D -
				0x91 - 0x97 - 0x9E {
					append expression " [read_RPN_arguments 1]"
				}
				0x39 - 0x3B {
					append expression " [read_RPN_arguments 1] Then"
				}
				0x3E - 0x3F -
				0x40 - 0x41 - 0x42 - 0x43 - 0x44 - 0x45 - 0x46 - 0x47 -
				0x48 - 0x49 - 0x4A {
					append expression " [read_RPN_arguments 2]"
				}
				0x4B - 0x4C - 0x4D - 0x4E - 0x4F -
				0x50 {
					append expression " [read_RPN_arguments 3]"
				}
				0x51 - 0x52 - 0x53 - 0x54 - 0x55 - 0x56 - 0x57 -
				0x58 - 0x59 - 0x5A - 0x5B - 0x5C - 0x5D - 0x5E - 0x5F -
				0x60 - 0x61 - 0x62 - 0x63 - 0x64 - 0x65 - 0x66 - 0x67 -
				0x68 - 0x69 - 0x6A - 0x6B - 0x6C - 0x6D - 0x6E - 0x6F -
				0x70 - 0x71 - 0x72 - 0x73 - 0x74 - 0x75 - 0x76 - 0x77 -
				0x78 - 0x79 - 0x7A - 0x7B - 0x7C - 0x7D - 0x7E - 0x7F -
				0x80 - 0x81 - 0x82 - 0x83 - 0x84 - 0x85 -
				0x8B - 0x8C - 0x8D - 0x8E - 0x8F -
				0x90 - 0x93 - 0x94 - 0x99 - 0x9C - 0x9D - 0x9F -
				0xA0 {
					append expression " [read_RPN_arguments]"
				}
				0x86 {
					append expression " [read_RPN_arguments 2 =]"
				}
			}
		}
		0xE6 {
			set indent [uint8]
			move -2
			set expression "[string repeat " " $indent]©[String_68]"
		}
		0xE7 - 0xE8 {
			set indent [uint8]
			move -2
			set expression "$tag_name[string repeat " " $indent]"
		}
		0xF0 {
			set expression [read_RPN_expression]
		}
		0xF2 {
			set primes '
			while {[hex 1] == 0xF2} {
				append primes '
				move -2
			}
			# function derivatives wrap a USERFUNC_TAG, not a raw name
			move -2
			set expression "[read_RPN_expression]$primes\([read_RPN_arguments]\)"
		}
	}
	# entry partial: $expression
	return $expression
}
