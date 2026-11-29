***********************************************************************
* Automation and Political Behavior
* File   : clean_immi.do
* Purpose: Construct the immigrant share control variable
*          (foreign resident share = immi0 / population) from KOSIS data;
*          used both as a robustness control and for heterogeneity analysis
* Input  : Data raw/professor_raw/KOREA_immigration.dta
* Output : Data cleaned/immi_control.dta
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data "${main}/Data cleaned"
global prof_raw "${main}/Data raw/professor_raw"

* ===== 1. Load and clean immigration data =====
use "$prof_raw/KOREA_immigration.dta"

tab year  // no Jeju

ren region sigungu_nm

* Standardize province names to match county code crosswalk
replace sido_nm = "강원도"  if sido_nm == "강원특별자치도"
replace sido_nm = "전라북도" if sido_nm == "전북특별자치도"

tab year  // 226 counties per year

merge m:1 year sido_nm sigungu_nm using "$data/sigungu_code.dta"
tab year if _merge != 3
keep if _merge == 3
drop _merge

keep year sigungu_id sido_nm sigungu_nm pop immi0 regioncode
sort year regioncode

label var immi0 "Total foreign residents (naturalized + non-naturalized + children)"

* ===== 2. Immigrant share =====
gen immi_share = immi0 / pop
label variable immi_share "Foreign resident share (immi0 / pop)"

assert immi_share >= 0 & immi_share <= 1 if !missing(immi_share)
sum immi_share

drop pop immi0
tab year

save "$data/immi_control.dta", replace
