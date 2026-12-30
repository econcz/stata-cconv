*! version 1.2.0  31dec2026  I I Bolotov
* libjson (SSC) must be there before the rest of this file is loaded            
cap which libjson.mlib
if _rc {
	di as err "installing {helpb libjson} (dependency)"
	ssc install libjson
	mata: mata mlib index
}

program def cconv
	version 15
	/*
		cconv converts a string variable into a classification with a JSON      
		mapping of regular expressions in Mata: the file, which must be UTF-8,  
		is checked and read with libjson (SSC), the JSON escapes of its         
		strings, keys included, are decoded, and the patterns are matched with  
		ustrregexm() (ICU, case-insensitive) on the NFC form of each value      
		without outer whitespace; each distinct value is cleaned and converted  
		once, record by record in the order of the file. The four forms of i
		match as in Python. The first matching record wins; a value that
		matches nothing, or whose field is null, is returned unchanged, as is   
		an empty string (the missing value of a string variable), which is      
		never matched; a value that is not a string is returned as its compact  
		JSON text, with numbers as written in the file; a record without the    
		field in to() or with a pattern ICU cannot compile is skipped. By       
		default, ISO 3166-1 codes and country names in English, French, Spanish,
		Russian, Czech, Arabic, or Chinese are converted into any of these codes
		or names. __classification returns the values of one field,             
		__info prints the metadata and sources, and __dump prints the records,  
		both as JSON, whose long lines Stata wraps in logs (pyconvertu __dump   
		writes a file). The options, among them one new variable in generate(), 
		are checked and the result is computed before the data are changed, so  
		after an error they are left unchanged. The file holds the records,     
		each with a key "regex", then "metadata" and "sources":                 
		[                                                                       
			{                                                                   
				"regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",     
				"iso3": "AFG",                  # classification A              
				"name_en": "Afghanistan"        # classification B, ...         
			},                                                                  
			...,                                                                
			{"metadata": {"iso3": "ISO 3166-1 alpha-3 code", ...}},             
			{"sources": ["[https://www.iso.org/obp/ui/#search](ISO 3166-1)"]}   
		]                                                                       

		Author: Ilya Bolotov, MBA, Ph.D.                                        
		Date: 20 August 2025                                                    
	*/
	syntax 																	///
	name(name=name) [, to(string) Generate(string) replace print			///
	from(string)]
	// import classification                                                    
	if trim(`"`from'"') == "" {
		qui findfile `"cconv_classification.json"'
		local from `"`r(fn)'"'
	}
	tempvar converted
	// convert the variable to classification                                   
	cap confirm variable `name'
	if ! _rc {
		unab name : `name'					// the full variable name
		/* check options for errors                                           */
		if trim(`"`to'"') == "" {			// check for missing options
			di as err "option to() required"
			exit 198
		}
		if trim(`"`replace'`generate'`print'"') == "" {
			di as err "must specify either generate, replace, or print option"
			exit 198
		}
		cap confirm string variable `name'
		if _rc {							// a numeric variable
			di as err "type mismatch"
			exit 109
		}
		if trim(`"`print'"') == "" & trim(`"`generate'"') != "" {
			confirm new variable `generate'
			if `: word count `generate'' > 1 {	// one new variable
				di as err "too many variables specified"
				exit 103
			}
		}
		/* ado + mata: step 1 converts, step 2 stores or prints the result    */
		_cconv_step1 `"`from'"' convert "`print'" `"`to'"' `name'
		if trim(`"`print'"') == "" {		// store the converted variable
			cap noi {
				qui g strL `converted' = ""
				mata: _cconv_step2("`converted'")
				if trim(`"`generate'"') != "" {	// generate a new variable
					qui g strL `generate' = `converted'
					qui compress `generate'
				}
				if trim(`"`replace'"')  != "" {	// replace the existing one
					replace `name' = `converted'
				}
			}
			if _rc {						// an error: no new variable
				local rc = _rc
				if trim(`"`generate'"') != "" cap drop `generate'
				exit `rc'
			}
		}
		else {								// print only
			mata: _cconv_step2()
		}
		exit 0
	}
	// save classification to a variable                                        
	if trim(`"`name'"') == "__classification" {
		/* check options for errors                                           */
		if trim(`"`to'"') == "" {
			di as err "option to() required"
			exit 198
		}
		if trim(`"`generate'`print'"') == "" {
			di as err "must specify either generate or print option"
			exit 198
		}
		if trim(`"`print'"') == "" {
			confirm new variable `generate'
			if `: word count `generate'' > 1 {	// one new variable
				di as err "too many variables specified"
				exit 103
			}
		}
		/* ado + mata: step 1 reads the values, step 2 stores or prints them  */
		_cconv_step1 `"`from'"' classification "`print'" `"`to'"'
		if trim(`"`print'"') == "" {		// store the classification
			local N = _N
			cap noi {
				qui g strL `converted' = ""
				mata: _cconv_step2("`converted'")
				qui g strL `generate' = `converted'
				qui compress `generate'
			}
			if _rc {						// an error: no added observations
				local rc = _rc
				cap drop `generate'
				if _N > `N' qui drop in `=`N' + 1'/l
				exit `rc'
			}
		}
		else {								// print only
			mata: _cconv_step2()
		}
		exit 0
	}
	// print metadata and sources                                               
	if trim(`"`name'"') == "__info" {
		_cconv_step1 `"`from'"' info "print"
		mata: _cconv_step2()
		exit 0
	}
	// print the records of the classification (no file is written)             
	if trim(`"`name'"') == "__dump" {
		_cconv_step1 `"`from'"' dump "print"
		mata: _cconv_step2()
		exit 0
	}
	// or display error                                                         
	di as err 																///
	"must specify either a variable, __classification, __info, or __dump"
	exit 198
end

program def _cconv_step1
	version 15
	/* step 1: read the file and compute the result, the data are unchanged   */
	args from mode print to varname
	local err
	cap mata: _cconv(`"`from'"', "`mode'", "`print'" != "", `"`to'"',		///
	                 "`varname'")
	if _rc | `"`err'"' != "" {			// the specific message, if known
		if `"`err'"' == "" {
			local err "JSON file does not contain valid entry/dictionary"
		}
		di as err `"`err'"'
		exit 7102
	}
end

* Mata code ***********                                                         
version 15

loc CC        class
loc JP        pointer(class libjson scalar)
loc PP        pointer
loc RC        real colvector
loc RR        real rowvector
loc RS        real scalar
loc S         scalar
loc SC        string colvector
loc SR        string rowvector
loc SS        string scalar
loc VV        void

mata:
mata set matastrict on

`SS' _cconv_where(`SS' msg, `RR' b, `RS' i)
{
    `RS' j, p, line, col

    // add the line and column (in characters) of byte i to a message
    p = i - 1
    while (p >= 1) {
        if (b[p] == 10) break
        p--
    }
    line = 1
    for (j = 1; j <= p; j++) line = line + (b[j] == 10)
    col  = 1
    for (j = p + 1; j < i; j++) col = col + (b[j] < 128 | b[j] >= 192)
    return(sprintf("%s: line %g column %g", msg, line, col))
}

