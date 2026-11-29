***********************************************************************
* Automation and Political Behavior
* File   : figure_map.do
* Purpose: Produce choropleth maps of robot exposure (X_LD2005_0722),
*          manufacturing share, and conservative vote share at the
*          county (si-gun-gu) level using spmap
* Input  : Data final/Final_president.dta,
*          Map/korea_map.dta, Map/korea_coord.dta
* Output : Figure: Output/figure/0607/map_LD_X_0722.pdf,
*                  map_manufacturing_2007.pdf, map_m_2007.pdf
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data "${main}/Data cleaned"
global interim "${main}/Data interim"
global final "${main}/Data final"
global mapdir "${main}/Map"
global output "${main}/Output"

local mapyear 2007

* ===== 1. Build crosswalk: korea_map polygon IDs to panel regioncode =====
* korea_map.dta has 250 counties; Final_president has 227 (excluding Jeju)
* Basic rule: regioncode = floor(sigungu_cd / 10)
* Exception: counties absorbed into metropolitan cities have sigungu_cd 20 higher → subtract 20
use "$final/Final_president.dta", clear
keep regioncode sido_nm sigungu_nm
duplicates drop
tempfile region_codes
save `region_codes'

use "$mapdir/korea_map.dta", clear
rename sigungu_nm sigungu_nm_map
gen regioncode = floor(sigungu_cd/10)
merge m:1 regioncode using `region_codes', gen(_m1) keep(master match)

* Apply -20 correction for counties with elevated sigungu_cd values
replace regioncode = floor(sigungu_cd/10) - 20 if _m1 == 1
drop _m1

* Fill in sido_nm / sigungu_nm for the -20 corrected observations
preserve
    use `region_codes', clear
    rename sido_nm sido_nm_rc
    rename sigungu_nm sigungu_nm_rc
    tempfile region_codes2
    save `region_codes2'
restore
merge m:1 regioncode using `region_codes2', gen(_m2) keep(master match)
replace sido_nm    = sido_nm_rc    if missing(sido_nm)
replace sigungu_nm = sigungu_nm_rc if missing(sigungu_nm)
drop sido_nm_rc sigungu_nm_rc _m2

* ===== 2. Join map polygons with panel data =====
* joinby duplicates panel rows for counties with multiple polygon entries
* (e.g., 248 matched counties × 6 years = 1,488 rows)
* Unmatched master rows = Jeju (2 counties); fill year with mapyear
joinby regioncode using "$final/Final_president.dta", unmatched(master) _merge(_mj)
replace year = `mapyear' if _mj == 1
drop _mj

cd "$output/figure/0607"

* ===== 3. Prepare spmap coordinate file =====
* Rename columns to spmap convention (_ID, _X, _Y)
capture confirm file "$data/korea_coord_spmap.dta"
if _rc != 0 {
    preserve
        use "$mapdir/korea_coord.dta", clear
        rename id _ID
        rename _x _X
        rename _y _Y
        save "$data/korea_coord_spmap.dta"
    restore
}
local coord "$data/korea_coord_spmap.dta"

* ===== 4. Maps for a single year (mapyear = 2007) =====
preserve
    keep if year == `mapyear'
    drop if inlist(sigungu_cd, 39010, 39020)  // drop Jeju polygon IDs

    * Robot exposure (long-difference 2007-2022): Figure in paper
    spmap X_LD2005_0722 using "`coord'", id(id) ///
        fcolor(Blues) clmethod(quantile) clnumber(5) ///
        legend(position(5) size(*0.8)) ///
        title("", size(medium))
    graph export "map_LD_X_0722.pdf", replace

    * Manufacturing share (2007 baseline)
    spmap manu_share using "`coord'", id(id) ///
        fcolor(Blues) clmethod(quantile) clnumber(5) ///
        legend(position(5) size(*0.8)) ///
        title("", size(medium))
    graph export "map_manufacturing_2007.pdf", replace

    * Conservative vote share (2007 presidential election)
    spmap conserv1_p using "`coord'", id(id) ///
        fcolor(Blues) clmethod(quantile) clnumber(5) ///
        legend(position(5) size(*0.8)) ///
        title("", size(medium))
    graph export "map_m_2007.pdf", replace
restore
