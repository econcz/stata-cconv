# cconv

From/to classification converter: converts a string variable into a classification with a JSON mapping of regular expressions, by default ISO 3166-1 country codes and names in seven languages (Mata and libjson).

[SSC](https://ideas.repec.org/c/boc/bocode/s459544.html) · [Conda](https://anaconda.org/ilyabolotov/stata-cconv) · [Releases](https://github.com/econcz/stata-cconv/releases) · [License](#license)

This page is the help file of the command (`help cconv` in Stata). Underlined letters in the names of options are the shortest abbreviation.

## Contents

[Requirements](#requirements) · [Syntax](#syntax) · [Description](#description) · [Classification](#classification) · [Options](#options) · [Remarks](#remarks) · [Examples](#examples) · [Stored results](#stored-results) · [Warnings and troubleshooting](#warnings-and-troubleshooting) · [Limitations](#limitations) · [What's new in version 1.2.0](#whats-new-in-version-120) · [Changes in versions 1.1.6 and 1.1.4](#changes-in-versions-116-and-114) · [Changes in version 1.1.2](#changes-in-version-112) · [Author](#author) · [License](#license)

## Requirements

`cconv` requires Stata 15 or later and the Mata class library `libjson` by Erik Lindsley, available from SSC; Python is not needed. The two are separate packages. `cconv` itself is installed from SSC (into the PLUS folder; see `sysdir`):

```stata
ssc install cconv, replace
```

The GitHub release, with the certification file and the five ancillary classifications, is on [GitHub](https://github.com/econcz/stata-cconv); copy its files into a folder on the `adopath`, e.g., the PERSONAL folder. **libjson** is installed with `ssc install libjson`; if **libjson.mlib** is not found, `cconv` displays **installing libjson (dependency)** and runs that command itself, which needs an internet connection once. The examples below were run with the SSC version of **libjson** distributed on 6 September 2014.

For version 1.2.0 from conda, run `conda install -c ilyabolotov stata-cconv` in a terminal. Add the package directory to Stata's search path for the current session (replace *prefix* with the environment path):

```stata
adopath ++ "prefix/share/stata/ado"
which cconv
```

## Syntax

Convert a string variable

<pre><b>cconv</b> <i>varname</i><b>,</b> <b>to(</b><b><i>field</i></b><b>)</b> {<b><ins>g</ins></b><b>enerate(</b><b><i>newvar</i></b><b>)</b> | <b>replace</b> | <b>print</b>} [<b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

Return the values of one field of the classification

<pre><b>cconv</b> <b>__classification,</b> <b>to(</b><b><i>field</i></b><b>)</b> {<b><ins>g</ins></b><b>enerate(</b><b><i>newvar</i></b><b>)</b> | <b>print</b>} [<b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

Print the metadata and sources of the classification

<pre><b>cconv</b> <b>__info</b> [<b>,</b> <b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

Print the records of the classification

<pre><b>cconv</b> <b>__dump</b> [<b>,</b> <b>from(</b><b><i>filename</i></b><b>)</b>]</pre>

| Option | Description |
|:---|:---|
| **Classification** | |
| <code>to(<i>field</i>)</code> | Field of the classification to return, e.g., **iso3**. Required for a conversion and for `__classification`. |
| <code>from(<i>filename</i>)</code> | Classification JSON file (default **cconv_classification.json**, the bundled ISO 3166-1 classification). |
| **Output** | |
| \* <code><ins>g</ins>enerate(<i>newvar</i>)</code> | Store the result in a new string variable. |
| \* `replace` | Replace *varname* with the converted values. |
| \* `print` | Print the result and leave the data unchanged. |

\* One of `generate()`, `replace`, or `print` is required for a conversion, and `generate()` or `print` for `__classification`. `print` takes precedence over the other two.

*varname* must be a string variable (`str`<i>#</i> or `strL`). Any other option is an error (r(198)), and so are `if` and `in` (r(101)): a value converts in the same way in any subset, so convert all observations and use the result where needed (Example 1).

## Description

`cconv` converts a string variable into a target classification with a JSON mapping of regular expressions: e.g., country names in English, French, Spanish, Russian, Czech, Arabic, or Chinese and ISO 3166-1 alpha-2, alpha-3, or numeric codes into any of these names or codes. It can also return the values of one field of the classification (`__classification`) and print its metadata and sources (`__info`) or its records (`__dump`). The file is checked and read with **libjson** and the matching is performed in Mata, so no Python is needed; [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) is the Python-based alternative, which reads the same files and also writes them.

Every value is matched in Unicode normalization form C (NFC) and without leading or trailing whitespace; the first record whose regular expression matches wins, and a value that matches nothing is returned unchanged, as is an empty string, the missing value of a string variable, which is never matched (see [Limitations](#limitations)).

**In plain terms.** A classification is a list of records, each with a regular expression (**regex**) and the fields to convert into, e.g., **iso3** or **name_en**. `cconv` converts each value of *varname* in four steps:

1. **Clean copy.** The value is put into NFC (`ustrnormalize()`) and stripped of leading and trailing whitespace: the characters Python's `str.strip()` removes (U+0009–U+000D, U+001C–U+0020, U+0085, U+00A0, U+1680, U+2000–U+200A, U+2028, U+2029, U+202F, U+205F, and U+3000). Decomposed accents (**e** followed by U+0301) and padding therefore give the same result as the composed, trimmed text.
2. **Patterns.** The file must be UTF-8. An object of the file with the key **metadata** or **sources** holds the metadata or the sources; every other object is a record. The JSON escapes of the strings, keys included, are decoded, and every record with a non-empty **regex** and the field `to()` is matched with `ustrregexm()` (ICU), case-insensitively and without a multiline flag, so **^** and **<span>$</span>** anchor the whole value. As in Python, a literal **i** matches **i**, **I**, **İ**, and **ı**. Use **(?-i:İ)** to require the dotted capital. A word character (**\\w**) is a letter, a number, or an underscore. A pattern that ICU cannot compile is skipped.
3. **First match wins.** The records are tried in the order of the file; the value of the field `to()` of the first record whose pattern matches is returned (the value itself if the field is **null**). A match of zero width, e.g., of **(?=a)**, counts. Each record is tried on the distinct clean values that no earlier record matched.
4. **Unmatched value.** A value that matches nothing is returned unchanged, not normalized or trimmed; an empty string is not matched at all.

Three properties matter most in practice:

- **The order of the records matters.** The first matching record wins, so a broad pattern placed early takes the values of the records after it. In the bundled classification, every code and every name in the seven languages matches exactly one record, also decomposed and padded.
- **Unmatched text passes through.** The result can mix converted values and unconverted ones; compare it with the input or with the values of the field (`__classification`) to find the values that were not converted (Examples 3 and 7).
- **The patterns are Python** <code><b>re</b></code> **patterns** in every version: `cconv` runs them with ICU, R and Julia with PCRE2 (rconvertu always sets `perl = TRUE`), and MATLAB after a translation. A classification meant for all versions should use the portable subset described in [Classification](#classification).

When reading the results, look first at:

- **unconverted inputs**, i.e., values that are not valid codes of the target field: they matched no record, or a record whose value in the target field is **null** (Example 3); for an exact audit, convert into a field that has a distinct, non-null value in every record, such as **iso3**;
- **empty values**: the field is empty in the matched record (the numeric code of Kosovo, Example 1).

## Classification

**The bundled classification.** **cconv_classification.json** is the ISO 3166-1 list of countries and territories (250 records), the same file as the default classification of [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) and of the Python, R, Julia, and MATLAB versions:

| **iso2** | alpha-2 code, e.g., **AF** |
|:---|:---|
| **iso3** | alpha-3 code, e.g., **AFG** |
| **isoN** | numeric code, three digits as text, e.g., **004** (empty for Kosovo) |
| **name_en** | English short name, e.g., *Afghanistan* |
| **name_fr** | French short name, e.g., *Afghanistan (l')* |
| **name_es** | Spanish short name, e.g., *Afganistán* |
| **name_ru** | Russian short name, e.g., *Афганистан* |
| **name_cs** | Czech short name, e.g., *Afghánistán* |
| **name_ar** | Arabic short name, e.g., *أفغانستان* |
| **name_zh** | Chinese short name, e.g., *阿富汗* |

The regular expressions take the three codes and the names in all seven languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese (with common variants such as *Ivory Coast*, *Burma*, or *Holland*). Every field is thus recognized as input and available as output; a name in another language is returned unchanged unless a pattern takes its spelling. The metadata describe the fields, and the four sources are printed by `__info` (Example 4).

**Other classifications.** Five ancillary classifications in the same format are shipped with every version and are read here with `from()`: **iso0639-2_all.json** (ISO 639 languages, 487 records), **iso4217-2026_all.json** (ISO 4217 currencies, 182, with **N_minor** and **D_fund**), **isogroups-un_m49.json** (regions of the United Nations M49 standard, 251), **isogroups-imf_weo.json** (country groups of the International Monetary Fund, 196), and **isogroups-eu_ea.json** (European Union and euro area, 28). Their codes and their names in the seven languages are recognized in the same way, and `findfile` gives the path of one. The currency file keeps withdrawn codes for historical data, so a conversion through a numeric code can end in another currency: **ANG** gives **532** (**isoN**), the code that ISO 4217 now assigns to **XCG**, so **532** gives **XCG** (**iso3**).

**The classification format.** A classification is a JSON array of records, each with a **regex** and any other fields, followed by one **metadata** object (descriptions of the fields) and one **sources** array:

```text
[
  {
    "regex": "^(.*afgh.*|\\s*AFG\\s*|\\s*AF\\s*|\\s*004\\s*)$",
    "iso2": "AF",
    "iso3": "AFG",
    "isoN": "004",
    "name_en": "Afghanistan",
    "name_fr": "Afghanistan (l')"
  },
  {
    "metadata": {
      "iso3": "ISO 3166-1 alpha-3 code",
      "name_en": "English short name"
    }
  },
  {
    "sources": [
      "[https://www.iso.org/obp/ui/#search](ISO 3166-1)"
    ]
  }
]
```

- **Records.** Only **regex** has a meaning; the other fields are the classifications to convert into. A record without the field `to()` is skipped for that conversion. A record cannot have a key **metadata** or **sources**: an object with one of them holds the metadata or the sources. Elements of the array that are not objects are ignored.
- **Metadata and sources.** One of each; `__info` prints them as JSON. `cconv` checks that the file is valid JSON and an array but does not validate the structure further; the Python, R, Julia, and MATLAB versions do with `check_classification()`.
- **Values.** The values of the fields are usually JSON strings, whose escapes (**\\"**, **\\\\**, **\\/**, **\\b**, **\\f**, **\\n**, **\\r**, **\\t**, and backslash-u escapes, with surrogate pairs; a lone surrogate becomes U+FFFD) are decoded into UTF-8, as are those of the keys, so **"\\u0072egex"** is the key **regex**. An escaped U+0000 (**\\u0000**) keeps a key apart from every other key, as in [`pyconvertu`](https://github.com/econcz/stata-pyconvertu): **"x\\u0000"** is not **x**, and `__dump` prints it with its escape; in a string value or a pattern, it is dropped (**"A\\u0000B"** gives **AB**), but the compact JSON text of an object or an array keeps it escaped, as in [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) (e.g., **{"k":"A\\u0000B"}**). A value that is not a string is returned as its compact JSON text, as by [`pyconvertu`](https://github.com/econcz/stata-pyconvertu): a number as written in the file (e.g., **203**, **1e-09**, or **9007199254740993**), **true** or **false**, and an object or an array without spaces (e.g., **{"x":1}** or **\[1,2\]**). For a **null**, the value being converted is returned.
- **Files.** A classification file must be UTF-8 and valid JSON: **NaN**, **Infinity**, and **-Infinity**, which are not JSON, stop `cconv` with r(7102). A key repeated in a record, also when spelled with escapes, keeps its last value, as with Python's `json.load()`. The path may contain any character, e.g., spaces, apostrophes, or non-ASCII letters.
- **Portable patterns.** For a file that works alike in all versions, write the characters themselves (a literal **é**, **č**, **я**, or **中**) rather than **\\xe9**, **\\u00e9**, or **\\N{...}** escapes (PCRE has no **\\u**), **\[0-9\]** rather than **\\d**, and a written-out class such as **\[^a-z0-9_À-ɏͰ-ӿḀ-ỿ\]** rather than **\\W** or **\\b**, as in the bundled files; look-aheads such as **(?!...)** work in every version (in R through PCRE2, which rconvertu always uses), and the bundled patterns stay within 2,045 bytes. Use **\[iIİı\]** to match all four forms even in older versions. Other case folds can differ (ICU matches **ß** with **ss** and the ligature U+FB06 with **st**). Use numbered groups rather than Python's **(?P&lt;name&gt;...)** and literal letters rather than Python's octal escapes. Conversely, ICU accepts the named backreference **(?&lt;n&gt;i)\\k&lt;n&gt;** and the escape **\\x{69}**, both invalid in Python. Use **(i)\\1** and **\\x69** instead. Test unusual input in each version you use.

**libjson** only reads JSON, so `cconv` cannot write a classification. A classification of your own is written from the data in memory with `pyconvertu __dump, to()` (see [pyconvertu](https://github.com/econcz/stata-pyconvertu)) or by any other version, and `cconv` reads it with `from()` (Example 6).

## Options

### Classification

<code>to(<i>field</i>)</code> names the field of the classification to return: in the bundled classification, **iso2**, **iso3**, **isoN**, **name_en**, **name_fr**, **name_es**, **name_ru**, **name_cs**, **name_ar**, or **name_zh**. Records without this field are skipped; if no record has it, the values are returned unchanged. `to()` is required for a conversion and for `__classification`; `__info` and `__dump` ignore it.

<code>from(<i>filename</i>)</code> names a classification JSON file to use instead of the bundled one.

### Output

<code>generate(<i>newvar</i>)</code> stores the result in a new string variable, created as `strL` and then `compress`ed: the converted values or, with `__classification`, the values of the field in the order of the file, one per observation (records without the field and **null** values are skipped). Observations are added if the classification has more values than the data have observations. Exactly one new variable name is allowed: two or more stop with r(103) before the data are changed.

`replace` replaces *varname* with the converted values; its storage type is promoted as needed, as by `replace` (`str`<i>#</i> up to `str2045`, `strL` beyond), so no result is truncated. With both `generate()` and `replace`, the new variable is generated and *varname* is replaced.

`print` prints the result instead of writing it to the data, e.g., to check it before the data are modified. A conversion prints one value per line; `__classification` prints a JSON object with one <b>"</b>*field*<b>":</b> *value* pair per value, in the order of the file. `__info`, `__dump`, and `__classification` with `print` print JSON in the layout of `json.dump(..., indent=2)`. Stata wraps a printed line longer than the line size (`linesize`) in the Results window and in logs, where a text log starts each continuation line with **&gt;**, so a long value is split there and the log is no longer valid JSON; the file itself, or the output after `set linesize 255` for lines up to that width, is the reliable copy.

## Remarks

The same converter is available in Python ([pyconvertu](https://github.com/econcz/pyconvertu) 1.3.0), R ([rconvertu](https://github.com/econcz/rconvertu) 1.3.0), Julia ([ConvertU.jl](https://github.com/econcz/ConvertU.jl) 1.1.0, a port of rconvertu), and MATLAB ([mconvertu](https://github.com/econcz/mconvertu) 1.2.0, which needs base MATLAB only and also runs in GNU Octave). The MATLAB package is also available through MATLAB Central File Exchange (entry 185412) and, as `matlab-mconvertu`, in the conda channel `ilyabolotov`, as are the Python, R, and Julia versions (`pyconvertu`, `r-rconvertu`, and `julia-convertu`) and this command (`stata-cconv`). Their READMEs contain the same examples with their output. In Stata, [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) 1.5.0 converts with Python. All six share the bundled classifications and give the same results on their codes and on their names in seven languages.

A conversion of the other versions corresponds to `cconv` *var*`, to() generate()`, `replace`, or `print` (`pyconvertu` alike), their metadata to `__info`, the values of one field to `__classification`, all records to `__dump`, and another classification to `from()`. A classification is written with `pyconvertu __dump, to()` (from the data in memory; `cconv __dump` only displays the records). Their validation (`check_classification()`) and the command line of the Python package have no `cconv` counterpart. An empty string is the missing value of a string variable; both commands leave it unchanged (it is never matched), as the other versions keep missing values, while a string of spaces is cleaned and matched like any other value. `to()` is required.

All versions match the NFC form of the input without outer whitespace, case-insensitively, and without a multiline flag; they take the first matching record (a zero-width match counts) and return unmatched text unchanged. They give the same results on every code and every name in the seven languages of the bundled classification and of the five ancillary ones, converted into each of their fields, in NFC, NFD, and padded form, and on unmatched text; other inputs and classifications can meet the dialect differences listed under [Limitations](#limitations). The five ancillary classifications (languages, currencies, and three sets of country groups) are shipped with every version. All versions read UTF-8 files only, refuse **NaN** and **Infinity**, which are not JSON, when reading and writing, keep the last value of a key repeated in a record, leave elements that are not objects out of a written file, and leave an existing file unchanged after a failed write. They differ in how numbers are kept: `cconv` and `pyconvertu` store a value that is not a string as its compact JSON text, with numbers as written in the file; the Python and MATLAB versions return a field value as stored (a JSON number as a number), and the R and Julia versions as text.

`cconv` and [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) give the same conversions with the bundled classification. Both skip a record without the field `to()` or with a pattern that does not compile, return the value itself for a JSON **null** and the compact JSON text of any other value that is not a string, leave an empty string unchanged, decode the JSON escapes of keys and values, read UTF-8 files only, refuse **NaN** and **Infinity**, promote the storage type with `replace`, reject unknown options, and leave the data unchanged after an error. They differ in the following:

- **print**: `cconv` prints one value per line, while `pyconvertu` prints one line of compound-quoted values;
- **\_\_classification**: `cconv` keeps the order of the file, while `pyconvertu` sorts the values;
- **\_\_info**: `cconv` prints a JSON array (an error if the file has no metadata or sources), while `pyconvertu` prints one Python dictionary per line (nothing if there is none);
- **\_\_dump**: `cconv` prints the records of the classification as JSON, while `pyconvertu` writes a JSON file from the data in memory;
- **invalid JSON**: both stop with **Invalid JSON in ...**, followed by the message of `cconv`'s own check in `cconv` and by that of Python's **json** module in `pyconvertu`; for **NaN**, these are **invalid value** with its place and **NaN is not valid JSON**;
- **speed**: `cconv` converts each distinct value once with ICU, while `pyconvertu` matches every value in Python (see [Limitations](#limitations)).

## Examples

Examples 1 to 7 were run with `cconv` 1.2.0 (Stata 19, macOS arm64). Example 8 illustrates the change in 1.1.4. The certification file **cconv_certification.do** includes checks of the four forms of **i**.

```stata
* 1. Names and codes to ISO 3166-1 codes: names in English and French,
* an alpha-2 and a numeric code, Kosovo, and an unknown name. The
* numeric codes are text with three digits (004, not 4); Kosovo has no
* ISO 3166-1 numeric code, so its isoN is empty, and its English name
* carries the footnote mark of the metadata (Kosovo*); Atlantis
* matches no record and is returned unchanged
clear
input strL text
"Czechia"
"Slovaquie"
"DE"
"004"
"Kosovo"
"Atlantis"
end
cconv text, to(iso3) print
cconv text, to(iso3) generate(iso3)
cconv text, to(isoN) generate(isoN)
cconv text, to(name_en) generate(name_en)
list

* if and in are not allowed: to convert a subset, e.g., the first two
* values, convert all of them and replace the subset only
generate strL subset = text
replace subset = iso3 in 1/2
list text subset

* replace converts in place and promotes the storage type as needed:
* the str2 codes become English names (str7), and no value is
* truncated
clear
input str2 text
"DE"
"CZ"
end
cconv text, to(name_en) replace
describe text

* 2. Names in seven languages: any recognized input converts into
* them
clear
input strL text
"Germany"
"Chine"
"United States of America"
end
foreach s in name_cs name_ru name_zh {
    cconv text, to(`s') generate(`s')
}
list

* as input, names in all seven languages are recognized (DEU, CHN,
* JPN, FRA, and EGY); Deutschland would be returned unchanged
clear
input strL text
"Alemania"
"Китай"
"Japonsko"
"法国"
"مصر"
end
cconv text, to(iso3) print

* 3. Accents, padding, and unmatched text: a decomposed accent with
* padding (e + U+0301, a tab), composed and unaccented spellings,
* upper case, an unknown name, an empty string, and the unknown name
* with padding, which it keeps: only the copy that is matched is
* cleaned
clear
input strL text
""
"Côte d'Ivoire"
"Cote d'Ivoire"
"CÔTE D'IVOIRE"
"Atlantis"
""
" Atlantis "
end
replace text = "  Re" + uchar(769) + "union" + char(9) in 1
cconv text, to(iso3) generate(iso3)
list iso3
display "[" iso3[7] "]"

* 4. Metadata and records: __info prints the metadata and the sources,
* and __classification returns the values of one field (250 records)
cconv __info
clear
cconv __classification, to(iso3) generate(iso3)
count

* the complete bundled classification in the data: the other fields
* converted from iso3
local fields iso2 isoN name_en name_fr name_es name_ru name_cs
local fields `fields' name_ar name_zh
foreach s of local fields {
    cconv iso3, to(`s') generate(`s')
}
list if iso3 == "AFG", noobs

* 5. Panel dimensions: ISO 3166-1 alpha-3 codes for the years
* 2000-2020
clear
cconv __classification, to(iso3) generate(iso3)
expand `=(2020 - 2000) + 1'
by iso3, sort: generate year = 2000 + (_n - 1)

* 6. A classification of your own: two records with a field region,
* the metadata, and the sources under the headings Data, Metadata, and
* Sources in the first variable, written to a JSON file with
* pyconvertu __dump, which requires pyconvertu and Python (see
* help pyconvertu); the records are sorted, so AFG comes first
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
tempfile regions
pyconvertu __dump, to(`regions')

* the file is read with from(); __dump prints its records and __info
* its metadata and sources
clear
input strL text
"Czechia"
"AF"
"Atlantis"
"Czech Republic"
" cz "
end
cconv text, to(region) from(`regions') generate(region)
cconv text, to(iso3) from(`regions') generate(iso3)
list
cconv __dump, from(`regions')
cconv __info, from(`regions')

* 7. ISO 3166-1 alpha-3 codes to numeric codes in a dataset (where
* possible); world-d.dta comes with the wbopendata package from SSC,
* which must be installed first (ssc install wbopendata). The World
* Bank codes that are not ISO 3166-1 codes (e.g., CHI, X1) are
* returned unchanged
sysuse world-d, clear
cconv countrycode, to(isoN) generate(isoN)
list countrycode if isoN == countrycode, noobs

* the same conversion in place, and printed instead of written to the
* data
cconv countrycode, to(isoN) replace
sysuse world-d, clear
cconv countrycode, to(isoN) print

* 8. Dotted and dotless i. An earlier, more specific country
* pattern must win over the later pattern for Guinea
clear
input strL text
"Guinea-Bİssau"
"Guinea-Bıssau"
"Guinea"
"İstanbul"
"Istanbul"
end
cconv text, to(iso3) generate(code)
assert code == "GNB" in 1/2
assert code == "GIN" in 3
assert code == text in 4/5
```

The country file has no rule for the city. In a file of your own, the pattern **^istanbul<span>$</span>** matches all four initials. To distinguish *İstanbul* from *Istanbul*, put **^(?-i:İ)stanbul<span>$</span>** first, with a different result. NFC turns **I** followed by U+0307 into **İ**, but **i** followed by U+0307 remains two characters.

## Stored results

`cconv` stores no results in `r()`, `e()`, or `s()`: the result is the new variable of `generate()`, the replaced *varname*, or the printed output. Results that the commands it calls leave in `r()` (e.g., `r(fn)` of `findfile`) are not results of `cconv`, e.g., not counts of converted values; count them in the data instead.

## Warnings and troubleshooting

`cconv` issues no warnings: a value that matches nothing is not an error and is returned unchanged, and a record without the field `to()` or with a pattern that ICU cannot compile is skipped without notice. Invalid input stops it with one of the messages below. All options, including the rule that `generate()` names exactly one new variable, are checked, and the file is read and the result computed, before the data are changed, so after an error the data are left unchanged: no new variable, no added observations (those that `__classification` added before a later error are dropped), and no partial `replace`.

The messages, their meaning, and remedies:

**installing libjson (dependency)**

Not an error. **libjson.mlib** was not found, and `cconv` runs `ssc install libjson`. *Remedy:* none; without an internet connection, install **libjson** from SSC later.

**option to() required**

r(198). A conversion or `__classification` was requested without `to()`. *Remedy:* name the field, e.g., `to(iso3)`.

**must specify either generate, replace, or print option**

r(198). A conversion was requested without `generate()`, `replace`, or `print`. *Remedy:* add one of them.

**must specify either generate or print option**

r(198). `__classification` was requested without `generate()` or `print`. *Remedy:* add one of them.

**must specify either a variable, \_\_classification, \_\_info, or \_\_dump**

r(198). The first argument is neither a variable in the data nor one of the three keywords, e.g., a misspelled variable name. *Remedy:* check the name with `describe`.

**option ... not allowed**

r(198). An option that `cconv` does not have, e.g., a misspelled one; earlier versions ignored it. *Remedy:* check the spelling against [Syntax](#syntax).

**type mismatch**

r(109). The variable to convert is numeric. *Remedy:* convert it with `tostring` or `decode` first.

**variable ... already defined**

r(110). `generate()` names a variable that exists. *Remedy:* choose another name or drop the variable.

**too many variables specified**

r(103). `generate()` names more than one variable, e.g., `generate(iso3 name)`; the data are left unchanged. *Remedy:* name one new variable and call `cconv` once for each field.

**Classification file not found: ...**

r(7102). The file of `from()` does not exist. *Remedy:* check the path.

**Unable to read ...: ...**

r(7102). The file exists but cannot be opened, e.g., for lack of permission (**permission denied**; otherwise the message of Stata follows). *Remedy:* check the file and its permissions.

**Invalid JSON in ...: ...**

r(7102). The file is not valid JSON, is not valid UTF-8, or contains **NaN** or **Infinity**. A file in another encoding, e.g., Latin-1 or Windows-1252, gives **not valid UTF-8** before any other check. `cconv` checks the strings, the values, and the brackets itself and names the problem and its place, e.g., **unterminated string: line 1 column 30**, **invalid escape**, **invalid control character**, **invalid value** (also for **NaN**, **Infinity**, and **-Infinity**), **unexpected \]**, **unexpected end of data**, or **extra data**; a comma or a colon out of place is found by **libjson** and reported as **a comma, colon, or value is missing or misplaced**, without a place. *Remedy:* save the file as UTF-8, or correct it, e.g., with the help of the more detailed message of [`pyconvertu`](https://github.com/econcz/stata-pyconvertu).

**Mapping JSON must be a list of objects**

r(7102). The file is valid JSON but not an array, e.g., a single record. *Remedy:* put the records, the metadata, and the sources into an array.

**JSON file does not contain valid entry/dictionary**

r(7102). With `__info`: the file has no metadata or sources (no object with the key **metadata** or **sources**); with `__dump` or `__classification, print`: it has no records. The same message stands for an unexpected error in Mata. *Remedy:* check the file, e.g., with `type`.

## Limitations

**Custom expressions.** The bundled classification and a file supplied with `from()` use Stata's ICU engine. It has no time limit here. Nested repetitions of a group that can match an empty string can stall even on short inputs. Use a single repetition when possible, for example **^a\*<span>$</span>** to match only a sequence of zero or more letters a. Test new patterns separately on both matches and misses.

- **Patterns, not a dictionary.** The conversion is as good as the regular expressions: a misspelling or a variant they do not cover is returned unchanged, and an ambiguous name goes to the record that takes it (*Korea* gives **KOR**, *Congo* gives **COG**). There is no fuzzy matching and no transliteration (*Chekhiya* is returned unchanged).
- **Current countries only.** The bundled classification is the current ISO 3166-1 list. Names of former countries are returned unchanged (*Czechoslovakia*, *Yugoslavia*, *USSR*) or matched to a current country where a pattern takes them (*East Germany* gives **DEU**); check historical data before converting them.
- **Seven languages.** Names in languages other than the seven (Example 2) are returned unchanged unless a pattern takes their spelling: *Litauen* gives **LTU**, *Deutschland* is returned unchanged.
- **Normalization.** Only NFC and outer whitespace are normalized; inner whitespace, punctuation, and compatibility forms (e.g., full-width letters) are left to the patterns.
- **Regular-expression dialects.** The same pattern can behave differently in ICU (`cconv`), Python's **re** ([`pyconvertu`](https://github.com/econcz/stata-pyconvertu)), PCRE2 (R, Julia), and MATLAB's **regexp**, e.g., **\\b**, **\\u** escapes, word characters, or special case folds. A backreference in a pattern with a case-sensitive group can still differ on **İ**. The portable subset of [Classification](#classification) avoids most of these differences.
- **Long printed lines.** Stata wraps a printed line longer than the line size, so the JSON printed by `__info`, `__dump`, and `__classification` with `print` is split in a log where a value is long (see `print`); the file itself is the reliable copy.
- **Speed.** `cconv` cleans and converts each distinct value once and tries each record on the values that no earlier record matched. With the bundled classification in version 1.2.0, 100,000 observations with five distinct values (*AF*, *Zimbabwe*, *Atlantis*, *Czechia*, and *中国*) take about 0.7 seconds ([`pyconvertu`](https://github.com/econcz/stata-pyconvertu): about 16 seconds), and 100,000 distinct values that match nothing about 98 seconds ([`pyconvertu`](https://github.com/econcz/stata-pyconvertu): about 32 seconds), on Stata 19 MP (macOS arm64); with the shorter patterns of version 1.1.6, the two cases took about 0.3 and 8 seconds. The time grows with the number of distinct values and of records and varies by machine.
- **Lenient parsing.** `cconv` checks the strings, the values, and the brackets of the file itself and leaves the commas and the colons to **libjson**, which accepts a few errors that Python rejects, e.g., a trailing comma in an array (**\[{...},\]**). Check a classification of your own with [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) or another version, which reject them.

## What's new in version 1.2.0

The bundled classification is the updated ISO 3166-1 list with names in seven languages: English, French, Spanish, Russian, Czech, Arabic, and Chinese. Spanish (**name_es**) and Arabic (**name_ar**) are new fields, and the regular expressions now recognize the names in all seven languages, not only the English and French ones: *Alemania*, *Германия*, *Německo*, *ألمانيا*, and *德国* all give **DEU**. The codes are the same, and every English and French name of version 1.1.6 still gives its own record. The file lists four sources.

The patterns use one syntax for all versions: literal characters instead of escapes, **\[0-9\]**, a written-out class instead of **\\W**, and look-aheads that keep names of rivers, gulfs, lakes, and cities from matching (*Niger River* and *Mexico City* are returned unchanged). They give the same results in ICU (`cconv`), in Python's **re** ([`pyconvertu`](https://github.com/econcz/stata-pyconvertu)), in PCRE2 (R, where `perl = TRUE` is always on, and Julia), and in MATLAB and GNU Octave. Five ancillary classifications in the same format (languages, currencies, and three sets of country groups) are shipped with the package; read them with `from()`. The syntax and the options are unchanged.

If `libjson` is missing, `cconv` now installs it from SSC before its Mata code is compiled (since the file of 31 December 2026). Before, the command stopped with **class libjson undefined**, r(3000).

## Changes in versions 1.1.6 and 1.1.4

Version 1.1.6 gave six long country names used by the International Monetary Fund their own codes (e.g., *Mauritania, Islamic Republic of* gives **MRT**), returned the regional aggregate *Sub-Saharan Africa (excluding high income)* unchanged, and narrowed the regular expressions of six countries. Version 1.1.4 matched the four forms of **i** as in [`pyconvertu`](https://github.com/econcz/stata-pyconvertu), also in classes and ranges (*Guinea-Bİssau* gives **GNB**, not **GIN**), no longer counted a combining dot left after NFC as a word character, and translated each rule independently of the other observations, so that **I** has the same result by itself and alongside **İ**.

## Changes in version 1.1.2

Version 1.1.2 (previous release 1.1.0) brings `cconv` in line with [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) 1.4.2 and with the Python, R, Julia, and MATLAB versions and updates the bundled classification:

- every value is matched in NFC and without leading or trailing whitespace (the characters Python's `str.strip()` removes); a value that matches nothing is returned unchanged;
- an empty JSON value is returned as an empty string, not as the two characters **""** kept by **libjson**, and an empty **regex** matches nothing;
- the JSON escapes of every string, keys included, are decoded into UTF-8 (**\\"**, **\\\\**, **\\/**, **\\b**, **\\f**, **\\n**, **\\r**, **\\t**, and backslash-u escapes with surrogate pairs) by `_cconv_unescape()`: in the patterns, so that non-ASCII letters match (`ustrunescape()` read UTF-8 as Latin-1), and in the values, which were returned undecoded (e.g., **\\\\s** for **\\s**); a JSON **null** returns the value itself (was the text **null**), a number, **true**, or **false** is returned as its JSON text, and an object or an array as its compact JSON text, as by [`pyconvertu`](https://github.com/econcz/stata-pyconvertu) (the record was skipped); of two equal keys, the last one counts also when its value is an object or an array; a key spelled with escapes, e.g., **"\\u0072egex"** or **"\\u0078"** for <code>to(<i>x</i>)</code>, is found like the plain key (the record was skipped), and a key **metadata** or **sources** so spelled marks the metadata or the sources, while an escaped U+0000 keeps a key apart (**"x\\u0000"** is not **x**) and stays **\\u0000** in the compact JSON text of an object or an array (e.g., **{"k":"A\\u0000B"}**), as in [`pyconvertu`](https://github.com/econcz/stata-pyconvertu), but is dropped from a string value or a pattern (**"A\\u0000B"** gives **AB**);
- an empty string, the missing value of a string variable, is never matched and stays empty (a pattern such as **^<span>$</span>** filled it);
- a record without the field `to()` is skipped (was an error, **Missing attribute '...' in JSON**, r(7102)), and so is a pattern that ICU cannot compile (it matched every value that reached it); an object with the key **metadata** or **sources** holds the metadata or the sources, and every other object is a record, as in [`pyconvertu`](https://github.com/econcz/stata-pyconvertu);
- `replace` promotes the storage type as `replace` does, never truncating, and `generate()` with `replace` does both;
- an error leaves the data unchanged: the file is read and the result computed before the data are changed, so no new variable (a copy of the input or an empty one), no added observations, and no partial `replace` remain; `generate()` must name exactly one new variable (r(103) before any change; two names left the observations added by `__classification` behind), and `__classification` drops the observations it added if a later step fails; an unknown option is an error (r(198)), not ignored, and a numeric variable is a **type mismatch** (r(109)) with `print` too;
- each distinct value is cleaned and converted once, and each record is tried once, with one call of `ustrregexm()` on the values that no earlier record matched, so each pattern is compiled at most once per call: 100,000 observations with five distinct values take about 0.3 seconds instead of about 80, with the same results;
- a file that cannot be used stops with a specific message, **Classification file not found: ...**, **Unable to read ...: ...**, **Invalid JSON in ...: ...** with the problem and its place, or **Mapping JSON must be a list of objects**, instead of the general **JSON file does not contain valid entry/dictionary**, a message of **libjson**, or a Mata traceback; a file that is not valid UTF-8 stops with **Invalid JSON in ...: not valid UTF-8** (it was read, and its invalid bytes could be stored in the data), and a file that exists but cannot be opened with **Unable to read ...: permission denied** (it said **file not found**);
- `__info`, `__dump`, and `__classification` with `print` print complete JSON in the layout of `json.dump(..., indent=2)`, valid as long as Stata does not wrap a line longer than the line size (**libjson**'s `prettyPrint()` omitted the final bracket or brace, printed an empty string as four quotes, and quoted numbers);
- a classification of your own is written with `pyconvertu __dump, to()` (see [`pyconvertu`](https://github.com/econcz/stata-pyconvertu));
- the bundled classification is the current ISO 3166-1 list with numeric codes as three-digit text (**004**, was **4**), names in English, French, Czech, Russian, and Chinese (was English and French), and seven sources (was two); the regular expressions recognize the codes and the English and French names;
- the help file was rewritten (the installation, the classification format, the stored results, the error messages, the limitations, and the license), and the certification file **cconv_certification.do** was added.

## Author

**Ilya Bolotov**<br>Prague University of Economics and Business<br>Prague, Czech Republic<br>[ilya.bolotov@vse.cz](mailto:ilya.bolotov@vse.cz)

Thanks for citing this software and my works on the topic:

> Bolotov, I. (2025). CCONV: Stata module to convert a string variable to a classification from a built-in or user-defined JSON file using libjson (version 1.2.0). Available from <https://ideas.repec.org/c/boc/bocode/s459544.html>.

## License

`cconv` is free software under the GNU General Public License, version 3; see the file **LICENSE** at <https://github.com/econcz/stata-cconv>. **libjson** is a separate package with its own terms.