`SS' _cconv_lex(`SS' text, `SS' err, `SS' top)
{
    `RR' b, o
    `RS' i, j, k, n, c, d
    `SS' stack, atom, num

    // check the JSON text and rewrite it for libjson, which keeps the escapes
    // of a string, ends a string at any quote after a backslash, and reads
    // null, true, false, and numbers as strings: an escaped backslash becomes
    // the backslash-u escape of U+005C, and an atom (or an empty object or
    // array inside the top-level value) becomes a string that begins with
    // char(1), which no valid string holds; err is the problem found, and top
    // the top-level value ("[" an array, "e" an empty array, "{" or "o" an
    // object, "s" a string, "a" an atom)
    num   = "^-?(0|[1-9][0-9]*)([.][0-9]+)?([eE][-+]?[0-9]+)?$"
    b     = ascii(text)
    n     = cols(b)
    o     = J(1, 4 * n + 8, .)
    k     = 0
    stack = ""
    err   = ""
    top   = ""
    i     = 1
    while (i <= n) {
        c = b[i]
        if (c == 32 | c == 9 | c == 10 | c == 13) {    /* whitespace         */
            k++
            o[k] = c
            i++
            continue
        }
        if (top != "" & stack == "") {
            err = _cconv_where("extra data", b, i)
            return("")
        }
        if (c == 34) {                                 /* a string           */
            if (top == "") top = "s"
            k++
            o[k] = 34
            j    = i + 1
            while (1) {
                if (j > n) {
                    err = _cconv_where("unterminated string", b, i)
                    return("")
                }
                d = b[j]
                if (d == 34) break
                if (d < 32) {
                    err = _cconv_where("invalid control character", b, j)
                    return("")
                }
                if (d != 92) {
                    k++
                    o[k] = d
                    j++
                    continue
                }
                d = j < n ? b[j + 1] : .
                if (d == 92) {                         /* U+005C             */
                    o[|k + 1 \ k + 6|] = (92, 117, 48, 48, 53, 99)
                    k = k + 6
                    j = j + 2
                }
                else if (d == 117) {                   /* four hex digits    */
                    if (j + 5 > n) d = .
                    else if (! _cconv_ishex(b[|j + 2 \ j + 5|])) d = .
                    if (d == .) {
                        err = _cconv_where("invalid \u escape", b, j)
                        return("")
                    }
                    o[|k + 1 \ k + 6|] = b[|j \ j + 5|]
                    k = k + 6
                    j = j + 6
                }
                else if (anyof((34, 47, 98, 102, 110, 114, 116), d)) {
                    o[|k + 1 \ k + 2|] = (92, d)
                    k = k + 2
                    j = j + 2
                }
                else {
                    err = _cconv_where("invalid escape", b, j)
                    return("")
                }
            }
            k++
            o[k] = 34
            i    = j + 1
            continue
        }
        if ((c >= 48 & c <= 57) | c == 45 | (c >= 65 & c <= 90) |       ///
            (c >= 97 & c <= 122)) {                    /* an atom            */
            j = i
            while (j <= n) {
                d = b[j]
                if (! ((d >= 48 & d <= 57) | d == 43 | d == 45 | d == 46 |  ///
                       (d >= 65 & d <= 90) | (d >= 97 & d <= 122))) break
                j++
            }
            atom = char(b[|i \ j - 1|])
            if (! anyof(("true", "false", "null"), atom) &                  ///
                ! ustrregexm(atom, num)) {
                err = _cconv_where("invalid value", b, i)
                return("")
            }
            if (top == "") top = "a"
            o[|k + 1 \ k + 2|] = (34, 1)
            o[|k + 3 \ k + 2 + j - i|] = b[|i \ j - 1|]
            k = k + 3 + j - i
            o[k] = 34
            i = j
            while (j <= n) {                           /* not a key          */
                if (! anyof((32, 9, 10, 13), b[j])) break
                j++
            }
            if (j <= n) {
                if (b[j] == 58) {
                    err = _cconv_where("a key must be a string", b, i)
                    return("")
                }
            }
            continue
        }
        if (c == 123 | c == 91) {                      /* { or [             */
            j = i + 1
            while (j <= n) {
                if (! anyof((32, 9, 10, 13), b[j])) break
                j++
            }
            if (j <= n) {
                if (b[j] == c + 2) {                   /* empty: {} or []    */
                    if (top == "") {
                        top = c == 91 ? "e" : "o"
                        o[|k + 1 \ k + 2|] = (c, c + 2)
                        k = k + 2
                    }
                    else {
                        o[|k + 1 \ k + 5|] = (34, 1, c, c + 2, 34)
                        k = k + 5
                    }
                    i = j + 1
                    continue
                }
            }
            if (top == "") top = char(c)
            stack = stack + char(c)
            k++
            o[k] = c
            i++
            continue
        }
        if (c == 125 | c == 93) {                      /* } or ]             */
            if (stack == "") d = .
            else d = ascii(substr(stack, strlen(stack), 1))
            if (d != c - 2) {
                err = _cconv_where("unexpected " + char(c), b, i)
                return("")
            }
            stack = substr(stack, 1, strlen(stack) - 1)
            k++
            o[k] = c
            i++
            continue
        }
        if ((c == 44 | c == 58) & stack != "") {       /* , or :             */
            k++
            o[k] = c
            i++
            continue
        }
        err = _cconv_where("unexpected character", b, i)
        return("")
    }
    if (stack != "") {
        err = _cconv_where("unexpected end of data", b, n + 1)
        return("")
    }
    if (top == "") {
        err = _cconv_where("expecting a value", b, n + 1)
        return("")
    }
    return(char(o[|1 \ k|]))
}

