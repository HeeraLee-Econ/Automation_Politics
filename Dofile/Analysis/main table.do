***********************************************************************
* Automation and Political Behavior
* File   : main table.do
* Purpose: Run OLS, region FE, and FE-IV regressions for main results
*          (turnout and conservative two-party vote share); heterogeneity
*          analysis by immigrant share and manufacturing share
* Input  : Data final/Final_president.dta
* Output : Table 1 (Panel A/B/C), Table 2 (with controls),
*          Table 3 (heterogeneity), and supplemental table including minor parties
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

* ===== 1. Load final panel and define globals =====
use "$final/Final_president.dta"

tab year  // 2007, 2012, 2017, 2022

sort regioncode year
xtset regioncode year

gen migra_share = pop_migra / pop  // positive = net in-migration; negative = net out-migration
bysort regioncode (year): gen SD_migra = migra_share[_n+1] - migra_share  // 2012 share - 2007 share

order year regioncode sido_nm sigungu_nm
global fixed   i.year
global control aged_share college_share
global additional immi_share manu_share migra_share

encode sido_nm, generate(sido_id)

gen sample = 1 if year >= 2007 & year <= 2017

* ===== 2. Heterogeneity dummies (above/below median 2007 value) =====
* Immigrant share
qui summarize immi_share if year == 2007, detail
scalar median_2007 = r(p50)
gen high_temp = (immi_share >= median_2007) if year == 2007
bysort regioncode: egen high_immi = max(high_temp)
drop high_temp

* Manufacturing share
qui summarize manu_share if year == 2007, detail
scalar median_2007 = r(p50)
gen high_temp = (manu_share >= median_2007) if year == 2007
bysort regioncode: egen high_manu = max(high_temp)
drop high_temp

* Net migration rate
qui summarize migra_share if year == 2007, detail
scalar median_2007 = r(p50)
gen high_temp = (migra_share >= median_2007) if year == 2007
bysort regioncode: egen high_migra = max(high_temp)
drop high_temp

* ===== 3. Summary statistics =====
log using "$log/main_table.smcl", replace

local outvars SD_turnout SD_conserv1_p
local xvars   X_SD2005 IV_SD2005
local controls aged_share college_share

estpost summarize `outvars' `xvars' `controls' if sample == 1
esttab using "$table/summary.csv", ///
    title("Summary Statistics") ///
    cells("mean(fmt(3)) sd(fmt(3)) min(fmt(3)) max(fmt(3)) count(fmt(0))") ///
    collabels("Mean" "SD" "Min" "Max" "N") replace

* ===== 4. Table 1: Main regressions (without additional controls) =====
est clear

* Panel A: OLS (no fixed effects) — Table 1 Panel A
xi: reg SD_turnout X_SD2005 if sample == 1, vce(cluster regioncode)
est store ols1

xi: reg SD_conserv1_p X_SD2005 if sample == 1, vce(cluster regioncode)
est store ols2

esttab ols* using "$table/main1.csv", replace ///
    mtitles("Turnout" "Conservatism") ///
    mgroups("Panel A: OLS", pattern(1 0)) ///
    stats(N r2, fmt(0 3) labels("Observations" "R-squared")) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* Panel B: FE (region FE + year FE, no controls) — Table 1 Panel B
xi: xtivreg2 SD_turnout $fixed X_SD2005 if sample == 1, ///
    cluster(regioncode) robust first fe
est store fixed1

xi: xtivreg2 SD_conserv1_p $fixed X_SD2005 if sample == 1, ///
    cluster(regioncode) robust first fe
est store fixed2

esttab fixed1 fixed2 using "$table/main1.csv", ///
    append mgroups("Panel B: Fixed Effects", pattern(1 0)) ///
    stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* Panel C: FE-IV (main specification) — Table 1 Panel C
* Instrument: 1995 employment shares × Singapore IFR robot changes
xi: xtivreg2 SD_turnout $fixed (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m1

xi: xtivreg2 SD_conserv1_p $fixed (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m2

esttab m* using "$table/main1.csv", ///
    append ///
    mgroups("Panel C: FE-IV", pattern(1 0)) ///
    stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* ===== 5. Table 2: FE-IV with baseline controls =====
est clear

* Main specification with controls — Table 2, columns (1)-(2)
xi: xtivreg2 SD_turnout $fixed $control (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m1

xi: xtivreg2 SD_conserv1_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m2

* Competitive regions only (neither party consistently above 55%) — Table 2, columns (3)-(4)
xi: xtivreg2 SD_turnout $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & dum_competitive1 == 1, ///
    cluster(regioncode) robust first fe
est store m4

xi: xtivreg2 SD_conserv1_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & dum_competitive1 == 1, ///
    cluster(regioncode) robust first fe
est store m5

esttab m* using "$table/main2.csv", ///
    replace ///
    mgroups("Table 2: FE-IV with controls", pattern(1 0)) ///
    stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* ===== 6. Table 3: Heterogeneity analysis =====
* --- By immigrant share ---
est clear

xi: xtivreg2 SD_turnout $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_immi == 1, ///
    cluster(regioncode) robust first fe
est store m1

xi: xtivreg2 SD_conserv1_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_immi == 1, ///
    cluster(regioncode) robust first fe
est store m2

xi: xtivreg2 SD_turnout $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_immi == 0, ///
    cluster(regioncode) robust first fe
est store m3

xi: xtivreg2 SD_conserv1_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_immi == 0, ///
    cluster(regioncode) robust first fe
est store m4

esttab m* using "$table/hetero.csv", ///
    replace ///
    mgroups("Table 3: Heterogeneity by immigrant share", pattern(1 0)) ///
    stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* --- By manufacturing share --- (Table 3 continued)
est clear

xi: xtivreg2 SD_turnout $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_manu == 1, ///
    cluster(regioncode) robust first fe
est store m1

xi: xtivreg2 SD_conserv1_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_manu == 1, ///
    cluster(regioncode) robust first fe
est store m2

xi: xtivreg2 SD_turnout $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_manu == 0, ///
    cluster(regioncode) robust first fe
est store m4

xi: xtivreg2 SD_conserv1_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & high_manu == 0, ///
    cluster(regioncode) robust first fe
est store m5

esttab m* using "$table/hetero.csv", ///
    append ///
    mgroups("Table 3: Heterogeneity by manufacturing share", pattern(1 0)) ///
    stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

* ===== 7. Supplemental: conservative two-party vote share including minor parties =====
est clear

xi: xtivreg2 SD_turnout $fixed (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m1

xi: xtivreg2 SD_conserv2_p $fixed (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m2

xi: xtivreg2 SD_conserv2_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1, ///
    cluster(regioncode) robust first fe
est store m3

* Competitive regions only (minor parties included in party classification)
xi: xtivreg2 SD_conserv2_p $fixed (X_SD2005 = IV_SD2005) if sample == 1 & dum_competitive2 == 1, ///
    cluster(regioncode) robust first fe
est store m4

xi: xtivreg2 SD_conserv2_p $fixed $control (X_SD2005 = IV_SD2005) if sample == 1 & dum_competitive2 == 1, ///
    cluster(regioncode) robust first fe
est store m5

esttab m*, stats(N r2 cdf widstat arf arfp, fmt(0 3)) ///
    b(%8.3f) se(%8.3f) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label nogap

log close
