{smcl}
{* *! version 1.2.0  31dec2026}{...}
{viewerjumpto "Syntax" "cconv##syntax"}{...}
{viewerjumpto "Description" "cconv##description"}{...}
{viewerjumpto "Classification" "cconv##classification"}{...}
{viewerjumpto "Options" "cconv##options"}{...}
{viewerjumpto "Remarks" "cconv##remarks"}{...}
{viewerjumpto "Examples" "cconv##examples"}{...}
{viewerjumpto "Stored results" "cconv##results"}{...}
{viewerjumpto "Warnings and troubleshooting" "cconv##warnings"}{...}
{viewerjumpto "Limitations" "cconv##limitations"}{...}
{viewerjumpto "What's new" "cconv##whatsnew"}{...}

{title:Title}
{phang}
{cmd:cconv} {hline 2} From/to classification converter: converts a string
variable into a classification with a JSON mapping of regular expressions, by
default ISO 3166-1 country codes and names in seven languages (Mata and
libjson)

{title:Requirements}

{phang}
{cmd:cconv} requires Stata 15 or later and the Mata class library
{helpb libjson} by Erik Lindsley, available from SSC; Python is not needed.
The two are separate packages. {cmd:cconv} itself is installed from SSC
(into the PLUS folder; see {helpb sysdir}):{p_end}

{phang}
{cmd:. ssc install cconv, replace}{p_end}

{phang}
The GitHub release, with the certification file and the five ancillary
classifications, is on
{browse "https://github.com/econcz/stata-cconv":GitHub}; copy its files into
a folder on the {helpb adopath}, e.g., the PERSONAL folder. {bf:libjson} is
installed with {cmd:ssc install libjson}; if {bf:libjson.mlib} is not found,
{cmd:cconv} displays {bf:installing libjson (dependency)} and runs that
command itself, which needs an internet connection once. The examples below
were run with the SSC version of {bf:libjson} distributed on 6 September
2014.{p_end}

{pstd}
For version 1.2.0 from conda, run
{cmd:conda install -c ilyabolotov stata-cconv}
in a terminal. Add the package directory to Stata's search path for
the current session (replace {it:prefix} with the environment path):
{p_end}

{phang}
{cmd:. adopath ++ "prefix/share/stata/ado"}{p_end}

{phang}
{cmd:. which cconv}{p_end}

{marker syntax}{...}
{title:Syntax}

{pstd}
Convert a string variable

{p 8 17 2}
{cmd:cconv} {varname}{cmd:,} {opt to(field)}
{c -(}{opth g:enerate(newvar)} | {opt replace} | {opt print}{c )-}
[{opt from(filename)}]

{pstd}
Return the values of one field of the classification

{p 8 17 2}
{cmd:cconv} {cmd:__classification,} {opt to(field)}
{c -(}{opth g:enerate(newvar)} | {opt print}{c )-}
[{opt from(filename)}]

{pstd}
Print the metadata and sources of the classification

{p 8 17 2}
{cmd:cconv} {cmd:__info} [{cmd:,} {opt from(filename)}]

{pstd}
Print the records of the classification

{p 8 17 2}
{cmd:cconv} {cmd:__dump} [{cmd:,} {opt from(filename)}]

{synoptset 22 tabbed}{...}
{synopthdr}
{synoptline}

{syntab:Classification}
{synopt :{opt to(field)}}Field of the classification to return, e.g.,
        {bf:iso3}. Required for a conversion and for
        {cmd:__classification}.{p_end}
{synopt :{opt from(filename)}}Classification JSON file (default
        {bf:cconv_classification.json}, the bundled ISO 3166-1
        classification).{p_end}

{syntab:Output}
{p2coldent :* {opth g:enerate(newvar)}}Store the result in a new string
        variable.{p_end}
{p2coldent :* {opt replace}}Replace {varname} with the converted
        values.{p_end}
{p2coldent :* {opt print}}Print the result and leave the data
        unchanged.{p_end}