`RS' _cconv_ishex(`RR' h)
{
    // are all bytes hexadecimal digits
    return(all((h :>= 48 :& h :<= 57) :| (h :>= 65 :& h :<= 70) :|          ///
               (h :>= 97 :& h :<= 102)))
}

`JP' `S' _cconv_read(`SS' json_file)
{
    `CC' libjson `S' parser
    `JP' `S' json
    `RS' fh
    `SS' text, chunk, err, top

    // read and check the file; NULL after an error, whose message is left in
    // the local err of the caller
    if (! fileexists(json_file)) {
        st_local("err", "Classification file not found: " + json_file)
        return(NULL)
    }
    fh = _fopen(json_file, "r")
    if (fh < 0) {                                      /* -601: no access    */
        st_local("err", "Unable to read " + json_file + ": " +              ///
                 (fh == -601 ? "permission denied" : ferrortext(fh)))
        return(NULL)
    }
    text = ""
    while ((chunk = fread(fh, 65536)) != J(0, 0, "")) text = text + chunk
    fclose(fh)
    if (ustrinvalidcnt(text) > 0) {                    /* strict UTF-8       */
        st_local("err", "Invalid JSON in " + json_file + ": not valid UTF-8")
        return(NULL)
    }
    text = _cconv_lex(text, err, top)
    if (err != "") {
        st_local("err", "Invalid JSON in " + json_file + ": " + err)
        return(NULL)
    }
    if (top == "e") return(&parser)                    /* [], no records     */
    if (top != "[") {
        st_local("err", "Mapping JSON must be a list of objects")
        return(NULL)
    }
    st_local("err", "Invalid JSON in " + json_file + ": " +                 ///
             "a comma, colon, or value is missing or misplaced")
    json = parser.parse(text)                          /* libjson            */
    if (json == NULL) return(NULL)
    st_local("err", "")
    return(json)
}

