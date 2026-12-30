*! version 1.2.0  31dec2026  I I Bolotov
* CERTIFICATION FILE for cconv 1.2.0
* (reference values: the shared examples of the READMEs of pyconvertu 1.3.0     
* for Python, rconvertu 1.3.0, ConvertU.jl 1.1.0, and mconvertu 1.2.0)          
* Unicode checks also compare the custom rules with pyconvertu if available.
version 15
clear all
set more off

* _cert_check: convert text into each field and compare it with ref             
program define _cert_check
	args opt
	quietly levelsof field, local(fields)
	foreach s of local fields {
		preserve
		quietly keep if field == "`s'"
		quietly cconv text, to(`s') generate(out) `opt'
		assert out == ref
		restore
	}
end

* _cert_error: run a command that must fail, compare its return code and the    
* last line it prints with rc and msg, and check that the data are unchanged    
program define _cert_error
	gettoken rc 0 : 0
	gettoken msg 0 : 0
	tempfile log
	quietly datasignature
	local sig `r(datasignature)' `=_N' `=c(k)'
	local ls = c(linesize)
	set linesize 255
	quietly log using `"`log'"', text replace name(_cert)
	capture noisily `0'
	local r = _rc
	quietly log close _cert
	set linesize `ls'
	assert `r' == `rc'
	mata: _L = cat(st_local("log"))
	mata: _L = select(_L, _L :!= "")
	mata: st_local("last", _L[rows(_L)])
	assert `"`macval(last)'"' == `"`macval(msg)'"'
	quietly datasignature
	assert "`r(datasignature)' `=_N' `=c(k)'" == "`sig'"
end

* example 1: names and codes to ISO 3166-1 codes (isoN as three-digit text,     
* empty for Kosovo; an unknown name is returned unchanged)                      
clear
input str8 field strL text strL ref
"iso3"    "Czechia"   "CZE"
"iso3"    "Slovaquie" "SVK"
"iso3"    "DE"        "DEU"
"iso3"    "004"       "AFG"
"iso3"    "Kosovo"    "XKX"
"iso3"    "Atlantis"  "Atlantis"
"isoN"    "Czechia"   "203"
"isoN"    "Slovaquie" "703"
"isoN"    "DE"        "276"
"isoN"    "004"       "004"
"isoN"    "Kosovo"    ""
"isoN"    "Atlantis"  "Atlantis"
"name_en" "Czechia"   "Czechia"
"name_en" "Slovaquie" "Slovakia"
"name_en" "DE"        "Germany"
"name_en" "004"       "Afghanistan"
"name_en" "Kosovo"    "Kosovo*"
"name_en" "Atlantis"  "Atlantis"
end
_cert_check

* if and in are not allowed (r(101)): a subset is converted by converting       
* all the values and replacing the subset only, as in the help file             
capture cconv text in 1/2, to(iso3) generate(x)
assert _rc == 101
capture cconv text if field == "iso3", to(iso3) generate(x)
assert _rc == 101
quietly cconv text, to(iso3) generate(iso3)
generate strL subset = text
quietly replace subset = iso3 in 1/2
assert subset == cond(_n <= 2, ref, text)
drop iso3 subset

* example 2: names in seven languages as output and as input                    
clear
input str8 field strL text strL ref
"name_cs" "Germany"                  "Německo"
"name_cs" "Chine"                    "Čína"
"name_cs" "United States of America" "Spojené státy americké"
"name_ru" "Germany"                  "Германия"
"name_ru" "Chine"                    "Китай"
"name_ru" "United States of America" "Соединённые Штаты Америки"
"name_zh" "Germany"                  "德国"
"name_zh" "Chine"                    "中华人民共和国"
"name_zh" "United States of America" "美利坚合众国（美国）"
"iso3"    "Alemania"                 "DEU"
"iso3"    "Китай"                    "CHN"
"iso3"    "Japonsko"                 "JPN"
"iso3"    "法国"                     "FRA"
"iso3"    "مصر"                      "EGY"
"iso3"    "Deutschland"              "Deutschland"
end
_cert_check

* example 3: a decomposed accent with padding (e + U+0301, a tab), composed,    
* unaccented, and upper-case spellings, an unknown name, an empty string, and   
* a padded unknown name, which keeps its padding                                
clear
input str8 field strL text strL ref
"iso3" ""              "REU"
"iso3" "Côte d'Ivoire" "CIV"
"iso3" "Cote d'Ivoire" "CIV"
"iso3" "CÔTE D'IVOIRE" "CIV"
"iso3" "Atlantis"      "Atlantis"
"iso3" ""              ""
"iso3" " Atlantis "    " Atlantis "
end
quietly replace text = "  Re" + uchar(769) + "union" + char(9) in 1
assert ustrlen(text[1]) == 11 & text[1] != ustrnormalize(text[1], "nfc")
_cert_check

* example 4: metadata and records (250 records in the order of the file and     
* one empty isoN) and the complete record of Afghanistan                        
clear
quietly cconv __info
quietly cconv __classification, to(iso3) generate(iso3)
assert _N == 250
isid iso3
local names name_en name_fr name_es name_ru name_cs name_ar name_zh
foreach s in iso2 isoN `names' {
	quietly cconv iso3, to(`s') generate(`s')
}
quietly count if isoN == ""
assert r(N) == 1
assert isoN == "" if iso3 == "XKX"
preserve
quietly keep if iso3 == "AFG"
assert iso2 == "AF" & isoN == "004" & name_en == "Afghanistan"
assert name_fr == "Afghanistan (l')" & name_cs == "Afghánistán"
assert name_ru == "Афганистан" & name_zh == "阿富汗"
assert name_es == "Afganistán" & name_ar == "أفغانستان"
restore