{synoptline}
{p2colreset}{...}
{p 4 6 2}
* One of {opt generate()}, {opt replace}, or {opt print} is required for a
conversion, and {opt generate()} or {opt print} for {cmd:__classification}.
{opt print} takes precedence over the other two.{p_end}
{p 4 6 2}
{varname} must be a string variable ({cmd:str}{it:#} or {cmd:strL}). Any
other option is an error (r(198)), and so are {cmd:if} and {cmd:in}
(r(101)): a value converts in the same way in any subset, so convert all
observations and use the result where needed (Example 1).{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:cconv} converts a string variable into a target classification with a JSON
mapping of regular expressions: e.g., country names in English, French, Spanish,
Russian, Czech, Arabic, or Chinese and ISO 3166-1 alpha-2, alpha-3, or numeric
codes into any of these names or codes. It can also return the values of one
field of the classification ({cmd:__classification}) and print its metadata and
sources ({cmd:__info}) or its records ({cmd:__dump}). The file is checked and
read with {bf:libjson} and the matching is performed in Mata, so no Python is
needed; {helpb pyconvertu} is the Python-based alternative, which reads the same
files and also writes them.

{pstd}
Every value is matched in Unicode normalization form C (NFC) and without
leading or trailing whitespace; the first record whose regular expression
matches wins, and a value that matches nothing is returned unchanged, as is
an empty string, the missing value of a string variable, which is never
matched (see {help cconv##limitations:Limitations}).

{pstd}
{bf:In plain terms.} A classification is a list of records, each with a
regular expression ({bf:regex}) and the fields to convert into, e.g.,
{bf:iso3} or {bf:name_en}. {cmd:cconv} converts each value of {varname} in
four steps:

{p 8 11 2}
1. {bf:Clean copy.} The value is put into NFC ({cmd:ustrnormalize()}) and
stripped of leading and trailing whitespace: the characters Python's
{cmd:str.strip()} removes (U+0009{hline 1}U+000D, U+001C{hline 1}U+0020,
U+0085, U+00A0, U+1680, U+2000{hline 1}U+200A, U+2028, U+2029, U+202F,
U+205F, and U+3000). Decomposed accents ({bf:e} followed by U+0301) and
padding therefore give the same result as the composed, trimmed text.{p_end}
{p 8 11 2}
2. {bf:Patterns.} The file must be UTF-8. An object of the file with the key
{bf:metadata} or {bf:sources} holds the metadata or the sources; every other
object is a record. The JSON escapes of the strings, keys included, are
decoded, and every record with a non-empty {bf:regex} and the field
{opt to()} is matched with
{cmd:ustrregexm()} (ICU), case-insensitively and without a multiline flag,
so {bf:^} and {bf:$} anchor the whole value. As in Python, a literal
{bf:i} matches {bf:i}, {bf:I}, {bf:İ}, and {bf:ı}. Use {bf:(?-i:İ)} to
require the dotted capital. A word character ({bf:\w}) is a letter, a
number, or an underscore. A pattern that ICU cannot compile is skipped.{p_end}
{p 8 11 2}
3. {bf:First match wins.} The records are tried in the order of the file;
the value of the field {opt to()} of the first record whose pattern matches
is returned (the value itself if the field is {bf:null}). A match of zero
width, e.g., of {bf:(?=a)}, counts. Each record is tried on the distinct
clean values that no earlier record matched.{p_end}
{p 8 11 2}
4. {bf:Unmatched value.} A value that matches nothing is returned unchanged,
not normalized or trimmed; an empty string is not matched at all.{p_end}

{pstd}
Three properties matter most in practice:

{phang2}{c -} {bf:The order of the records matters.} The first matching record
wins, so a broad pattern placed early takes the values of the records after it.
In the bundled classification, every code and every name in the seven languages
matches exactly one record, also decomposed and padded.{p_end}
{phang2}{c -} {bf:Unmatched text passes through.} The result can mix
converted values and unconverted ones; compare it with the input or with the
values of the field ({cmd:__classification}) to find the values that were
not converted (Examples 3 and 7).{p_end}
{phang2}{c -} {bf:The patterns are Python {cmd:re} patterns} in every version:
{cmd:cconv} runs them with ICU, R and Julia with PCRE2 (rconvertu always sets
{cmd:perl = TRUE}), and MATLAB after a translation. A classification meant for
all versions should use the portable subset described in
{help cconv##classification:Classification}.{p_end}

{pstd}
When reading the results, look first at:

{phang2}{c -} {bf:unconverted inputs}, i.e., values that are not valid codes
of the target field: they matched no record, or a record whose value in the
target field is {bf:null} (Example 3); for an exact audit, convert into a
field that has a distinct, non-null value in every record, such as
{bf:iso3};{p_end}
{phang2}{c -} {bf:empty values}: the field is empty in the matched record
(the numeric code of Kosovo, Example 1).{p_end}

{marker classification}{...}
{title:Classification}

{pstd}
{bf:The bundled classification.} {bf:cconv_classification.json} is the
ISO 3166-1 list of countries and territories (250 records), the same file as
the default classification of {helpb pyconvertu} and of the Python, R,
Julia, and MATLAB versions:

{p2colset 9 21 23 2}{...}
{p2col :{bf:iso2}}alpha-2 code, e.g., {bf:AF}{p_end}
{p2col :{bf:iso3}}alpha-3 code, e.g., {bf:AFG}{p_end}
{p2col :{bf:isoN}}numeric code, three digits as text, e.g., {bf:004} (empty
for Kosovo){p_end}
{p2col :{bf:name_en}}English short name, e.g., {it:Afghanistan}{p_end}
{p2col :{bf:name_fr}}French short name, e.g., {it:Afghanistan (l')}{p_end}
{p2col :{bf:name_es}}Spanish short name, e.g., {it:Afganistán}{p_end}
{p2col :{bf:name_ru}}Russian short name, e.g., {it:Афганистан}{p_end}
{p2col :{bf:name_cs}}Czech short name, e.g., {it:Afghánistán}{p_end}
{p2col :{bf:name_ar}}Arabic short name, e.g., {it:أفغانستان}{p_end}
{p2col :{bf:name_zh}}Chinese short name, e.g., {it:阿富汗}{p_end}
{p2colreset}{...}

{pstd}
The regular expressions take the three codes and the names in all seven
languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese (with
common variants such as {it:Ivory Coast}, {it:Burma}, or {it:Holland}). Every
field is thus recognized as input and available as output; a name in another
language is returned unchanged unless a pattern takes its spelling. The metadata
describe the fields, and the four sources are printed by {cmd:__info} (Example
4).

{pstd}
{bf:Other classifications.} Five ancillary classifications in the same format
are shipped with every version and are read here with {opt from()}:
{bf:iso0639-2_all.json} (ISO 639 languages, 487 records),
{bf:iso4217-2026_all.json} (ISO 4217 currencies, 182, with {bf:N_minor} and
{bf:D_fund}), {bf:isogroups-un_m49.json} (regions of the United Nations M49
standard, 251), {bf:isogroups-imf_weo.json} (country groups of the International
Monetary Fund, 196), and {bf:isogroups-eu_ea.json} (European Union and euro
area, 28). Their codes and their names in the seven languages are recognized in
the same way, and {helpb findfile} gives the path of one. The currency file
keeps withdrawn codes for historical data, so a conversion through a numeric
code can end in another currency: {bf:ANG} gives {bf:532} ({bf:isoN}), the code
that ISO 4217 now assigns to {bf:XCG}, so {bf:532} gives {bf:XCG} ({bf:iso3}).

{pstd}
{bf:The classification format.} A classification is a JSON array of
records, each with a {bf:regex} and any other fields, followed by one
{bf:metadata} object (descriptions of the fields) and one {bf:sources}
array:

        [
          {c -(}
            "regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",
            "iso2": "AF",
            "iso3": "AFG",
            "isoN": "004",
            "name_en": "Afghanistan",
            "name_fr": "Afghanistan (l')"
          {c )-},
          {c -(}
            "metadata": {c -(}
              "iso3": "ISO 3166-1 alpha-3 code",
              "name_en": "English short name"
            {c )-}
          {c )-},
          {c -(}
            "sources": [
              "[https://www.iso.org/obp/ui/#search](ISO 3166-1)"
            ]
          {c )-}
        ]

{phang2}{c -} {bf:Records.} Only {bf:regex} has a meaning; the other fields
are the classifications to convert into. A record without the field
{opt to()} is skipped for that conversion. A record cannot have a key
{bf:metadata} or {bf:sources}: an object with one of them holds the metadata
or the sources. Elements of the array that are not objects are
ignored.{p_end}
{phang2}{c -} {bf:Metadata and sources.} One of each; {cmd:__info} prints
them as JSON. {cmd:cconv} checks that the file is valid JSON and an array
but does not validate the structure further; the Python, R, Julia, and
MATLAB versions do with {cmd:check_classification()}.{p_end}
{phang2}{c -} {bf:Values.} The values of the fields are usually JSON
strings, whose escapes ({bf:\"}, {bf:\\}, {bf:\/}, {bf:\b}, {bf:\f},
{bf:\n}, {bf:\r}, {bf:\t}, and backslash-u escapes, with surrogate pairs; a
lone surrogate becomes U+FFFD) are decoded into UTF-8, as are those of the
keys, so {bf:"\u0072egex"} is the key {bf:regex}. An escaped U+0000
({bf:\u0000}) keeps a key apart from every other key, as in
{helpb pyconvertu}: {bf:"x\u0000"} is not {bf:x}, and {cmd:__dump} prints it
with its escape; in a string value or a pattern, it is dropped
({bf:"A\u0000B"} gives {bf:AB}), but the compact JSON text of an object or
an array keeps it escaped, as in {helpb pyconvertu} (e.g.,
{bf:{c -(}"k":"A\u0000B"{c )-}}). A value that is not a string is returned
as its compact JSON text, as by {helpb pyconvertu}: a number as written in
the file (e.g., {bf:203}, {bf:1e-09}, or {bf:9007199254740993}), {bf:true}
or {bf:false}, and an object or an array without spaces (e.g.,
{bf:{c -(}"x":1{c )-}} or {bf:[1,2]}). For a {bf:null}, the value being
converted is returned.{p_end}
{phang2}{c -} {bf:Files.} A classification file must be UTF-8 and valid
JSON: {bf:NaN}, {bf:Infinity}, and {bf:-Infinity}, which are not JSON, stop
{cmd:cconv} with r(7102). A key repeated in a record, also when spelled with
escapes, keeps its last value, as with Python's {cmd:json.load()}. The path
may contain any character, e.g., spaces, apostrophes, or non-ASCII
letters.{p_end}
{phang2}{c -} {bf:Portable patterns.} For a file that works alike in all
versions, write the characters themselves (a literal {bf:é}, {bf:č}, {bf:я}, or
{bf:中}) rather than {bf:\xe9}, {bf:\u00e9}, or {bf:\N{c -(}...{c )-}} escapes
(PCRE has no {bf:\u}), {bf:[0-9]} rather than {bf:\d}, and a written-out class
such as {bf:[^a-z0-9_À-ɏͰ-ӿḀ-ỿ]} rather than {bf:\W} or {bf:\b}, as in the
bundled files; look-aheads such as {bf:(?!...)} work in every version (in R
through PCRE2, which rconvertu always uses), and the bundled patterns stay
within 2,045 bytes. Use {bf:[iIİı]} to match all four forms even in older
versions. Other case folds can differ (ICU matches {bf:ß} with {bf:ss} and the
ligature U+FB06 with {bf:st}). Use numbered groups rather than Python's
{bf:(?P<name>...)} and literal letters rather than Python's octal escapes.
Conversely, ICU accepts the named backreference {bf:(?<n>i)\k<n>} and the escape
{bf:\x{c -(}69{c )-}}, both invalid in Python. Use {bf:(i)\1} and {bf:\x69}
instead. Test unusual input in each version you use.{p_end}

{pstd}
{bf:libjson} only reads JSON, so {cmd:cconv} cannot write a classification.
A classification of your own is written from the data in memory with
{cmd:pyconvertu __dump, to()} (see
{help pyconvertu##classification:pyconvertu}) or by any other version, and
{cmd:cconv} reads it with {opt from()} (Example 6).

{marker options}{...}
{title:Options}

{dlgtab:Classification}

{phang}
{opt to(field)} names the field of the classification to return: in the bundled
classification, {bf:iso2}, {bf:iso3}, {bf:isoN}, {bf:name_en}, {bf:name_fr},
{bf:name_es}, {bf:name_ru}, {bf:name_cs}, {bf:name_ar}, or {bf:name_zh}. Records
without this field are skipped; if no record has it, the values are returned
unchanged. {opt to()} is required for a conversion and for
{cmd:__classification}; {cmd:__info} and {cmd:__dump} ignore it.

{phang}
{opt from(filename)} names a classification JSON file to use instead of the
bundled one.

{dlgtab:Output}

{phang}
{opth generate(newvar)} stores the result in a new string variable, created
as {cmd:strL} and then {helpb compress}ed: the converted values or, with
{cmd:__classification}, the values of the field in the order of the file,
one per observation (records without the field and {bf:null} values are
skipped). Observations are added if the classification has more values than
the data have observations. Exactly one new variable name is allowed: two or
more stop with r(103) before the data are changed.

{phang}
{opt replace} replaces {varname} with the converted values; its storage type
is promoted as needed, as by {helpb replace} ({cmd:str}{it:#} up to
{cmd:str2045}, {cmd:strL} beyond), so no result is truncated. With both
{opt generate()} and {opt replace}, the new variable is generated and
{varname} is replaced.

{phang}
{opt print} prints the result instead of writing it to the data, e.g., to
check it before the data are modified. A conversion prints one value per
line; {cmd:__classification} prints a JSON object with one
{bf:"}{it:field}{bf:": }{it:value} pair per value, in the order of the
file. {cmd:__info}, {cmd:__dump}, and {cmd:__classification} with
{opt print} print JSON in the layout of {cmd:json.dump(..., indent=2)}.
Stata wraps a printed line longer than the line size ({helpb linesize}) in
the Results window and in logs, where a text log starts each continuation
line with {bf:>}, so a long value is split there and the log is no longer
valid JSON; the file itself, or the output after {cmd:set linesize 255} for
lines up to that width, is the reliable copy.

{marker remarks}{...}
{title:Remarks}

{pstd}
The same converter is available in Python
({browse "https://github.com/econcz/pyconvertu":pyconvertu} 1.3.0), R
({browse "https://github.com/econcz/rconvertu":rconvertu} 1.3.0),
Julia ({browse "https://github.com/econcz/ConvertU.jl":ConvertU.jl} 1.1.0,
a port of rconvertu), and MATLAB
({browse "https://github.com/econcz/mconvertu":mconvertu} 1.2.0, which
needs base MATLAB only and also runs in GNU Octave). The MATLAB package is
also available through MATLAB Central File Exchange (entry 185412)
and, as {cmd:matlab-mconvertu}, in the conda channel {cmd:ilyabolotov}, as
are the Python, R, and Julia versions ({cmd:pyconvertu},
{cmd:r-rconvertu}, and {cmd:julia-convertu}) and this command
({cmd:stata-cconv}). Their READMEs contain the same examples with their
output. In Stata,
{helpb pyconvertu} 1.5.0 converts with Python. All six share the bundled
classifications and give the same results on their codes and on their names
in seven languages.

{pstd}
A conversion of the other versions corresponds to
{cmd:cconv} {it:var}{cmd:, to() generate()}, {opt replace}, or {opt print}
({cmd:pyconvertu} alike), their metadata to {cmd:__info}, the values of one
field to {cmd:__classification}, all records to {cmd:__dump}, and another
classification to {opt from()}. A classification is written with
{cmd:pyconvertu __dump, to()} (from the data in memory; {cmd:cconv __dump}
only displays the records). Their validation ({cmd:check_classification()})
and the command line of the Python package have no {cmd:cconv} counterpart.
An empty string is the missing value of a string variable; both commands
leave it unchanged (it is never matched), as the other versions keep missing
values, while a string of spaces is cleaned and matched like any other
value. {opt to()} is required.

{pstd}
All versions match the NFC form of the input without outer whitespace,
case-insensitively, and without a multiline flag; they take the first
matching record (a zero-width match counts) and return unmatched text
unchanged. They give the same results on every code and every name in the
seven languages of the bundled classification and of the five ancillary
ones, converted into each of their fields, in NFC, NFD, and padded form, and
on unmatched text; other inputs and classifications can meet the dialect
differences listed under {help cconv##limitations:Limitations}. The five
ancillary classifications (languages, currencies, and three sets of
country groups) are shipped with every version. All versions read
UTF-8 files only, refuse {bf:NaN} and {bf:Infinity}, which are not JSON,
when reading and writing, keep the last value of a key repeated in a record,
leave elements that are not objects out of a written file, and leave an
existing file unchanged after a failed write. They differ in how numbers are
kept: {cmd:cconv} and {cmd:pyconvertu} store a
value that is not a string as its compact JSON text, with numbers as written
in the file; the Python and MATLAB versions return a field value as stored
(a JSON number as a number), and the R and Julia versions as text.

{pstd}
{cmd:cconv} and {helpb pyconvertu} give the same conversions with the
bundled classification. Both skip a record without the field {opt to()}
or with a pattern that does not compile, return the value itself for a JSON
{bf:null} and the compact JSON text of any other value that is not a string,
leave an empty string unchanged, decode the JSON escapes of keys and values,
read UTF-8 files only, refuse {bf:NaN} and {bf:Infinity}, promote the
storage type with {opt replace}, reject unknown options, and leave the data
unchanged after an error. They differ in the following:

{phang2}{c -} {bf:print}: {cmd:cconv} prints one value per line,
while {cmd:pyconvertu} prints one line of compound-quoted values;{p_end}
{phang2}{c -} {bf:__classification}: {cmd:cconv} keeps the order of the file,
while {cmd:pyconvertu} sorts the values;{p_end}
{phang2}{c -} {bf:__info}: {cmd:cconv} prints a JSON array (an error if the
file has no metadata or sources), while {cmd:pyconvertu} prints one Python
dictionary per line (nothing if there is none);{p_end}
{phang2}{c -} {bf:__dump}: {cmd:cconv} prints the records of the
classification as JSON, while {cmd:pyconvertu} writes a JSON file from the
data in memory;{p_end}
{phang2}{c -} {bf:invalid JSON}: both stop with {bf:Invalid JSON in ...},
followed by the message of {cmd:cconv}'s own check in {cmd:cconv} and by that
of Python's {bf:json} module in {cmd:pyconvertu}; for {bf:NaN}, these are
{bf:invalid value} with its place and {bf:NaN is not valid JSON};{p_end}
{phang2}{c -} {bf:speed}: {cmd:cconv} converts each distinct value once
with ICU, while {cmd:pyconvertu} matches every value in Python (see
{help cconv##limitations:Limitations}).{p_end}

{marker examples}{...}
{title:Examples}

{pstd}
Examples 1 to 7 were run with {cmd:cconv} 1.2.0 (Stata 19, macOS arm64).
Example 8 illustrates the change in 1.1.4. The certification file
{bf:cconv_certification.do} includes checks of the four forms of {bf:i}.

        * 1. Names and codes to ISO 3166-1 codes: names in English and French,
        * an alpha-2 and a numeric code, Kosovo, and an unknown name. The
        * numeric codes are text with three digits (004, not 4); Kosovo has no
        * ISO 3166-1 numeric code, so its isoN is empty, and its English name
        * carries the footnote mark of the metadata (Kosovo*); Atlantis
        * matches no record and is returned unchanged
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Czechia"}
        {cmd:  "Slovaquie"}
        {cmd:  "DE"}
        {cmd:  "004"}
        {cmd:  "Kosovo"}
        {cmd:  "Atlantis"}
        {cmd:  end}
        {cmd:. cconv text, to(iso3) print}
        {cmd:. cconv text, to(iso3) generate(iso3)}
        {cmd:. cconv text, to(isoN) generate(isoN)}
        {cmd:. cconv text, to(name_en) generate(name_en)}
        {cmd:. list}

        * if and in are not allowed: to convert a subset, e.g., the first two
        * values, convert all of them and replace the subset only
        {cmd:. generate strL subset = text}
        {cmd:. replace subset = iso3 in 1/2}
        {cmd:. list text subset}

        * replace converts in place and promotes the storage type as needed:
        * the str2 codes become English names (str7), and no value is
        * truncated
        {cmd:. clear}
        {cmd:. input str2 text}
        {cmd:  "DE"}
        {cmd:  "CZ"}
        {cmd:  end}
        {cmd:. cconv text, to(name_en) replace}
        {cmd:. describe text}

        * 2. Names in seven languages: any recognized input converts into
        * them
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Germany"}
        {cmd:  "Chine"}
        {cmd:  "United States of America"}
        {cmd:  end}
        {cmd:. foreach s in name_cs name_ru name_zh {c -(}}
        {cmd:.     cconv text, to(`s') generate(`s')}
        {cmd:. {c )-}}
        {cmd:. list}

        * as input, names in all seven languages are recognized (DEU, CHN,
        * JPN, FRA, and EGY); Deutschland would be returned unchanged
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Alemania"}
        {cmd:  "Китай"}
        {cmd:  "Japonsko"}
        {cmd:  "法国"}
        {cmd:  "مصر"}
        {cmd:  end}
        {cmd:. cconv text, to(iso3) print}

        * 3. Accents, padding, and unmatched text: a decomposed accent with
        * padding (e + U+0301, a tab), composed and unaccented spellings,
        * upper case, an unknown name, an empty string, and the unknown name
        * with padding, which it keeps: only the copy that is matched is
        * cleaned
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  ""}
        {cmd:  "Côte d'Ivoire"}
        {cmd:  "Cote d'Ivoire"}
        {cmd:  "CÔTE D'IVOIRE"}
        {cmd:  "Atlantis"}
        {cmd:  ""}
        {cmd:  " Atlantis "}
        {cmd:  end}
        {cmd:. replace text = "  Re" + uchar(769) + "union" + char(9) in 1}
        {cmd:. cconv text, to(iso3) generate(iso3)}
        {cmd:. list iso3}
        {cmd:. display "[" iso3[7] "]"}

        * 4. Metadata and records: __info prints the metadata and the sources,
        * and __classification returns the values of one field (250 records)
        {cmd:. cconv __info}
        {cmd:. clear}
        {cmd:. cconv __classification, to(iso3) generate(iso3)}
        {cmd:. count}

        * the complete bundled classification in the data: the other fields
        * converted from iso3
        {cmd:. local fields iso2 isoN name_en name_fr name_es name_ru name_cs}
        {cmd:. local fields `fields' name_ar name_zh}
        {cmd:. foreach s of local fields {c -(}}
        {cmd:.     cconv iso3, to(`s') generate(`s')}
        {cmd:. {c )-}}
        {cmd:. list if iso3 == "AFG", noobs}

        * 5. Panel dimensions: ISO 3166-1 alpha-3 codes for the years
        * 2000-2020
        {cmd:. clear}
        {cmd:. cconv __classification, to(iso3) generate(iso3)}
        {cmd:. expand `=(2020 - 2000) + 1'}
        {cmd:. by iso3, sort: generate year = 2000 + (_n - 1)}

        * 6. A classification of your own: two records with a field region,
        * the metadata, and the sources under the headings Data, Metadata, and
        * Sources in the first variable, written to a JSON file with
        * pyconvertu __dump, which requires pyconvertu and Python (see
        * help pyconvertu); the records are sorted, so AFG comes first
        {cmd:. clear}
        {cmd:. input strL(v1 v2 v3)}
        {cmd:  "Data"                       ""                         ""}
        {cmd:  "regex"                      "iso3"                     "region"}
        {cmd:  "^(.*czech.*|\s*CZE?\s*)$"   "CZE"                      "Europe"}
        {cmd:  "^(.*afgh.*|\s*AFG?\s*)$"    "AFG"                      "Asia"}
        {cmd:  "Metadata"                   ""                         ""}
        {cmd:  "iso3"                       "ISO 3166-1 alpha-3 code"  ""}
        {cmd:  "region"                     "Continent"                ""}
        {cmd:  "Sources"                    ""                         ""}
        {cmd:  "UN M49"  "https://unstats.un.org/unsd/methodology/m49/"  ""}
        {cmd:  end}
        {cmd:. tempfile regions}
        {cmd:. pyconvertu __dump, to(`regions')}

        * the file is read with from(); __dump prints its records and __info
        * its metadata and sources
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Czechia"}
        {cmd:  "AF"}
        {cmd:  "Atlantis"}
        {cmd:  "Czech Republic"}
        {cmd:  " cz "}
        {cmd:  end}
        {cmd:. cconv text, to(region) from(`regions') generate(region)}
        {cmd:. cconv text, to(iso3) from(`regions') generate(iso3)}
        {cmd:. list}
        {cmd:. cconv __dump, from(`regions')}
        {cmd:. cconv __info, from(`regions')}

        * 7. ISO 3166-1 alpha-3 codes to numeric codes in a dataset (where
        * possible); world-d.dta comes with the wbopendata package from SSC,
        * which must be installed first (ssc install wbopendata). The World
        * Bank codes that are not ISO 3166-1 codes (e.g., CHI, X1) are
        * returned unchanged
        {cmd:. sysuse world-d, clear}
        {cmd:. cconv countrycode, to(isoN) generate(isoN)}
        {cmd:. list countrycode if isoN == countrycode, noobs}

        * the same conversion in place, and printed instead of written to the
        * data
        {cmd:. cconv countrycode, to(isoN) replace}
        {cmd:. sysuse world-d, clear}
        {cmd:. cconv countrycode, to(isoN) print}

        * 8. Dotted and dotless i. An earlier, more specific country
        * pattern must win over the later pattern for Guinea
        {cmd:. clear}
        {cmd:. input strL text}
        {cmd:  "Guinea-Bİssau"}
        {cmd:  "Guinea-Bıssau"}
        {cmd:  "Guinea"}
        {cmd:  "İstanbul"}
        {cmd:  "Istanbul"}
        {cmd:  end}
        {cmd:. cconv text, to(iso3) generate(code)}
        {cmd:. assert code == "GNB" in 1/2}
        {cmd:. assert code == "GIN" in 3}
        {cmd:. assert code == text in 4/5}

{pstd}
The country file has no rule for the city. In a file of your own, the
pattern {bf:^istanbul$} matches all four initials. To distinguish
{it:İstanbul} from {it:Istanbul}, put {bf:^(?-i:İ)stanbul$} first, with a
different result. NFC turns {bf:I} followed by U+0307 into {bf:İ}, but
{bf:i} followed by U+0307 remains two characters.

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:cconv} stores no results in {cmd:r()}, {cmd:e()}, or {cmd:s()}: the
result is the new variable of {opt generate()}, the replaced {varname}, or
the printed output. Results that the commands it calls leave in {cmd:r()}
(e.g., {cmd:r(fn)} of {helpb findfile}) are not results of {cmd:cconv},
e.g., not counts of converted values; count them in the data instead.

{marker warnings}{...}
{title:Warnings and troubleshooting}

{pstd}
{cmd:cconv} issues no warnings: a value that matches nothing is not an error
and is returned unchanged, and a record without the field {opt to()} or
with a pattern that ICU cannot compile is skipped without notice. Invalid
input stops it with one of the messages below. All options, including the
rule that {opt generate()} names exactly one new variable, are checked, and
the file is read and the result computed, before the data are changed, so
after an error the data are left unchanged: no new variable, no added
observations (those that {cmd:__classification} added before a later error
are dropped), and no partial {opt replace}.

{pstd}
The messages, their meaning, and remedies:

{phang}{bf:installing libjson (dependency)}{p_end}
{pmore}Not an error. {bf:libjson.mlib} was not found, and {cmd:cconv} runs
{cmd:ssc install libjson}. {it:Remedy:} none; without an internet
connection, install {bf:libjson} from SSC later.{p_end}

{phang}{bf:option to() required}{p_end}
{pmore}r(198). A conversion or {cmd:__classification} was requested without
{opt to()}. {it:Remedy:} name the field, e.g., {cmd:to(iso3)}.{p_end}

{phang}{bf:must specify either generate, replace, or print option}{p_end}
{pmore}r(198). A conversion was requested without {opt generate()},
{opt replace}, or {opt print}. {it:Remedy:} add one of them.{p_end}

{phang}{bf:must specify either generate or print option}{p_end}
{pmore}r(198). {cmd:__classification} was requested without
{opt generate()} or {opt print}. {it:Remedy:} add one of them.{p_end}

{phang}{bf:must specify either a variable, __classification, __info, or}
{bf:__dump}{p_end}
{pmore}r(198). The first argument is neither a variable in the data nor one
of the three keywords, e.g., a misspelled variable name.
{it:Remedy:} check the name with {helpb describe}.{p_end}

{phang}{bf:option ... not allowed}{p_end}
{pmore}r(198). An option that {cmd:cconv} does not have, e.g., a misspelled
one; earlier versions ignored it. {it:Remedy:} check the spelling against
{help cconv##syntax:Syntax}.{p_end}

{phang}{bf:type mismatch}{p_end}
{pmore}r(109). The variable to convert is numeric. {it:Remedy:} convert it
with {helpb tostring} or {helpb decode} first.{p_end}

{phang}{bf:variable ... already defined}{p_end}
{pmore}r(110). {opt generate()} names a variable that exists.
{it:Remedy:} choose another name or drop the variable.{p_end}

{phang}{bf:too many variables specified}{p_end}
{pmore}r(103). {opt generate()} names more than one variable, e.g.,
{cmd:generate(iso3 name)}; the data are left unchanged. {it:Remedy:} name
one new variable and call {cmd:cconv} once for each field.{p_end}

{phang}{bf:Classification file not found: ...}{p_end}
{pmore}r(7102). The file of {opt from()} does not exist.
{it:Remedy:} check the path.{p_end}

{phang}{bf:Unable to read ...: ...}{p_end}
{pmore}r(7102). The file exists but cannot be opened, e.g., for lack of
permission ({bf:permission denied}; otherwise the message of Stata follows).
{it:Remedy:} check the file and its permissions.{p_end}

{phang}{bf:Invalid JSON in ...: ...}{p_end}
{pmore}r(7102). The file is not valid JSON, is not valid UTF-8, or contains
{bf:NaN} or {bf:Infinity}. A file in another encoding, e.g., Latin-1 or
Windows-1252, gives {bf:not valid UTF-8} before any other check. {cmd:cconv}
checks the strings, the values, and the brackets itself and names the
problem and its place, e.g., {bf:unterminated string: line 1 column 30},
{bf:invalid escape}, {bf:invalid control character}, {bf:invalid value}
(also for {bf:NaN}, {bf:Infinity}, and {bf:-Infinity}), {bf:unexpected ]},
{bf:unexpected end of data}, or {bf:extra data}; a comma or a colon out of
place is found by {bf:libjson} and reported as
{bf:a comma, colon, or value is missing or misplaced}, without a place.
{it:Remedy:} save the file as UTF-8, or correct it, e.g., with the help of
the more detailed message of {helpb pyconvertu}.{p_end}

{phang}{bf:Mapping JSON must be a list of objects}{p_end}
{pmore}r(7102). The file is valid JSON but not an array, e.g., a single
record. {it:Remedy:} put the records, the metadata, and the sources into
an array.{p_end}

{phang}{bf:JSON file does not contain valid entry/dictionary}{p_end}
{pmore}r(7102). With {cmd:__info}: the file has no metadata or sources (no
object with the key {bf:metadata} or {bf:sources}); with {cmd:__dump} or
{cmd:__classification, print}: it has no records. The same message stands
for an unexpected error in Mata. {it:Remedy:} check the file, e.g., with
{cmd:type}.{p_end}

{marker limitations}{...}
{title:Limitations}

{pstd}
{bf:Custom expressions.} The bundled classification and a file supplied
with {opt from()} use Stata's ICU engine. It has no time limit here.
Nested repetitions of a group that can match an empty string can stall
even on short inputs. Use a single repetition when possible, for example
{bf:^a*$} to match only a sequence of zero or more letters a. Test new
patterns separately on both matches and misses.{p_end}

{phang}{c -} {bf:Patterns, not a dictionary.} The conversion is as good as
the regular expressions: a misspelling or a variant they do not cover is
returned unchanged, and an ambiguous name goes to the record that takes it
({it:Korea} gives {bf:KOR}, {it:Congo} gives {bf:COG}). There is no fuzzy
matching and no transliteration ({it:Chekhiya} is returned
unchanged).{p_end}
{phang}{c -} {bf:Current countries only.} The bundled classification is the
current ISO 3166-1 list. Names of former countries are returned unchanged
({it:Czechoslovakia}, {it:Yugoslavia}, {it:USSR}) or matched to a current
country where a pattern takes them ({it:East Germany} gives {bf:DEU}); check
historical data before converting them.{p_end}
{phang}{c -} {bf:Seven languages.} Names in languages other than the seven
(Example 2) are returned unchanged unless a pattern takes their spelling:
{it:Litauen} gives {bf:LTU}, {it:Deutschland} is returned unchanged.{p_end}
{phang}{c -} {bf:Normalization.} Only NFC and outer whitespace are
normalized; inner whitespace, punctuation, and compatibility forms (e.g.,
full-width letters) are left to the patterns.{p_end}
{phang}{c -} {bf:Regular-expression dialects.} The same pattern can behave
differently in ICU ({cmd:cconv}), Python's {bf:re} ({helpb pyconvertu}),
PCRE2 (R, Julia), and MATLAB's {bf:regexp}, e.g., {bf:\b}, {bf:\u} escapes,
word characters, or special case folds. A backreference in a pattern with
a case-sensitive group can still differ on {bf:İ}. The portable subset of
{help cconv##classification:Classification} avoids most of these
differences.{p_end}
{phang}{c -} {bf:Long printed lines.} Stata wraps a printed line longer than
the line size, so the JSON printed by {cmd:__info}, {cmd:__dump}, and
{cmd:__classification} with {opt print} is split in a log where a value is
long (see {opt print}); the file itself is the reliable copy.{p_end}
{phang}{c -} {bf:Speed.} {cmd:cconv} cleans and converts each distinct value
once and tries each record on the values that no earlier record matched. With
the bundled classification in version 1.2.0, 100,000 observations with five
distinct values ({it:AF}, {it:Zimbabwe}, {it:Atlantis}, {it:Czechia}, and
{it:中国}) take about 0.7 seconds ({helpb pyconvertu}: about 16 seconds), and
100,000 distinct values that match nothing about 98 seconds
({helpb pyconvertu}: about 32 seconds), on Stata 19 MP (macOS arm64); with the
shorter patterns of version 1.1.6, the two cases took about 0.3 and 8 seconds.
The time grows with the number of distinct values and of records and varies by
machine.{p_end}
{phang}{c -} {bf:Lenient parsing.} {cmd:cconv} checks the strings, the
values, and the brackets of the file itself and leaves the commas and the
colons to {bf:libjson}, which accepts a few errors that Python rejects, e.g.,
a trailing comma in an array ({bf:[{c -(}...{c )-},]}). Check a
classification of your own with {helpb pyconvertu} or another version, which
reject them.{p_end}

{marker whatsnew}{...}
{title:What's new in version 1.2.0}

{pstd}
The bundled classification is the updated ISO 3166-1 list with names in seven
languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese.
Spanish ({bf:name_es}) and Arabic ({bf:name_ar}) are new fields, and the regular
expressions now recognize the names in all seven languages, not only the English
and French ones: {it:Alemania}, {it:Германия}, {it:Německo}, {it:ألمانيا}, and
{it:德国} all give {bf:DEU}. The codes are the same, and every English and French
name of version 1.1.6 still gives its own record. The file lists four sources.

{pstd}
The patterns use one syntax for all versions: literal characters instead of
escapes, {bf:[0-9]}, a written-out class instead of {bf:\W}, and look-aheads
that keep names of rivers, gulfs, lakes, and cities from matching
({it:Niger River} and {it:Mexico City} are returned unchanged). They give the
same results in ICU ({cmd:cconv}), in Python's {bf:re} ({helpb pyconvertu}), in
PCRE2 (R, where {cmd:perl = TRUE} is always on, and Julia), and in MATLAB and
GNU Octave. Five ancillary classifications in the same format (languages,
currencies, and three sets of country groups) are shipped with the package; read
them with {opt from()}. The syntax and the options are unchanged.

{pstd}
If {helpb libjson} is missing, {cmd:cconv} now installs it from SSC before its
Mata code is compiled (since the file of 31 December 2026). Before, the command
stopped with {bf:class libjson undefined}, r(3000).

{title:Changes in versions 1.1.6 and 1.1.4}

{pstd}
Version 1.1.6 gave six long country names used by the International Monetary
Fund their own codes (e.g., {it:Mauritania, Islamic Republic of} gives
{bf:MRT}), returned the regional aggregate
{it:Sub-Saharan Africa (excluding high income)} unchanged, and narrowed the
regular expressions of six countries. Version 1.1.4 matched the four forms of
{bf:i} as in {helpb pyconvertu}, also in classes and ranges ({it:Guinea-Bİssau}
gives {bf:GNB}, not {bf:GIN}), no longer counted a combining dot left after NFC
as a word character, and translated each rule independently of the other
observations, so that {bf:I} has the same result by itself and alongside {bf:İ}.

{title:Changes in version 1.1.2}

{pstd}
Version 1.1.2 (previous release 1.1.0) brings {cmd:cconv} in line with
{helpb pyconvertu} 1.4.2 and with the Python, R, Julia, and MATLAB versions
and updates the bundled classification:

{p 8 10 2}
- every value is matched in NFC and without leading or trailing whitespace
(the characters Python's {cmd:str.strip()} removes); a value that matches
nothing is returned unchanged;{p_end}
{p 8 10 2}
- an empty JSON value is returned as an empty string, not as the two
characters {bf:""} kept by {bf:libjson}, and an empty {bf:regex} matches
nothing;{p_end}
{p 8 10 2}
- the JSON escapes of every string, keys included, are decoded into UTF-8
({bf:\"},
{bf:\\}, {bf:\/}, {bf:\b}, {bf:\f}, {bf:\n}, {bf:\r}, {bf:\t}, and
backslash-u escapes with surrogate pairs) by {cmd:_cconv_unescape()}: in the
patterns, so that non-ASCII letters match ({cmd:ustrunescape()} read UTF-8
as Latin-1), and in the values, which were returned undecoded (e.g.,
{bf:\\s} for {bf:\s}); a JSON {bf:null} returns the value itself (was the
text {bf:null}), a number, {bf:true}, or {bf:false} is returned as its JSON
text, and an object or an array as its compact JSON text, as by
{helpb pyconvertu} (the record was skipped); of two equal keys, the last one
counts also when its value is an object or an array; a key spelled with
escapes, e.g., {bf:"\u0072egex"} or {bf:"\u0078"} for {opt to(x)}, is found
like the plain key (the record was skipped), and a key {bf:metadata} or
{bf:sources} so spelled marks the metadata or the sources, while an
escaped U+0000 keeps a key apart ({bf:"x\u0000"} is not {bf:x}) and stays
{bf:\u0000} in the compact JSON text of an object or an array (e.g.,
{bf:{c -(}"k":"A\u0000B"{c )-}}), as in {helpb pyconvertu}, but is
dropped from a string value or a pattern ({bf:"A\u0000B"} gives
{bf:AB});{p_end}
{p 8 10 2}
- an empty string, the missing value of a string variable, is never matched
and stays empty (a pattern such as {bf:^$} filled it);{p_end}
{p 8 10 2}
- a record without the field {opt to()} is skipped (was an error,
{bf:Missing attribute '...' in JSON}, r(7102)), and so is a pattern that ICU
cannot compile (it matched every value that reached it); an object with the
key {bf:metadata} or {bf:sources} holds the metadata or the sources, and
every other object is a record, as in {helpb pyconvertu};{p_end}
{p 8 10 2}
- {opt replace} promotes the storage type as {helpb replace} does, never
truncating, and {opt generate()} with {opt replace} does both;{p_end}
{p 8 10 2}
- an error leaves the data unchanged: the file is read and the result
computed before the data are changed, so no new variable (a copy of the
input or an empty one), no added observations, and no partial {opt replace}
remain; {opt generate()} must name exactly one new variable (r(103) before
any change; two names left the observations added by {cmd:__classification}
behind), and {cmd:__classification} drops the observations it added if a
later step fails; an unknown option is an error (r(198)), not ignored, and a
numeric variable is a {bf:type mismatch} (r(109)) with {opt print}
too;{p_end}
{p 8 10 2}
- each distinct value is cleaned and converted once, and each record is
tried once, with one call of {cmd:ustrregexm()} on the values that no
earlier record matched, so each pattern is compiled at most once per call:
100,000 observations with five distinct values take about 0.3 seconds
instead of about 80, with the same results;{p_end}
{p 8 10 2}
- a file that cannot be used stops with a specific message,
{bf:Classification file not found: ...}, {bf:Unable to read ...: ...},
{bf:Invalid JSON in ...: ...} with the problem and its place, or
{bf:Mapping JSON must be a list of objects}, instead of the general
{bf:JSON file does not contain valid entry/dictionary}, a message of
{bf:libjson}, or a Mata traceback; a file that is not valid UTF-8 stops with
{bf:Invalid JSON in ...: not valid UTF-8} (it was read, and its invalid bytes
could be stored in the data), and a file that exists but cannot be opened
with {bf:Unable to read ...: permission denied} (it said
{bf:file not found});{p_end}
{p 8 10 2}
- {cmd:__info}, {cmd:__dump}, and {cmd:__classification} with {opt print}
print complete JSON in the layout of {cmd:json.dump(..., indent=2)}, valid
as long as Stata does not wrap a line longer than the line size
({bf:libjson}'s {cmd:prettyPrint()} omitted the final bracket or brace,
printed an empty string as four quotes, and quoted numbers);{p_end}
{p 8 10 2}
- a classification of your own is written with {cmd:pyconvertu __dump, to()}
(see {helpb pyconvertu});{p_end}
{p 8 10 2}
- the bundled classification is the current ISO 3166-1 list with numeric
codes as three-digit text ({bf:004}, was {bf:4}), names in English, French,
Czech, Russian, and Chinese (was English and French), and seven sources (was
two); the regular expressions recognize the codes and the English and French
names;{p_end}
{p 8 10 2}
- the help file was rewritten (the installation, the classification format,
the stored results, the error messages, the limitations, and the license),
and the certification file {bf:cconv_certification.do} was added.{p_end}

{title:Author}

{pstd}
{bf:Ilya Bolotov}
{break}Prague University of Economics and Business
{break}Prague, Czech Republic
{break}{browse "mailto:ilya.bolotov@vse.cz":ilya.bolotov@vse.cz}

{pstd}
    Thanks for citing this software and my works on the topic:

{p 8 8 2}
Bolotov, I. (2025). CCONV: Stata module to convert a string variable to a
    classification from a built-in or user-defined JSON file using
    libjson (version 1.2.0). Available from
    {browse "https://ideas.repec.org/c/boc/bocode/s459544.html"}.

{title:License}

{pstd}
{cmd:cconv} is free software under the GNU General Public License, version 3;
see the file {bf:LICENSE} at {browse "https://github.com/econcz/stata-cconv"}.
{bf:libjson} is a separate package with its own terms.{p_end}