`SS' _cconv_unescape(`SS' s, | `RS' key)
{
    `RS' i, u, w
    `SS' c, t, out

    // decode the JSON escapes of a string as libjson keeps them, with the
    // surrogate pairs of backslash-u escapes (a lone surrogate becomes
    // U+FFFD), and copy every other byte as it is: ustrunescape() reads the
    // UTF-8 bytes of non-ASCII text as Latin-1 and garbles them; U+0000 is
    // a binary zero in a key and in a string inside an object or an array
    // (key 1), so that "x\u0000" stays another key than "x" and the compact
    // JSON keeps its \u0000 (_cconv_quote()), and is dropped from a value,
    // as uchar(0) is empty
    if (args() < 2) key = 0
    t   = s
    out = ""
    while ((i = strpos(t, char(92))) > 0) {
        out = out + substr(t, 1, i - 1)
        c   = substr(t, i + 1, 1)
        t   = substr(t, i + 2, .)
        if      (c == "b") out = out + char(8)
        else if (c == "f") out = out + char(12)
        else if (c == "n") out = out + char(10)
        else if (c == "r") out = out + char(13)
        else if (c == "t") out = out + char(9)
        else if (c == "u") {                           /* four hex digits    */
            u = frombase(16, substr(t, 1, 4))
            t = substr(t, 5, .)
            if (u >= 55296 & u <= 56319 & substr(t, 1, 2) == char(92) + "u") {
                w = frombase(16, substr(t, 3, 4))
                if (w >= 56320 & w <= 57343) {         /* a surrogate pair   */
                    u = 65536 + (u - 55296) * 1024 + (w - 56320)
                    t = substr(t, 7, .)
                }
            }
            if (u >= 55296 & u <= 57343) u = 65533
            out = out + ((u == 0 & key) ? char(0) : uchar(u))
        }
        else out = out + c                             /* \\  \"  \/         */
    }
    return(out + t)
}

`SS' _cconv_text(`SS' raw, | `RS' key)
{
    // the text of a value as libjson reads it: an atom of _cconv_lex() as it
    // is written (null, true, false, a number, {}, or []), a string decoded
    // (key 1 keeps U+0000, see _cconv_unescape()); libjson returns an empty
    // string as its two quotes, since parseQuotedString() takes the range
    // s[k..k-1], which Mata counts down, and no other string is two quotes
    // (an inner quote stays escaped)
    if (args() < 2) key = 0
    if (substr(raw, 1, 1) == char(1)) return(substr(raw, 2, .))
    if (raw == char(34) + char(34))   return("")
    return(_cconv_unescape(raw, key))
}

