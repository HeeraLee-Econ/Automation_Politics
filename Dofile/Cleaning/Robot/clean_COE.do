***********************************************************************
* Automation and Political Behavior
* File   : clean_COE.do
* Purpose: Clean Korean establishment employment data (COE / 사업체노동력조사);
*          fill zero employment for missing region-industry-year cells;
*          compute 1995 and 2005 base-year employment shares for
*          the shift-share instrument (IV uses 1995 shares; X uses 2005 shares)
* Input  : Data raw/professor_raw/employmentCOE.dta
* Output : Data interim/COE_empl_control.dta (panel, region × industry × year),
*          Data cleaned/kor_empl.dta (all industries),
*          Data cleaned/kor_empl_mfg.dta (manufacturing only, newindcode 107–119)
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data "${main}/Data cleaned"
global interim "${main}/Data interim"
global prof_raw "${main}/Data raw/professor_raw"

* ===== 1. Load and filter =====
use "$prof_raw/employmentCOE.dta"

tab newindcode  // keep newindcode 101–119
keep if newindcode >= 101 & newindcode <= 119
drop if year < 1995
drop fullempl partempl

replace allempl = allempl / 1000  // convert to thousands

tab newindcode year

* ===== 2. Fill zero employment for missing region–industry–year cells =====
* Some region-industry combinations have no establishments; explicitly fill with 0

* Save lookup tables for region and industry labels
preserve
    keep regioncode sido_nm sigungu_nm
    duplicates drop
    isid regioncode
    tempfile region_lut
    save `region_lut'
restore

preserve
    keep newindcode newind
    duplicates drop
    isid newindcode
    tempfile ind_lut
    save `ind_lut'
restore

fillin year regioncode newindcode  // create all year × region × industry cells

foreach var of varlist allempl firm {
    replace `var' = 0 if _fillin == 1
}

quietly count if _fillin == 1
di "Cells filled with zero: " r(N) " (" %4.1f r(N)/_N*100 "% of total)"

drop sido_nm sigungu_nm newind
merge m:1 regioncode using `region_lut', nogen assert(3)
merge m:1 newindcode  using `ind_lut',   nogen assert(3)

* Verify: 19 industries × 229 regions per year
preserve
    bysort year regioncode: gen n_ind = _N
    assert n_ind == 19
    bysort year regioncode: keep if _n == 1
    bysort year: gen n_region = _N
    assert n_region == 229
restore

* ===== 3. Construct employment totals at region, industry, and cell level =====
rename allempl emp_ijt
label variable emp_ijt "Employment in region i, industry j, year t"

bysort regioncode year: egen emp_it = total(emp_ijt)
label variable emp_it "Total employment in region i, year t"

bysort newindcode year: egen emp_jt = total(emp_ijt)
label variable emp_jt "Total employment in industry j, year t"

save "$interim/COE_empl_control.dta", replace

* ===== 4. Base-year employment (1995 for IV; 2005 for X) =====
foreach yr in 1995 2005 {
    preserve
        keep if year == `yr'
        keep regioncode newindcode emp_ijt emp_it emp_jt
        rename emp_ijt emp_ij`yr'
        rename emp_it  emp_i`yr'
        rename emp_jt  emp_j`yr'
        tempfile base`yr'
        save `base`yr''
    restore
    merge m:1 regioncode newindcode using `base`yr'', nogen assert(3)
    label variable emp_ij`yr' "Employment in region i, industry j, year `yr'"
    label variable emp_i`yr'  "Total employment in region i, year `yr'"
    label variable emp_j`yr'  "Total employment in industry j, year `yr'"
}

* ===== 5. Employment shares for shift-share instrument =====
* 1995 shares — used in IV construction
count if emp_i1995 == 0  // Ulsan Buk-gu has zero total employment in 1995
count if missing(emp_i1995)
gen share95 = emp_ij1995 / emp_i1995
replace share95 = 0 if emp_i1995 == 0  // set share to 0 when denominator is 0 (confirmed in KOSIS)
label variable share95 "Employment share (1995 base): emp_ij1995 / emp_i1995"

* 2005 shares — used in X (treatment) construction
count if emp_i2005 == 0
count if missing(emp_i2005)
gen share2005 = emp_ij2005 / emp_i2005
replace share2005 = 0 if emp_i2005 == 0
label variable share2005 "Employment share (2005 base): emp_ij2005 / emp_i2005"

drop _fillin emp_ijt emp_it emp_jt

sort year regioncode newindcode
save "$data/kor_empl.dta", replace

* ===== 6. Manufacturing-only version (newindcode 107–119) =====
use "$interim/COE_empl_control.dta", clear

keep if newindcode >= 107 & newindcode <= 119

rename emp_ijt emp_ijt_manu
label variable emp_ijt_manu "Manufacturing employment in region i, industry j, year t"

drop emp_jt

bysort newindcode year: egen emp_jt_manu = total(emp_ijt_manu)
label variable emp_jt_manu "Total manufacturing employment in industry j, year t"

foreach yr in 1995 2005 {
    preserve
        keep if year == `yr'
        keep regioncode newindcode emp_ijt_manu emp_it emp_jt_manu
        rename emp_ijt_manu emp_ij`yr'_manu
        rename emp_it       emp_i`yr'  // total employment (all industries) as denominator
        rename emp_jt_manu  emp_j`yr'_manu
        tempfile basemfg`yr'
        save `basemfg`yr''
    restore
    merge m:1 regioncode newindcode using `basemfg`yr'', nogen assert(3)
    label variable emp_ij`yr'_manu "Manufacturing employment in region i, industry j, year `yr'"
    label variable emp_i`yr'       "Total employment in region i, year `yr' (all industries)"
    label variable emp_j`yr'_manu  "Total manufacturing employment in industry j, year `yr'"
}

* 1995 manufacturing shares for IV
count if emp_i1995 == 0
count if missing(emp_i1995)
gen share95_manu = emp_ij1995_manu / emp_i1995
replace share95_manu = 0 if emp_i1995 == 0
label variable share95_manu "Manufacturing employment share (1995 base): emp_ij1995_manu / emp_i1995"

* 2005 manufacturing shares for X
count if emp_i2005 == 0
count if missing(emp_i2005)
gen share2005_manu = emp_ij2005_manu / emp_i2005
replace share2005_manu = 0 if emp_i2005 == 0
label variable share2005_manu "Manufacturing employment share (2005 base): emp_ij2005_manu / emp_i2005"

drop _fillin

sort year regioncode newindcode
save "$data/kor_empl_mfg.dta", replace
