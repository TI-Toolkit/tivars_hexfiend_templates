# TI Graphing Calculator–Related Hex Fiend Template[s]
https://github.com/TI-Toolkit/tivars_hexfiend_templates  
Version 2.0  
Template set by LogicalJoe

These binary templates are designed for TI-Z80 and TI-68k calculators:  
Roughly, extensions matching `/\.(4[23]|73|8[23569cepxy]|9[2x]|v2)[a-z]$/i` are supported.

`TI.tcl` is the main template. Supporting parsers are loaded as needed.
`TI ROM checksums.tcl` contains algorithms to verify integrity of ROM dumps.  
`BAZIC/` contains TI-BASIC detokenizers, the 68k RPN decoder, and community assembly header parsers.

## Installation

Requires Hex Fiend 2.17 or above.  
Hex Fiend is avaliable [here](https://github.com/HexFiend/HexFiend).

1. Open Hex Fiend's Binary Template browser (Views>Binary Templates).
2. Select "Open Templates Folder" from the `Template` dropdown.
3. Copy this folder or clone this git repository into the directory that is opened.
4. Select `TI` from Hex Fiend's template list if it is not automatically selected when a compatible file is loaded.

## Optional headers

`ReadAppVar.tcl`, `BAZIC/Assembly83.tcl`, and `BAZIC/Assembly85.tcl` are
optional payload decoders but are included by default. Without them, AppVar data
and community assembly and shell headers remain raw.

## General Log

January 8, 2023 - First private release  
August 26, 2023 - First public release  
June 16, 2023 - Version 2.0  
May 11, 2025 - Full 68k support  
December 5, 2026 - 68k RPN parser 3.0
December 20, 2026 - CBL file support