`SR' _cconv_keys(`JP' `S' node, `SR' raw)
{
    `RS' i, j
    `SR' names, keys
    `SS' key

    // the keys of an object with their JSON escapes decoded, each once, at
    // its first place, as Python's json.load() reads them, and in raw each
    // key as libjson keeps it (undecoded) at its last place, whose value
    // counts: a key written with escapes, e.g., "\u0072egex", is "regex",
    // while "x\u0000" (a binary zero) is neither "x" nor "x\\u0000"
    names = node->listAttributeNames(0)
    keys  = J(1, 0, "")
    raw   = J(1, 0, "")
    for (i = 1; i <= cols(names); i++) {
        key = _cconv_text(names[i], 1)
        for (j = 1; j <= cols(keys); j++) if (keys[j] == key) break
        if (j > cols(keys)) {
            keys = keys, key
            raw  = raw,  names[i]
        }
        else raw[j] = names[i]                         /* the last place     */
    }
    return(keys)
}

`SS' _cconv_field(`JP' `S' element, `SS' key)
{
    `RS' j
    `SR' keys, raw
    `JP' `S' value

    // the value of a field (its key decoded) as libjson reads it, "" if the
    // field is missing; of two equal keys, the last one counts, as with
    // Python's json.load() (getAttributeScalar() alone skips an object or an
    // array), and an object or an array is an atom (char(1)) holding its
    // compact JSON
    keys = _cconv_keys(element, raw)
    for (j = 1; j <= cols(keys); j++) if (keys[j] == key) break
    if (j > cols(keys))       return("")
    value = element->getAttribute(raw[j])
    if (value == NULL)        return("")
    if (value->isAttribute()) return(element->getAttributeScalar(raw[j], ""))
    return(char(1) + _cconv_compact(value))
}

`SS' _cconv_compact(`JP' `S' node)
{
    `RS' i
    `SR' keys, raw
    `SS' out
    `JP' `S' value

    // a node as compact JSON, as json.dumps(..., separators=(",", ":"),
    // ensure_ascii=False) writes it, but with numbers as written in the
    // file, and each key of an object once, at its first place, with its
    // last value, as _cconv_lines() prints them; U+0000 in a string stays
    // \u0000, as in a key (key 1, see _cconv_json())
    out = ""
    if (node->isArray()) {
        for (i = 1; i <= node->arrayLength(); i++) {
            if (i > 1) out = out + ","
            out = out + _cconv_compact(node->getArrayValue(i))
        }
        return("[" + out + "]")
    }
    if (! node->isObject()) {                          /* a value            */
        return(_cconv_json(node->getAttributeScalar("", ""), 1))
    }
    keys  = _cconv_keys(node, raw)
    for (i = 1; i <= cols(keys); i++) {
        if (i > 1) out = out + ","
        out   = out + _cconv_quote(keys[i]) + ":"
        value = node->getAttribute(raw[i])
        if (value->isAttribute()) {                    /* a value            */
            out = out + _cconv_json(node->getAttributeScalar(raw[i], ""), 1)
        }
        else out = out + _cconv_compact(value)         /* an object or array */
    }
    return("{" + out + "}")
}

`SS' _cconv_quote(`SS' s)
{
    `RS' c
    `SS' t

    // a string as JSON, as json.dumps(..., ensure_ascii=False) writes it,
    // a binary zero (of a key or a string in compact JSON) as \u0000
    t = subinstr(s, char(92), char(92) + char(92))
    t = subinstr(t, char(34), char(92) + char(34))
    for (c = 0; c < 32; c++) {
        if (! strpos(t, char(c))) continue
        if      (c ==  8) t = subinstr(t, char(c), char(92) + "b")
        else if (c ==  9) t = subinstr(t, char(c), char(92) + "t")
        else if (c == 10) t = subinstr(t, char(c), char(92) + "n")
        else if (c == 12) t = subinstr(t, char(c), char(92) + "f")
        else if (c == 13) t = subinstr(t, char(c), char(92) + "r")
        else t = subinstr(t, char(c), char(92) + "u00" +                     ///
                          (c < 16 ? "0" : "") + inbase(16, c))
    }
    return(char(34) + t + char(34))
}

`SS' _cconv_json(`SS' raw, | `RS' key)
{
    // a value read by libjson as JSON: an atom as it is, a string quoted,
    // its U+0000 dropped, or kept as \u0000 with key 1 (_cconv_compact())
    if (args() < 2) key = 0
    if (substr(raw, 1, 1) == char(1)) return(substr(raw, 2, .))
    return(_cconv_quote(_cconv_text(raw, key)))
}

