***********************************************************************
* Automation and Political Behavior
* File   : clean_manu.do
* Purpose: Compute manufacturing employment share (manu_share) and
*          manufacturing establishment share (manu_share2) from COE data;
*          used as a robustness control variable
* Input  : Data interim/COE_empl_control.dta
* Output : Data cleaned/manu_control.dta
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

* ===== 1. Load establishment employment panel =====
use "$interim/COE_empl_control.dta"

keep year regioncode newindcode emp_ijt firm sido_nm sigungu_nm newind emp_it

isid year regioncode newindcode

keep if year >= 1997

tab year

* ===== 2. Compute manufacturing share =====
* Manufacturing industries: newindcode 107–119
gen is_mfg = (newindcode >= 107 & newindcode <= 119)

* Manufacturing employment share
bysort year regioncode: egen mfg_emp = total(emp_ijt * is_mfg)
gen manu_share = mfg_emp / emp_it
drop mfg_emp
assert manu_share >= 0 & manu_share <= 1 & manu_share != .

* Manufacturing establishment share (alternative measure)
bysort year regioncode: egen mfg_firm = total(firm * is_mfg)
bysort year regioncode: egen firm_it  = total(firm)
gen manu_share2 = mfg_firm / firm_it
assert manu_share2 >= 0 & manu_share2 <= 1 & manu_share2 != .
drop mfg_firm

keep year regioncode sido_nm sigungu_nm manu_share manu_share2

duplicates drop year sido_nm regioncode, force
isid year regioncode
tab year

sort regioncode year
save "$data/manu_control.dta", replace
