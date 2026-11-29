***********************************************************************
* Automation and Political Behavior
* File   : crosswalk_region.do
* Purpose: Build a county (si-gun-gu) crosswalk file covering all
*          election years (1992-2022), using 2022 county boundaries
*          as the common reference; backfills missing years from X_final.dta
* Input  : Data cleaned/X_final.dta
* Output : Data cleaned/sigungu_code.dta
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

* ===== 1. Extract county list from X_final.dta =====
use "$data/X_final.dta"

keep sido_nm sigungu_nm regioncode year
duplicates drop
tab year  // 1995–2022, 229 counties per year

* ===== 2. Backfill missing election years =====
* 1992 election year is not in X_final; replicate 2022 county boundaries
preserve
    keep if year == 2022
    replace year = 1992
    tempfile y1992
    save `y1992', replace
restore
append using `y1992'

preserve
    keep if year == 2022
    replace year = 1997
    tempfile y1997
    save `y1997', replace
restore
append using `y1997'

preserve
    keep if year == 2022
    replace year = 2002
    tempfile y2002
    save `y2002', replace
restore
append using `y2002'

isid sido_nm sigungu_nm year
sort year sido_nm sigungu_nm

save "$data/sigungu_code.dta", replace