`SC' _cconv_list(`JP' colvector nodes, `SS' pad)
{
    `RS' i, n
    `SC' lines, sub

    // the lines of a JSON array of nodes, as json.dump(..., indent=2) writes
    // them; pad is the indentation of the array, not added to its first line
    n = rows(nodes)
    if (n == 0) return("[]")
    lines = "["
    for (i = 1; i <= n; i++) {
        sub    = _cconv_lines(nodes[i], pad + "  ")
        sub[1] = pad + "  " + sub[1]
        if (i < n) sub[rows(sub)] = sub[rows(sub)] + ","
        lines  = lines \ sub
    }
    return(lines \ (pad + "]"))
}

`SC' _cconv_lines(`JP' `S' node, `SS' pad)
{
    `RS' i, n
    `SR' keys, raw
    `SC' lines, sub
    `JP' `S' value
    `JP' colvector nodes

    // the lines of a node, as _cconv_list(): an array, an object (each key
    // once, at its first place, with its last value, as json.load() reads
    // it), or a value
    if (node->isArray()) {
        nodes = J(node->arrayLength(), 1, NULL)
        for (i = 1; i <= rows(nodes); i++) nodes[i] = node->getArrayValue(i)
        return(_cconv_list(nodes, pad))
    }
    if (! node->isObject()) {                          /* a value            */
        return(_cconv_json(node->getAttributeScalar("", "")))
    }
    keys  = _cconv_keys(node, raw)
    n     = cols(keys)
    lines = "{"
    for (i = 1; i <= n; i++) {
        value = node->getAttribute(raw[i])
        if (value->isAttribute()) {                    /* a value            */
            sub = _cconv_json(node->getAttributeScalar(raw[i], ""))
        }
        else sub = _cconv_lines(value, pad + "  ")     /* an object or array */
        sub[1] = pad + "  " + _cconv_quote(keys[i]) + ": " + sub[1]
        if (i < n) sub[rows(sub)] = sub[rows(sub)] + ","
        lines  = lines \ sub
    }
    return(lines \ (pad + "}"))
}

`VV' _cconv_result(`SC' res)
{
    `PP'(`SC') `S' p

    // keep the result of step 1 for step 2
    p = findexternal("_cconv_res")
    if (p == NULL) p = crexternal("_cconv_res")
    *p = res
}

