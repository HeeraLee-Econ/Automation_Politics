***********************************************************************
* Automation and Political Behavior
* File   : robust.do
* Purpose: Robustness checks — first-stage validation, pre-trend tests,
*          and regressions with additional controls (immigrant share,
*          manufacturing share, net migration rate, pre-trend outcomes)
* Input  : Data final/Final_president.dta
* Output : Table A1 (first stage), Table A2 (pre-trend), Table A3 (robustness)
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data    "${main}/Data cleaned"
global interim "${main}/Data interim"
global final   "${main}/Data final"
global table   "${main}/Output/Table"
global figure  "${main}/Output/Figure"
global log     "${main}/Output/Log"

* ===== 1. Load data and define globals =====
use "$final/Final_president.dta"

gen migra_share = pop_migra / pop

global fixed    i.year
global control  aged_share college_share
global additional immi_share manu_share migra_share

* ===== 2. Pre-trend variables =====
* For each outcome, construct the prior-cohort SD value as a pre-trend control
foreach v in SD_conserv1_p SD_conserv2_p SD_turnout {
    bysort regioncode (year): gen pre_`v' = `v'[_n-1]
    label variable pre_`v' "Pre-trend `v': prior-cohort SD value"
}

log using "$log/robust.smcl", replace

gen sample = (year >= 2007 & year <= 2017)

* ===== 3. Table A1: First-stage regressions =====
est clear

* Region FE only
xtreg X_SD2005 IV_SD2005 if sample == 1, cluster(regioncode) fe
est store fir1

* Region FE + year FE
xtreg X_SD2005 IV_SD2005 $fixed if sample == 1, cluster(regioncode) fe
est store fir2

* Region FE + year FE + baseline controls
xtreg X_SD2005 IV_SD2005 $fixed $control if sample == 1, cluster(regioncode) fe
est store fir3

esttab fir* using "$table/valid_first.csv", replace ///
    mtitles("(1)" "(2)" "(3)") ///
    mgroups("First-stage: robot exposure on shift-share IV", pattern(1 0)) ///
    stats(N F r2, fmt(0 3) labels("Observations" "F-statistics" "R-squared")) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* ===== 4. Table A2: Pre-trend tests =====
* Regress prior-period outcome changes on the instrument (year 2007 cohort only)
est clear

reg pre_SD_turnout IV_SD2005 if year == 2007, cluster(regioncode)
est store m1

reg pre_SD_conserv1_p IV_SD2005 if year == 2007, cluster(regioncode)
est store m2

reg pre_SD_turnout IV_SD2005 $control if year == 2007, cluster(regioncode)
est store m3

reg pre_SD_conserv1_p IV_SD2005 $control if year == 2007, cluster(regioncode)
est store m4

esttab m* using "$table/valid_pretrend.csv", replace ///
    mtitles("(1)" "(2)" "(3)" "(4)") ///
    mgroups("Pre-trend test: instrument on prior-period outcome change", pattern(1 0)) ///
    stats(N F r2, fmt(0 3) labels("Observations" "F-statistics" "R-squared")) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* ===== 5. Table A3: Robustness — additional controls =====
est clear

* Baseline controls + additional controls (immigrant share, manufacturing share, migration rate)
xi: xtivreg2 SD_turnout $fixed $control $additional (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m1

xi: xtivreg2 SD_conserv1_p $fixed $control $additional (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m2

* Additional controls + pre-trend outcome control
xi: xtivreg2 SD_turnout $fixed $control $additional pre_SD_turnout (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m3

xi: xtivreg2 SD_conserv1_p $fixed $control $additional pre_SD_conserv1_p (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m4

esttab m* using "$table/robust_addtional.csv", replace ///
    mtitles("(1)" "(2)" "(3)" "(4)") ///
    mgroups("Table A3: Robustness — additional controls", pattern(1 0)) ///
    stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

log close