* the bundled classification: every code and every name in the seven            
* languages (English, French, Spanish, Russian, Czech, Arabic, and Chinese)     
* gives its own record, also decomposed (NFD) and padded                        
foreach s in iso2 iso3 isoN `names' {
	quietly generate strL in_d = ustrnormalize(`s', "nfd")
	quietly generate strL in_p = uchar(160) + `s' + char(9)
	foreach f in `s' in_d in_p {
		quietly cconv `f', to(iso3) generate(out)
		assert out == iso3 if `s' != ""
		drop out
	}
	drop in_d in_p
}
* the look-aheads of the patterns keep rivers, cities, lakes, and gulfs from    
* matching, and a name in another language is returned unchanged                
clear
input str8 field strL text strL ref
"iso3" "Niger River"    "Niger River"
"iso3" "Mexico City"    "Mexico City"
"iso3" "Lake Chad"      "Lake Chad"
"iso3" "Gulf of Mexico" "Gulf of Mexico"
"iso3" "Río Uruguay"    "Río Uruguay"
"iso3" "Niger"          "NER"
"iso3" "Mexico"         "MEX"
"iso3" "Deutschland"    "Deutschland"
end
_cert_check

* the five ancillary classifications beside the bundled one, read with          
* from(): the number of records, and every code and every name in the seven     
* languages gives its own record (the numeric code 532 of the withdrawn ANG     
* gives its successor, XCG)                                                     
foreach a in "iso0639-2_all 487 iso2" "iso4217-2026_all 182 isoN"            ///
	"isogroups-eu_ea 28 iso2 isoN" "isogroups-imf_weo 196 iso2 isoN"         ///
	"isogroups-un_m49 251 iso2 isoN" {
	gettoken file a : a
	gettoken n codes : a
	quietly findfile `file'.json
	local from `"`r(fn)'"'
	clear
	quietly cconv __classification, to(iso3) from(`"`from'"')                ///
		generate(iso3)
	assert _N == `n'
	isid iso3
	foreach s in `codes' `names' {
		quietly cconv iso3, to(`s') from(`"`from'"') generate(`s')
	}
	foreach s in iso3 `codes' `names' {
		quietly cconv `s', to(iso3) from(`"`from'"') generate(out)
		assert out == iso3 if `s' != "" & !("`s'" == "isoN" & iso3 == "ANG")
		assert out == "XCG" if "`s'" == "isoN" & iso3 == "ANG"
		drop out
	}
}

