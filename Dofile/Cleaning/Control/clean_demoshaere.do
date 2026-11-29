***********************************************************************
* Automation and Political Behavior
* File   : clean_demoshaere.do
* Purpose: Clean demographic control variables — share of population
*          aged 65+ and share college-educated — from KOSIS data
* Input  : Data raw/professor_raw/sigungu1.dta
* Output : Data cleaned/demoshare_control.dta
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data "${main}/Data cleaned"
global prof_raw "${main}/Data raw/professor_raw"

* ===== 1. Load and clean demographic data =====
use "$prof_raw/sigungu1.dta"

tab year  // no Jeju; Sejong present

ren region sigungu_nm
tab sigungu_nm

drop college1 college2 college0

* Standardize province names to match the county code crosswalk
replace sido_nm = "강원도"  if sido_nm == "강원특별자치도"
replace sido_nm = "전라북도" if sido_nm == "전북특별자치도"

* Gunwi-gun was reclassified from Daegu Metro City back to North Gyeongsang Province
* for pre-2022 boundary consistency; keeps the pre-annexation administrative unit
replace sido_nm = "경상북도" if sigungu_nm == "군위군" & sido_nm == "대구광역시"

* ===== 2. Merge county codes =====
merge m:1 year sido_nm sigungu_nm using "$data/sigungu_code.dta"
tab year if _merge != 3
keep if _merge == 3
drop _merge

ren pop65 aged_share
ren college_final college_share

* Convert from percentage points to proportions (0–1)
replace aged_share   = aged_share   / 100
replace college_share = college_share / 100

label var aged_share   "Share of population aged 65 and above"
label var college_share "Share of college-educated population"

tab year

save "$data/demoshare_control.dta", replace