`SS' _cconv_class(`SS' x, `RS' fold, `SS' word, `SS' other)
{
    `RS' i
    `RC' hit
    `SS' q, e

    // Keep an escaped backslash. ICU allows a set inside another set.
    q = ""
    for (i = 1; i <= strlen(x); i++) {
        e = substr(x, i, 1)
        if (e == char(92)) {
            e = substr(x, i++, 2)
            if      (e == "\w") e = word
            else if (e == "\W") e = other
        }
        q = q + e
    }
    if (! fold) return(q)
    // Let ICU read the range endpoints and the escapes. A class that
    // includes one i includes all four, or excludes all four if negated.
    hit = ustrregexm(("I" \ "i" \ "İ" \ "ı"), q, 1)
    if (min(hit) == max(hit)) return(q)
    if (substr(q, 1, 2) == "[^") return("(?:(?![Iiİı])" + q + ")")
    return("(?>[Iiİı]|" + q + ")")
}

`SS' _cconv_pattern(`SS' p, `RS' lower)
{
    `RS' fold, verbose, exact, ref
    `SS' token, word, other, edge, stack, s, q, x, a

    // Python's \w excludes combining marks, e.g., a dot left after NFC.
    // A word boundary has a word character on exactly one side.
    lower = 0
    if (ustrregexm("", p, 1) < 0) return(p)            /* invalid pattern    */
    word  = "[\p{L}\p{N}_]"
    other = "[^\p{L}\p{N}_]"
    edge  = "(?:(?<=" + word + ")(?!" + word + ")|(?<!" + word +            ///
            ")(?=" + word + "))"
    // Read a class, escape, group name, comment, or option as one token.
    // Translate literals only where the pattern ignores case.
    token = "(?s)^(.*?)(" +                                                ///
            "\[\^?\]?(?:\\.|\[:[^:]+:\]|[^\]\\])*\]|" +                 ///
            "\\(?:Q.*?(?:\\E|$)|[pPN]\{[^}]*\}|k<[^>]*>|" +              ///
            "u[0-9a-fA-F]{4}|U[0-9a-fA-F]{8}|x(?:\{[0-9a-fA-F]+\}|" +   ///
            "[0-9a-fA-F]{2})|.)|" +                                        ///
            "\(\?(?:#[^)]*\)|<\w+>|[a-zA-Z-]+[:)])|[()#Iiİı])"
    s = p
    q = stack = ""
    fold = 1
    ref = exact = verbose = 0
    while (ustrregexm(s, token) == 1) {
        q = q + ustrregexs(1)
        x = ustrregexs(2)
        s = substr(s, strlen(ustrregexs(0)) + 1, .)
        a = substr(x, 1, 1)
        // A verbose line comment may contain unbalanced groups or sets.
        // Skip it before reading another token, retaining the line break.
        if (x == "#" & verbose) {
            s = ustrregexrf(s, "(?s)^(?:\\.|[^\\\n])*", "")
            continue
        }
        if (a == "(") {
            if (substr(x, -1, 1) != ")") {
                stack = (fold ? "1" : "0") + (verbose ? "1" : "0") + stack
            }
            if (ustrregexm(x, "^\(\?[a-zA-Z-]+[:)]$")) {
                if (strpos(x, "x")) verbose = ! ustrregexm(x, "-.*x")
                if (strpos(x, "i")) {
                    fold = ! ustrregexm(x, "-.*i")
                    if (! fold) exact = 1
                }
            }
        }
        else if (x == ")") {
            if (stack == "") return(p)
            fold = substr(stack, 1, 1) == "1"
            verbose = substr(stack, 2, 1) == "1"
            stack = substr(stack, 3, .)
        }
        else if (x == "\w") x = word
        else if (x == "\W") x = other
        else if (x == "\b") x = edge
        else if (x == "\B") x = "(?!" + edge + ")"
        else if (a == "[" | ustrregexm(x, "^\\[uxUN]")) {
            x = _cconv_class(x, fold, word, other)
        }
        else if (fold & anyof(("I", "i", "İ", "ı"), x)) x = "[Iiİı]"
        else if (ustrregexm(x, "^\\[1-9k]")) ref = 1
        q = q + x
    }
    q = q + s
    if (ustrregexm("", q, 1) < 0) return(p)
    lower = ref & ! exact
    return(q)
}

`VV' _cconv(`SS' json_file, `SS' mode, `RS' print, | `SS' to, `SS' varname)
{
    `JP' `S' json, element
    `JP' colvector rec, meta
    `RS' i, j, n, lower
    `RC' nul, g, h, hit, todo, todo2, m
    `SR' names, rawkeys
    `SC' re, v, s, u, c, res, x
    `SS' raw, p

    // step 1: read the file and compute the result of mode (convert,
    // classification, info, or dump) for step 2; an error leaves its message
    // in the local err of the caller and the result empty
    _cconv_result(J(0, 1, ""))                         /* no earlier result  */
    json = _cconv_read(json_file)
    if (json == NULL) return
    rec  = J(0, 1, NULL)
    meta = J(0, 1, NULL)
    for (i = 1; i <= json->arrayLength(); i++) {
        element = json->getArrayValue(i)
        if (element == NULL) continue
        if (! element->isObject()) continue            /* not an object      */
        names = _cconv_keys(element, rawkeys)          /* keys decoded       */
        if (anyof(names, "metadata") | anyof(names, "sources")) {
            meta = meta \ element
        }
        else rec = rec \ element
    }

    // return metadata/sources or classification
    if (mode == "info" | mode == "dump") {
        n = rows(mode == "info" ? meta : rec)
        if (n == 0) {
            st_local("err", "JSON file does not contain valid entry/dictionary")
            return
        }
        _cconv_result(_cconv_list(mode == "info" ? meta : rec, ""))
        return
    }
    if (mode == "classification") {
        v = J(0, 1, "")
        for (i = 1; i <= rows(rec); i++) {
            raw = _cconv_field(rec[i], to)
            if (raw == "" | raw == char(1) + "null") continue  /* none, null */
            v   = v \ raw
        }
        if (! print) {
            res = J(rows(v), 1, "")
            for (i = 1; i <= rows(v); i++) res[i] = _cconv_text(v[i])
        }
        else if (rows(rec) == 0) {
            st_local("err", "JSON file does not contain valid entry/dictionary")
            return
        }
        else if (rows(v) == 0) res = "{}"
        else {
            res = J(rows(v), 1, "  " + _cconv_quote(to) + ": ")
            for (i = 1; i <= rows(v); i++) {
                res[i] = res[i] + _cconv_json(v[i]) + (i < rows(v) ? "," : "")
            }
            res = "{" \ res \ "}"
        }
        _cconv_result(res)
        return
    }

    // convert to classification: the records with a regex and the field
    // to(), in the order of the file, each tried once on the cleaned values
    // that no earlier record matched (a pattern that ICU cannot compile
    // returns -1 and matches nothing), so the first match wins as before
    re  = J(0, 1, "")
    v   = J(0, 1, "")
    nul = J(0, 1, .)
    for (i = 1; i <= rows(rec); i++) {
        raw = _cconv_field(rec[i], "regex")
        if (raw == "" | substr(raw, 1, 1) == char(1)) continue  /* no string */
        p   = _cconv_text(raw)
        if (p == "") continue                          /* "": no match       */
        raw = _cconv_field(rec[i], to)
        if (raw == "") continue                        /* no field to()      */
        re  = re  \ p
        v   = v   \ _cconv_text(raw)
        nul = nul \ (raw == char(1) + "null")
    }
    s   = st_sdata(., varname)
    res = s
    if (rows(s) == 0 | rows(re) == 0) {                /* nothing to match   */
        _cconv_result(res)
        return
    }
    u   = _cconv_uniq(s, g)                            /* distinct values    */
    c   = _cconv_uniq(_cconv_clean(u), h)              /* NFC, trimmed       */
    hit = J(rows(c), 1, 0)                             /* the record matched */
    todo = 1::rows(c)
    for (j = 1; j <= rows(re) & rows(todo) > 0; j++) {
        // The translation depends only on the rule, never on other rows.
        p = _cconv_pattern(re[j], lower)
        // A backreference compares lowercase characters in Python: İ
        // agrees with i, but ı matches only itself. Keep c for later rules.
        x = c[todo]
        if (lower) x = subinstr(x, "İ", "I")
        m = ustrregexm(x, p, 1) :== 1
        if (! any(m)) continue
        todo2 = select(todo, m)
        for (i = 1; i <= rows(todo2); i++) hit[todo2[i]] = j
        todo  = select(todo, ! m)
    }
    hit = hit[h[g]]                                    /* by observation     */
    for (i = 1; i <= rows(s); i++) {
        if (! hit[i] | s[i] == "") continue            /* unmatched, missing */
        if (! nul[hit[i]]) res[i] = v[hit[i]]          /* null: the value    */
    }
    _cconv_result(res)
}