* example 5: panel dimensions (ISO 3166-1 alpha-3 codes for 2000-2020)          
clear
quietly cconv __classification, to(iso3) generate(iso3)
quietly expand `=(2020 - 2000) + 1'
by iso3, sort: generate year = 2000 + (_n - 1)
assert _N == 250 * 21
isid iso3 year

* example 6: a classification of your own, as pyconvertu __dump, to() writes    
* it (records, metadata, and sources sorted; the bytes of json.dump(...,        
* indent=2)), compared with pyconvertu __dump if it is installed, and read      
* with from()                                                                   
clear
input strL line
"["
"  {"
`"    "regex": "^(.*afgh.*|\\s*AFG?\\s*)$","'
`"    "iso3": "AFG","'
`"    "region": "Asia""'
"  },"
"  {"
`"    "regex": "^(.*czech.*|\\s*CZE?\\s*)$","'
`"    "iso3": "CZE","'
`"    "region": "Europe""'
"  },"
"  {"
`"    "metadata": {"'
`"      "iso3": "ISO 3166-1 alpha-3 code","'
`"      "region": "Continent""'
"    }"
"  },"
"  {"
`"    "sources": ["'
`"      "[https://unstats.un.org/unsd/methodology/m49/](UN M49)""'
"    ]"
"  }"
"]"
end
tempfile regions dumped
mata: st_strscalar("json", invtokens(st_sdata(., "line")', char(10)))
mata: fh = fopen(st_local("regions"), "w")
mata: fwrite(fh, st_strscalar("json"))
mata: fclose(fh)
assert fileread("`regions'") == scalar(json)
clear
input strL(v1 v2 v3)
"Data"                       ""                         ""
"regex"                      "iso3"                     "region"
"^(.*czech.*|\s*CZE?\s*)$"   "CZE"                      "Europe"
"^(.*afgh.*|\s*AFG?\s*)$"    "AFG"                      "Asia"
"Metadata"                   ""                         ""
"iso3"                       "ISO 3166-1 alpha-3 code"  ""
"region"                     "Continent"                ""
"Sources"                    ""                         ""
"UN M49"  "https://unstats.un.org/unsd/methodology/m49/"  ""
end
capture which pyconvertu
local py = _rc == 0
if ! `py' {
	di as txt "note: pyconvertu not installed, it is not compared"
}
else {
	quietly pyconvertu __dump, to(`dumped')
	assert fileread("`dumped'") == scalar(json)
}
clear
input str8 field strL text strL ref
"region" "Czechia"        "Europe"
"region" "AF"             "Asia"
"region" "Atlantis"       "Atlantis"
"iso3"   "Czech Republic" "CZE"
"iso3"   " cz "           "CZE"
end
_cert_check from(`regions')
clear
quietly cconv __classification, to(iso3) generate(iso3) from(`regions')
assert iso3[1] == "AFG" & iso3[2] == "CZE" & _N == 2
quietly cconv __classification, to(regex) generate(regex) from(`regions')
assert regex[1] == "^(.*afgh.*|\s*AFG?\s*)$"

* values: the JSON escapes are decoded (backslash-u escapes with a surrogate    
* pair too), a null value returns the value itself, and true and numbers are    
* returned as their JSON text; a pattern that ICU cannot compile and a record   
* without the field to() are skipped, so g reaches the record of GI             
local b = char(92)
tempfile esc
file open fh using `"`esc'"', write text replace
file write fh `"[{"regex": "^a$", "x": "q`b'"t`b'`b'"},"' _n
file write fh `"{"regex": "^b$", "x": "`b'/`b'b`b'f`b'n`b'r`b't"},"' _n
file write fh `"{"regex": "^c$", "x": "`b'u00e9`b'ud83d`b'ude00"},"' _n
file write fh `"{"regex": "^d$", "x": null},"' _n
file write fh `"{"regex": "^e$", "x": true},"' _n
file write fh `"{"regex": "^f$", "x": -1.5e3},"' _n
file write fh `"{"regex": "(", "x": "invalid pattern"},"' _n
file write fh `"{"regex": "^(g|h)$", "y": "no field x"},"' _n
file write fh `"{"regex": "^(g|i)$", "x": "GI"},"' _n
file write fh `"{"metadata": {"x": "x"}}, {"sources": ["[u](s)"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"x" "a" ""
"x" "b" ""
"x" "c" ""
"x" "d" "d"
"x" "e" "true"
"x" "f" "-1.5e3"
"x" "g" "GI"
"x" "h" "h"
"x" "z" "z"
end
quietly replace ref = `"q"t"' + char(92) in 1
scalar ctl = "/" + char(8) + char(12) + char(10) + char(13) + char(9)
quietly replace ref = scalar(ctl) in 2
quietly replace ref = uchar(233) + uchar(128512) in 3
_cert_check from(`esc')
quietly cconv text, to(y) generate(y) from(`esc')
assert y == cond(text == "g" | text == "h", "no field x", text)
if `py' {
	quietly cconv text, to(x) generate(cc) from(`esc')
	quietly pyconvertu text, to(x) generate(py) from(`esc')
	assert cc == py
}
clear
quietly cconv __classification, to(x) generate(x) from(`esc')
assert _N == 7 & x[4] == "true" & x[5] == "-1.5e3" & x[7] == "GI"
assert x[6] == "invalid pattern" & x[3] == uchar(233) + uchar(128512)

* Dotted and dotless i: skipping an earlier rule can give the wrong country.
clear
input str8 field strL text strL ref
"iso3" "İT"                          "ITA"
"iso3" "ındia"                       "IND"
"iso3" "Guinea-Bİssau"               "GNB"
"iso3" "Guinea-Bıssau"               "GNB"
"iso3" "Vİerges des États-Unis (les Îles)" "VIR"
"iso3" "Vıerges des États-Unis (les Îles)" "VIR"
"iso3" "Djibouti"                    "DJI"
"iso3" "India"                       "IND"
end
quietly replace text = text + uchar(775) in 7
quietly replace text = "i" + uchar(775) + text in 8
_cert_check

* The exact initial is tested before the general rule. NFC composes
* I + U+0307 but leaves i + U+0307 as two characters.
tempfile cities
file open fh using `"`cities'"', write text replace
file write fh `"[{"regex":"^(?-i:İ)stanbul$","x":"dotted"},"' _n
file write fh `"{"regex":"^[^i]stanbul$","x":"other"},"' _n
file write fh `"{"regex":"^[H-J]stanbul$","x":"city"},"' _n
file write fh `"{"regex":"^(i) `b'`b'1$","x":"repeat"},"' _n
file write fh `"{"regex":"^i`b'`b'b`b'`b'W$","x":"mark"},"' _n
file write fh `"{"metadata":{"x":"label"}},{"sources":["test"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"x" "İstanbul" "dotted"
"x" "Istanbul" "city"
"x" "istanbul" "city"
"x" "ıstanbul" "city"
"x" "Xstanbul" "other"
"x" "İ i"      "repeat"
"x" "I ı"      "I ı"
"x" "i"        "mark"
"x" "I"        "dotted"
"x" "i"        ""
end
quietly replace text = text + uchar(775) in 8/10
quietly replace text = text + "stanbul" in 9/10
quietly replace ref = text in 10
_cert_check from(`cities')
if `py' {
	quietly pyconvertu text, to(x) generate(py) from(`cities')
	assert py == ref
}

* A parenthesis in a verbose comment does not close the exact group.
* I must keep the same winning rule alone and beside a dotted I.
tempfile verbose
clear
input str8 field strL text strL ref
"x" "I" "SECOND"
"x" "İ" "SECOND"
"x" "i" "FIRST"
"x" "ı" "SECOND"
end
foreach note in "#)(" "# [ (?i:" "# )" {
	file open fh using `"`verbose'"', write text replace
	file write fh `"[{"regex":"(?x)^(?-i:`note'`b'ni)$","x":"FIRST"},"' _n
	file write fh `"{"regex":"(?s).*","x":"SECOND"},"' _n
	file write fh `"{"metadata":{"x":"label"}},{"sources":["test"]}]"' _n
	file close fh
	preserve
	_cert_check from(`verbose')
	generate byte k = _n
	gsort -k
	_cert_check from(`verbose')
	keep if text == "I"
	_cert_check from(`verbose')
	restore
}

* replace promotes the storage type and never truncates: str1 to str12, and
* str12 to strL for a value longer than 2045 bytes                              
tempfile long
file open fh using `"`long'"', write text replace
file write fh `"[{"regex": "^a$", "x": "`=3000 * "L"'"},"' _n
file write fh `"{"regex": "^b$", "x": "Bbbbbbbbbbbb"}]"' _n
file close fh
clear
input str1 text
"b"
"c"
end
quietly cconv text, to(x) replace from(`long')
assert "`: type text'" == "str12" & text[1] == "Bbbbbbbbbbbb" & text[2] == "c"
quietly replace text = "a" in 2
quietly cconv text, to(x) replace from(`long')
assert "`: type text'" == "strL" & text[2] == 3000 * "L"

* printed JSON is complete and valid: __info, __dump, and __classification,     
* print end with their closing bracket or brace, and what they print is read    
* back, by pyconvertu too if it is installed (_cert_print writes the printed    
* lines to a file)                                                              
program define _cert_print
	gettoken file 0 : 0
	tempfile log
	local ls = c(linesize)
	set linesize 255
	quietly log using `"`log'"', text replace name(_cert)
	noisily `0'
	quietly log close _cert
	set linesize `ls'
	mata: _L = cat(st_local("log"))
	mata: _L = select(_L, _L :!= "")
	mata: _fh = fopen(st_local("file"), "w")
	mata: for (_i = 1; _i <= rows(_L); _i++) fput(_fh, _L[_i])
	mata: fclose(_fh)
end
tempfile p1 p2 p3 p4 p5 p6
_cert_print `p1' cconv __info
_cert_print `p2' cconv __dump
_cert_print `p3' cconv __classification, to(iso3) print
mata: _L = cat(st_local("p1"))
mata: assert(_L[1] == "[" & _L[2] == "  {" & _L[rows(_L)] == "]")
mata: _L = cat(st_local("p2"))
mata: assert(_L[1] == "[" & _L[2] == "  {" & _L[rows(_L)] == "]")
mata: _L = cat(st_local("p3"))
mata: assert(rows(_L) == 252 & _L[1] == "{" & _L[252] == "}")
mata: assert(_L[2] == `"  "iso3": "BES","')
* (the metadata of the currency classification are read back: a footnote of     
* the bundled one is longer than the line size of 255, and Stata wraps it)      
quietly findfile iso4217-2026_all.json
_cert_print `p6' cconv __info, from(`"`r(fn)'"')
_cert_print `p4' cconv __info, from(`p6')
assert fileread("`p4'") == fileread("`p6'")
_cert_print `p5' cconv __dump, from(`esc')
clear
quietly cconv __classification, to(x) generate(x) from(`p5')
assert _N == 7 & x[2] == scalar(ctl)
if `py' {
	quietly pyconvertu __classification, to(x) generate(py) from(`p5')
	assert _N == 7
}

* values that are not strings: a number, true, false, an object, and an array   
* are stored as their compact JSON text, with the numbers as written in the     
* file, as pyconvertu stores them (compared if it is installed), and null keeps 
* the value; of two equal keys, the last one counts                             
local other = `py'
tempfile json7
file open fh using `"`json7'"', write text replace
file write fh `"[{"regex": "^a$", "out": 1}, {"regex": "^b$", "out": 1.5},"' _n
file write fh `"{"regex": "^c$", "out": 1e-09},"' _n
file write fh `"{"regex": "^d$", "out": true},"' _n
file write fh `"{"regex": "^e$", "out": {"x": 1, "y": [1, "a"]}},"' _n
file write fh `"{"regex": "^f$", "out": [1, 2]},"' _n
file write fh `"{"regex": "^g$", "out": null},"' _n
file write fh `"{"regex": "^h$", "out": {}}, {"regex": "^i$", "out": []},"' _n
file write fh `"{"regex": "^j$", "out": {"q": "a", "q": [1.50, -0, 1E-9]}},"' _n
file write fh `"{"regex": "^k$", "out": "first", "out": {"last": false}},"' _n
file write fh `"{"metadata": {"out": "x"}}, {"sources": ["[u](s)"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"out" "a" "1"
"out" "b" "1.5"
"out" "c" "1e-09"
"out" "d" "true"
"out" "e" `"{"x":1,"y":[1,"a"]}"'
"out" "f" "[1,2]"
"out" "g" "g"
"out" "h" "{}"
"out" "i" "[]"
"out" "j" `"{"q":[1.50,-0,1E-9]}"'
"out" "k" `"{"last":false}"'
"out" "z" "z"
end
_cert_check from(`json7')
if `other' {
	quietly cconv text, to(out) generate(x1) from(`json7')
	quietly pyconvertu text, to(out) generate(x2) from(`json7')
	assert x1 == x2
}
clear
quietly cconv __classification, to(out) generate(out) from(`json7')
assert _N == 10 & out[1] == "1" & out[4] == "true" & out[6] == "[1,2]"
assert out[5] == `"{"x":1,"y":[1,"a"]}"' & out[7] == "{}"
assert out[8] == "[]" & out[10] == `"{"last":false}"'

* a file that is not valid UTF-8 (the raw byte E9 in a value) stops with        
* r(7102) and the message below, and the data are left unchanged                
tempfile latin
mata: fh = fopen(st_local("latin"), "w")
mata: fwrite(fh, `"[{"regex": "^a$", "out": ""' + char(233) + `""}]"')
mata: fclose(fh)
clear
input strL text
"a"
end
local msg `"Invalid JSON in `latin': not valid UTF-8"'
_cert_error 7102 `"`msg'"' cconv text, to(out) generate(x) from(`latin')
_cert_error 7102 `"`msg'"' cconv text, to(out) replace from(`latin')
_cert_error 7102 `"`msg'"' cconv text, to(out) print from(`latin')
_cert_error 7102 `"`msg'"' cconv __classification, to(out)      ///
	generate(x) from(`latin')
_cert_error 7102 `"`msg'"' cconv __info, from(`latin')

* NaN, Infinity, and -Infinity are not JSON: a file with one of them stops      
* with r(7102) and Invalid JSON in ...: invalid value at the place of the       
* token (pyconvertu, compared if it is installed: NaN is not valid JSON),       
* and the data are left unchanged                                               
clear
set obs 1
generate strL text = "a"
foreach t in NaN Infinity -Infinity {
	tempfile nan
	file open fh using `"`nan'"', write text replace
	file write fh `"[{"regex": "^a$", "v": `t', "x": "A"},"' _n
	file write fh `"{"metadata": {"x": "x"}}, {"sources": ["s"]}]"' _n
	file close fh
	local msg `"Invalid JSON in `nan': invalid value: line 1 column 24"'
	_cert_error 7102 `"`msg'"' cconv text, to(x) generate(y) from(`nan')
	_cert_error 7102 `"`msg'"' cconv text, to(x) replace from(`nan')
	_cert_error 7102 `"`msg'"' cconv text, to(x) print from(`nan')
	_cert_error 7102 `"`msg'"' cconv __classification, to(x)                 ///
		generate(y) from(`nan')
	_cert_error 7102 `"`msg'"' cconv __info, from(`nan')
	_cert_error 7102 `"`msg'"' cconv __dump, from(`nan')
	if `py' {
		local msg `"Invalid JSON in `nan': `t' is not valid JSON"'
		_cert_error 7102 `"`msg'"' pyconvertu text, to(x) generate(y)        ///
			from(`nan')
	}
}

* an empty string, the missing value of a string variable, is never matched     
* and stays empty, also where a pattern matches an empty string, while a        
* string of spaces is cleaned and matched: with generate(), print (one          
* value per line, the empty one an empty line), and replace, as by              
* pyconvertu (compared if it is installed)                                      
tempfile empty p6
file open fh using `"`empty'"', write text replace
file write fh `"[{"regex": "^$", "x": "FILLED"},"' _n
file write fh `"{"metadata": {"x": "x"}}, {"sources": ["s"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"x" ""   ""
"x" "  " "FILLED"
"x" "a"  "a"
end
assert missing(text) in 1
_cert_check from(`empty')
_cert_print `p6' cconv text, to(x) print from(`empty')
mata: assert(cat(st_local("p6")) == ("FILLED" \ "a"))
if `py' {
	quietly pyconvertu text, to(x) generate(py) from(`empty')
	assert py == ref
}
quietly cconv text, to(x) replace from(`empty')
assert text == ref

* the JSON escapes of keys are decoded like those of values, for every          
* lookup: a key regex, x, metadata, or sources spelled with escapes is          
* found, two keys that are equal when decoded are one key, with the last        
* value at the first place, and to(x\y) finds the key written "x\\y"            
local b = char(92)
tempfile esck p7 p8 p9
file open fh using `"`esck'"', write text replace
file write fh `"[{"`b'u0072egex": "^a$", "x": "A"},"' _n
file write fh `"{"regex": "^b$", "`b'u0078": "B"},"' _n
file write fh `"{"regex": "^c$", "x": "first", "y": 1, "`b'u0078": "last"},"' _n
file write fh `"{"regex": "^d$", "x`b'`b'y": "D"},"' _n
file write fh `"{"`b'u006detadata": {"x": "x"}}, {"source`b'u0073": ["s"]}]"' _n
file close fh
clear
input str8 field strL text strL ref
"x"   "a" "A"
"x"   "b" "B"
"x"   "c" "last"
"x"   "d" "d"
"x"   "z" "z"
"x\y" "c" "c"
"x\y" "d" "D"
end
_cert_check from(`esck')
if `py' {
	quietly pyconvertu text, to(x) generate(py) from(`esck')
	quietly cconv text, to(x) generate(cc) from(`esck')
	assert py == cc
}
clear
quietly cconv __classification, to(x) generate(x) from(`esck')
assert _N == 3 & x[1] == "A" & x[2] == "B" & x[3] == "last"
_cert_print `p7' cconv __dump, from(`esck')
mata: _L = cat(st_local("p7"))
mata: assert(rows(_L) == 19 & _L[12] == `"    "x": "last","')
mata: assert(_L[13] == `"    "y": 1"' & _L[17] == `"    "x\\y": "D""')
_cert_print `p8' cconv __info, from(`esck')
mata: _L = cat(st_local("p8"))
mata: assert(_L[3] == `"    "metadata": {"' & _L[8] == `"    "sources": ["')
_cert_print `p9' cconv __classification, to(x\y) print from(`esck')
mata: assert(cat(st_local("p9")) == ("{" \ `"  "x\\y": "D""' \ "}"))

* an escaped U+0000 keeps a key apart from every other key, as in pyconvertu    
* (compared if it is installed): x\u0000 is not x (RIGHT), re\u0000gex is not   
* regex (a is unchanged), and meta\u0000data does not make a record the         
* metadata (RIGHT); __dump prints such a key with its escape. In a value or a   
* pattern, the escape is dropped, as by pyconvertu: A\u0000B gives AB with      
* generate(), print, replace, and __classification, ^q\u0000$ matches q, and    
* __info prints l\u0000x as lx                                                  
tempfile nul1 nul2 nul3 nul4 p11 p12 p13
file open fh using `"`nul1'"', write text replace
file write fh `"[{"regex":"a","x":"RIGHT","x`b'u0000":"WRONG"},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
file open fh using `"`nul2'"', write text replace
file write fh `"[{"regex":"^z$","re`b'u0000gex":"a","x":"WRONG"},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
file open fh using `"`nul3'"', write text replace
file write fh `"[{"regex":"a","x":"RIGHT","meta`b'u0000data":"m"},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
file open fh using `"`nul4'"', write text replace
file write fh `"[{"regex":"a","x":"A`b'u0000B"},"' _n
file write fh `"{"regex":"^q`b'u0000$","x":"Q"},"' _n
file write fh `"{"metadata":{"x":"l`b'u0000x"}},{"sources":["s"]}]"' _n
file close fh
clear
set obs 1
generate strL text = "a"
local i 0
foreach f in `nul1' `nul2' `nul3' {
	local ++i
	quietly cconv text, to(x) generate(c`i') from(`f')
	if `py' quietly pyconvertu text, to(x) generate(p`i') from(`f')
}
assert c1 == "RIGHT" & c2 == "a" & c3 == "RIGHT"
if `py' assert p1 == c1 & p2 == c2 & p3 == c3
_cert_print `p11' cconv __dump, from(`nul1')
mata: _L = cat(st_local("p11"))
mata: assert(rows(_L) == 7 & _L[5] == `"    "x\u0000": "WRONG""')
clear
input strL text
"a"
"q"
end
quietly cconv text, to(x) generate(v) from(`nul4')
assert v == cond(text == "a", "AB", "Q")
_cert_print `p12' cconv text, to(x) print from(`nul4')
mata: assert(cat(st_local("p12")) == ("AB" \ "Q"))
generate strL r = text
quietly cconv r, to(x) replace from(`nul4')
assert r == v
_cert_print `p13' cconv __info, from(`nul4')
mata: _L = cat(st_local("p13"))
mata: assert(_L[4] == `"      "x": "lx""')
if `py' {
	quietly pyconvertu text, to(x) generate(pv) from(`nul4')
	assert pv == v
}
clear
quietly cconv __classification, to(x) generate(x) from(`nul4')
assert _N == 2 & x[1] == "AB" & x[2] == "Q"
if `py' {
	quietly pyconvertu __classification, to(x) generate(px) from(`nul4')
	assert px == x
}

* a value that is an object or an array is its compact JSON text, in which      
* U+0000 stays \u0000 and a key keeps its escape, as in pyconvertu (compared    
* if it is installed): generate(), print, and __classification (file order)     
tempfile nul5 p14 p15
file open fh using `"`nul5'"', write text replace
file write fh `"[{"regex":"a","x":{"k":"A`b'u0000B","l":["A`b'u0000B"]}},"' _n
file write fh `"{"regex":"b","x":{"k`b'u0000":"v","e":"A`b'`b'u0000B"}},"' _n
file write fh `"{"metadata":{"x":"x"}},{"sources":["s"]}]"' _n
file close fh
mata: _b = char(92)
mata: _j = `"{"k":"A"' + _b + `"u0000B","l":["A"' + _b + `"u0000B"]}"'
mata: _j = _j \ `"{"k"' + _b + `"u0000":"v","e":"A"' + _b + _b + `"u0000B"}"'
clear
input strL text
"a"
"b"
end
quietly cconv text, to(x) generate(v) from(`nul5')
mata: assert(st_sdata(., "v") == _j)
_cert_print `p14' cconv text, to(x) print from(`nul5')
mata: assert(cat(st_local("p14")) == _j)
if `py' {
	quietly pyconvertu text, to(x) generate(pv) from(`nul5')
	assert pv == v
}
clear
quietly cconv __classification, to(x) generate(x) from(`nul5')
mata: assert(st_sdata(., "x") == _j)
_cert_print `p15' cconv __classification, to(x) print from(`nul5')
mata: _s = `"  "x": "' :+ _j :+ ("," \ "")
mata: assert(cat(st_local("p15")) == ("{" \ _s \ "}"))
if `py' {
	quietly pyconvertu __classification, to(x) generate(px) from(`nul5')
	assert px == x
}

* print shows each value on one line, whatever it holds: an array with "",      
* a""b, "' and '" (an empty value or a missing one prints an empty line, left   
* out here); __classification prints each as one JSON pair; the values are      
* those of pyconvertu (compared if it is installed)                             
tempfile prf p16 p17
mata: _b = char(92); _d = char(34); _a = char(39)
mata: _v = `"[""' + _b + `"u0000",""]"' \ "a" + _d + _d + "b"
mata: _v = _v \ "p" + _d + _a + "q" + _a + _d + "r" \ ""
mata: _x = _v[1] \ _d :+ subinstr(_v[|2 \ 4|], _d, _b + _d) :+ _d
mata: _r = `"{"regex":"^"' :+ ("a" \ "b" \ "c" \ "d") :+ `"$","x":"' :+ _x
mata: _fh = fopen(st_local("prf"), "w"); fput(_fh, "[")
mata: for (_i = 1; _i <= 4; _i++) fput(_fh, _r[_i] + "},")
mata: fput(_fh, `"{"metadata":{"x":"x"}},{"sources":["s"]}]"'); fclose(_fh)
clear
input strL text
"a"
"b"
"c"
"d"
""
end
quietly cconv text, to(x) generate(v) from(`prf')
mata: assert(st_sdata(., "v") == (_v \ ""))
_cert_print `p16' cconv text, to(x) print from(`prf')
mata: assert(cat(st_local("p16")) == _v[|1 \ 3|])
if `py' {
	quietly pyconvertu text, to(x) generate(pv) from(`prf')
	assert pv == v
}
clear
quietly cconv __classification, to(x) generate(x) from(`prf')
mata: assert(st_sdata(., "x") == _v)
_cert_print `p17' cconv __classification, to(x) print from(`prf')
mata: _s = `"  "x": "' :+ _x :+ ("," \ "," \ "," \ "")
mata: assert(cat(st_local("p17")) == ("{" \ _s \ "}"))
if `py' {
	quietly pyconvertu __classification, to(x) generate(px) from(`prf')
	mata: assert(st_sdata(., "px") == sort(st_sdata(., "x"), 1))
}

* a file that exists but cannot be opened (here, mode 000; skipped where        
* chmod does not take the access away, e.g., for root) stops with r(7102)       
* and permission denied, and a missing file with its own message                
tempfile denied absent
file open fh using `"`denied'"', write text replace
file write fh `"[{"regex": "^a$", "x": "A"}]"' _n
file close fh
clear
set obs 1
generate strL text = "a"
if c(os) != "Windows" {
	quietly shell chmod 000 "`denied'"
	capture mata: fclose(fopen(st_local("denied"), "r"))
	if _rc {
		local msg `"Unable to read `denied': permission denied"'
		_cert_error 7102 `"`msg'"' cconv text, to(x) generate(y)             ///
			from(`denied')
		_cert_error 7102 `"`msg'"' cconv __info, from(`denied')
	}
	quietly shell chmod 644 "`denied'"
}
local msg `"Classification file not found: `absent'"'
_cert_error 7102 `"`msg'"' cconv text, to(x) generate(y) from(`absent')
_cert_error 7102 `"`msg'"' cconv __dump, from(`absent')

* printed JSON is valid only up to the line size: a value of 300 characters     
* printed by __dump is wrapped in a log (the continuation lines begin with      
* >), while the file itself keeps the value                                     
tempfile longv p10
file open fh using `"`longv'"', write text replace
file write fh `"[{"regex": "^a$", "x": "`=300 * "L"'"}]"' _n
file close fh
_cert_print `p10' cconv __dump, from(`longv')
mata: _L = cat(st_local("p10"))
mata: assert(rows(_L) > 5 & anyof(substr(_L, 1, 2), "> "))
clear
quietly cconv __classification, to(x) generate(x) from(`longv')
assert x == 300 * "L"

* a path with an apostrophe, a space, and a non-ASCII letter (O'Brien ž.json)   
* and a field with an apostrophe are read as they are; an integer beyond 2^53   
* and the other numbers are stored as written                                   
local dir = c(tmpdir)
local f `"`dir'/O'Brien ž.json"'
file open fh using `"`f'"', write text replace
file write fh `"[{"regex": "^a$", "out": "A", "bin": 9007199254740993,"' _n
file write fh `" "frac": 1.2345678901234567, "tiny": 1e-09,"' _n
file write fh `" "slash": "</script>", "dash-key": "1", "dashKey": "2"},"' _n
file write fh `" {"regex": "^b$", "out": "B", "extra": "kept"},"' _n
file write fh `" {"metadata": {"out": "classification"}},"' _n
file write fh `" {"sources": ["internal"]}]"' _n
file close fh
clear
input strL text
"a"
"b"
"z"
end
local i 0
foreach s in out bin frac tiny slash dash-key it's {
	local ++i
	quietly cconv text, to(`s') generate(v`i') from("`f'")
}
assert v1 == cond(text == "z", "z", upper(text)) & v7 == text
assert v2 == cond(text == "a", "9007199254740993", text)
assert v3 == cond(text == "a", "1.2345678901234567", text)
assert v4 == cond(text == "a", "1e-09", text)
assert v5 == cond(text == "a", "</script>", text)
assert v6 == cond(text == "a", "1", text)
quietly cconv __info, from("`f'")
quietly cconv __classification, to(extra) print from("`f'")
quietly cconv __dump, from("`f'")
erase "`f'"

* generate() takes one new variable: two names stop a conversion and            
* __classification with r(103) before the data are changed, and an error after  
* __classification added observations (here, no room for the new variable)      
* drops them                                                                    
clear
input str2 text
"AF"
end
local msg "too many variables specified"
_cert_error 103 "`msg'" cconv text, to(iso3) generate(z1 z2)
_cert_error 103 "`msg'" cconv text, to(iso3) generate(z1 z2) replace
_cert_error 103 "`msg'" cconv __classification, to(iso3) generate(z1 z2)
local k = c(maxvar) - c(k) - 1
mata: (void) st_addvar("byte", "v" :+ strofreal(1..`k'))
capture cconv __classification, to(iso3) generate(z)
assert _rc == 900 & _N == 1 & c(k) == c(maxvar) - 1
capture cconv text, to(iso3) generate(z)
assert _rc == 900 & _N == 1 & c(k) == c(maxvar) - 1
drop v1
capture cconv text, to(iso3) generate(z) replace
assert _rc == 900 & _N == 1 & c(k) == c(maxvar) - 2 & text == "AF"
assert "`: type text'" == "str2"

* repeated values, a value with other padding or case, and truncated or         
* lengthened names: the first matching record wins, an unmatched                
* value keeps its own padding, and each value gives the result it gives alone   
* (cconv converts each distinct value once); pyconvertu gives the same          
* results on every English name cut to 3 to 6 letters, also in lower case       
* and padded                                                                    
clear
input str8 field strL text strL ref
"iso3" "Atlantis"   "Atlantis"
"iso3" " Atlantis " " Atlantis "
"iso3" "Atlantis"   "Atlantis"
"iso3" "AF"         "AFG"
"iso3" " af"        "AFG"
"iso3" "Mozam"      "MOZ"
"iso3" "Turkme"     "TKM"
"iso3" "Tuvalux"    "TUV"
"iso3" "Mauritania, Islamic Republic of" "MRT"
"iso3" "Palau, Republic of" "PLW"
"iso3" "Nauru, Republic of" "NRU"
"iso3" "Equatorial Guinea, Republic of" "GNQ"
"iso3" "Liechtenstein, Principality of" "LIE"
"iso3" "Aruba, Kingdom of the Netherlands" "ABW"
"iso3" "Sub-Saharan Africa (excluding high income)" "Sub-Saharan Africa (excluding high income)"
"iso3" "Western Sahara" "ESH"
"iso3" "Západní Sahara" "ESH"
"iso3" "Litva" "LTU"
"iso3" "Austrálie" "AUS"
"iso3" "Utd. Kingdom" "GBR"
"iso3" "Guinea Bissau" "GNB"
"iso3" "Kingdom of the Netherlands" "NLD"
"iso3" "Saudi Arabia, Kingdom of" "SAU"
"iso3" "Litauen" "LTU"
"iso3" "Austràlia" "AUS"
"iso3" "Sahara Zachodnia" "ESH"
"iso3" "Ukingo wa Magharibi na Ukanda wa Gaza wa Palestina" "PSE"
"iso3" "Mozam"      "MOZ"
"iso3" "AF"         "AFG"
end
_cert_check
if `other' {
	clear
	quietly cconv __classification, to(name_en) generate(name)
	quietly expand 4
	bysort name: generate strL text = usubstr(name, 1, 2 + _n)
	quietly expand 2, generate(dup)
	quietly replace text = " " + lower(text) + char(9) if dup
	quietly cconv text, to(iso3) generate(x1)
	quietly pyconvertu text, to(iso3) generate(x2)
	assert x1 == x2
}

* errors (no to(), no output option, not a variable or a keyword, an unknown    
* option, a file that does not exist, invalid JSON, a JSON object, a numeric    
* variable, and an existing variable); a field that no record has is not an     
* error, and an error leaves the data unchanged: no new variable, no added      
* observations, and no partial replace                                          
clear
input strL text
"Czechia"
"Atlantis"
end
generate num = 1
tempfile none bad obj
file open fh using `"`bad'"', write text replace
file write fh `"[{"regex": "^a$", "iso3": "AAA""' _n
file close fh
file open fh using `"`obj'"', write text replace
file write fh `"{"regex": "^a$", "iso3": "AAA"}"' _n
file close fh
capture cconv text, generate(x)
assert _rc == 198
capture cconv text, to(iso3)
assert _rc == 198
capture cconv __classification, to(iso3)
assert _rc == 198
capture cconv nonexistent, to(iso3) print
assert _rc == 198
capture cconv text, to(iso3) print nonexistent
assert _rc == 198
capture cconv __info, nonexistent
assert _rc == 198
quietly cconv text, to(nofield) generate(x)
assert x == text
drop x
quietly datasignature
local sig `r(datasignature)'
foreach f in `none' `bad' `obj' {
	capture cconv text, to(iso3) print from(`f')
	assert _rc == 7102
	capture cconv text, to(iso3) generate(x) from(`f')
	assert _rc == 7102
	capture cconv text, to(iso3) replace from(`f')
	assert _rc == 7102
	capture cconv __classification, to(iso3) generate(x) from(`f')
	assert _rc == 7102
	capture cconv __info, from(`f')
	assert _rc == 7102
	capture cconv __dump, from(`f')
	assert _rc == 7102
	quietly datasignature
	assert "`r(datasignature)'" == "`sig'" & _N == 2
	capture confirm new variable x
	assert _rc == 0
}
capture cconv num, to(iso3) print
assert _rc == 109
capture cconv num, to(iso3) generate(x)
assert _rc == 109
capture cconv text, to(iso3) generate(num)
assert _rc == 110
di as res _n "cconv: all certification checks passed"
