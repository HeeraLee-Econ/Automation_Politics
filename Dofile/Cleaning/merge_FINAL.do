***********************************************************************
* Automation and Political Behavior
* File   : merge_FINAL.do
* Purpose: Merge all cleaned data sources (outcome Y, treatment X,
*          manufacturing X version, control variables) into the
*          final panel dataset used in all regressions
* Input  : Data cleaned/X_final.dta, Y_final.dta, X_final_mfg.dta,
*          Data cleaned/demoshare_control.dta, immi_control.dta,
*          manu_control.dta, migration_control.dta
* Output : Data final/Final_president.dta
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

* ===== 1. Build control variable file =====
use "$data/demoshare_control.dta"

merge m:1 regioncode year using "$data/immi_control.dta"
drop _merge

merge m:1 regioncode year using "$data/manu_control.dta"
tab year if _merge != 3
keep if _merge == 3
drop _merge
tab year

merge m:1 regioncode year using "$data/migration_control.dta"
tab year if _merge == 2  // years outside sample range (pre-2000) + 2 Jeju obs per year after 2007
keep if _merge == 3
drop _merge

tab year
save "$data/control_clean.dta", replace

* ===== 2. Merge treatment (X), outcome (Y), and controls =====
use "$data/X_final.dta", clear

merge m:1 regioncode year using "$data/Y_final.dta"
drop _merge

* Manufacturing-only robot exposure variable
merge m:1 regioncode year using "$data/X_final_mfg.dta"
tab year if _merge == 1
drop _merge

merge m:1 regioncode year using "$data/control_clean.dta"
tab year if _merge == 2
tab year if _merge == 1

keep if _merge == 3 | _merge == 1
drop _merge
tab year  // unbalanced panel before sample restriction

* ===== 3. Sample restriction: exclude Jeju =====
* Jeju and Seogwipo are excluded throughout — no IFR robot data coverage
drop if sido_nm == "제주특별자치도"
tab year

* Final panel: 227 counties (si-gun-gu) × 1997, 2002, 2007, 2012, 2017, 2022
save "$final/Final_president.dta", replace