`SC' _cconv_uniq(`SC' x, `RC' g)
{
    `RS' i, k
    `RC' o
    `SC' u

    // the distinct values of x, in g the place of each element of x among
    // them, so that each distinct value is cleaned and converted once
    g = J(rows(x), 1, .)
    u = J(rows(x), 1, "")
    o = order(x, 1)
    k = 0
    for (i = 1; i <= rows(x); i++) {
        if (k == 0) k = 1
        else if (x[o[i]] != u[k]) k++
        u[k]    = x[o[i]]
        g[o[i]] = k
    }
    return(k ? u[|1 \ k|] : J(0, 1, ""))
}

`VV' _cconv_step2(| `SS' varname)
{
    `RS' n
    `SC' res

    // step 2: print the result of step 1 as it is, or store it in varname,
    // with observations added if the result is longer than the data
    res = *findexternal("_cconv_res")
    rmexternal("_cconv_res")
    if (varname == "") {
        display(res, 1)
        return
    }
    n = rows(res)
    if (n > st_nobs()) st_addobs(n - st_nobs())
    if (n > 0) st_sstore((1, n), varname, res)
}

`SC' _cconv_clean(`SC' s)
{
    // match the values as Unicode NFC (e + U+0301 as U+00E9) without the
    // outer whitespace str.strip() removes in pyconvertu (\s and
    // U+001C-U+001F); a value itself is kept and returned if nothing matches
    return(ustrregexra(ustrnormalize(s, "nfc"),
                       "^[\s\x{1c}-\x{1f}]+|[\s\x{1c}-\x{1f}]+$", ""))
}
end
