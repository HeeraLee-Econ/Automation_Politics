***********************************************************************
* Automation and Political Behavior
* File   : merge_robotemp.do
* Purpose: Merge Korean employment shares (COE), Singapore employment
*          (DOS + UNIDO), and IFR robot stocks; construct shift-share
*          robot exposure (X) and instrument (IV) for each cohort;
*          produce stacked short-difference (SD) and long-difference (LD) variables
* Input  : Data cleaned/kor_empl.dta, sgp_empl.dta, IFR_robot.dta
* Output : Data cleaned/X_final.dta
*          (region × year panel, 229 counties × 2007/2012/2017/2022)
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
global prof_raw "${main}/Data raw/professor_raw"

* ===== 1. Merge employment and robot stock data =====
use "$data/kor_empl.dta"

merge m:1 newindcode using "$data/sgp_empl.dta", nogen assert(3)
merge m:1 newindcode using "$data/IFR_robot.dta", nogen assert(3)

* ===== 2. Compute change in robot stock (ΔRobot) for each period =====
foreach ctr in kr sg {
    * Long difference
    gen drobot_`ctr'_0717 = rb_`ctr'2017 - rb_`ctr'2007
    gen drobot_`ctr'_0722 = rb_`ctr'2022 - rb_`ctr'2007

    * Short difference (stacked cohorts)
    gen drobot_`ctr'_0712 = rb_`ctr'2012 - rb_`ctr'2007
    gen drobot_`ctr'_1217 = rb_`ctr'2017 - rb_`ctr'2012
    gen drobot_`ctr'_1722 = rb_`ctr'2022 - rb_`ctr'2017
}

* ===== 3. Stacked SD robot change (assign period shock to cohort base year row) =====
local sd_specs 0712 1217 1722
local sd_bases 2007 2012 2017
local n : word count `sd_specs'

foreach ctr in kr sg {
    gen drobot_`ctr'_SD = .
    forvalues i = 1/`n' {
        local sp : word `i' of `sd_specs'
        local by : word `i' of `sd_bases'
        replace drobot_`ctr'_SD = drobot_`ctr'_`sp' if year == `by'
    }
    label variable drobot_`ctr'_SD "Change in robot stock (`ctr', SD: cohort 2007/2012/2017)"
}

br if drobot_kr_0712 < 0  // flag industries with negative robot stock change

* ===== 4. Shift-share robot exposure (X) and instrument (IV) =====
* X  = Σ_j share2005_ij  × ΔRobot_kr_j / emp_j2005
* IV = Σ_j share95_ij    × ΔRobot_sg_j / sgp_empj2005
local specs  0717   0722   0712   1217   1722
local bases  2007   2007   2007   2012   2017
local n : word count `specs'

foreach base_emp in 2005 {
    forvalues i = 1/`n' {
        local sp : word `i' of `specs'
        local by : word `i' of `bases'

        * X: Korean robot shock, 2005 employment shares and base employment
        gen _term = share`base_emp' * drobot_kr_`sp' / emp_j`base_emp'
        bysort year regioncode: egen _X = total(_term)
        drop _term
        gen X`base_emp'_`sp' = _X if year == `by'
        drop _X

        * IV: Singapore robot shock, 1995 employment shares, 2005 Singapore base employment
        gen _term = share95 * drobot_sg_`sp' / sgp_empj`base_emp'
        bysort year regioncode: egen _IV = total(_term)
        drop _term
        gen IV`base_emp'_`sp' = _IV if year == `by'
        drop _IV

        label variable X`base_emp'_`sp'  "Robot exposure X (2005 base, `sp')"
        label variable IV`base_emp'_`sp' "Shift-share IV (2005 base, Singapore, `sp')"
    }
}

* ===== 5. Collapse to region × year (remove within-region industry duplication) =====
duplicates drop year regioncode, force
keep if year == 2007 | year == 2012 | year == 2017 | year == 2022

* ===== 6. Stacked SD variable (stack the three cohort shocks into one column) =====
foreach base_emp in 2005 {
    gen X_SD`base_emp' = .
    replace X_SD`base_emp' = X`base_emp'_0712 if !missing(X`base_emp'_0712)
    replace X_SD`base_emp' = X`base_emp'_1217 if !missing(X`base_emp'_1217)
    replace X_SD`base_emp' = X`base_emp'_1722 if !missing(X`base_emp'_1722)

    gen IV_SD`base_emp' = .
    replace IV_SD`base_emp' = IV`base_emp'_0712 if !missing(IV`base_emp'_0712)
    replace IV_SD`base_emp' = IV`base_emp'_1217 if !missing(IV`base_emp'_1217)
    replace IV_SD`base_emp' = IV`base_emp'_1722 if !missing(IV`base_emp'_1722)

    label variable X_SD`base_emp'  "Robot exposure X (stacked SD, 2005 base)"
    label variable IV_SD`base_emp' "Shift-share IV (stacked SD, 2005 base, Singapore)"
}

* Rename long-difference variables for clarity
foreach base_emp in 2005 {
    rename X`base_emp'_0717  X_LD`base_emp'_0717
    rename X`base_emp'_0722  X_LD`base_emp'_0722
    rename IV`base_emp'_0717 IV_LD`base_emp'_0717
    rename IV`base_emp'_0722 IV_LD`base_emp'_0722

    label variable X_LD`base_emp'_0717  "Robot exposure X LD (2007→2017, 2005 base)"
    label variable X_LD`base_emp'_0722  "Robot exposure X LD (2007→2022, 2005 base)"
    label variable IV_LD`base_emp'_0717 "Shift-share IV LD (2007→2017, 2005 base, Singapore)"
    label variable IV_LD`base_emp'_0722 "Shift-share IV LD (2007→2022, 2005 base, Singapore)"
}

* ===== 7. Verify uniqueness and save =====
isid newindcode year regioncode

keep year regioncode sido_nm sigungu_nm ///
    X_LD2005_0717 IV_LD2005_0717 X_LD2005_0722 IV_LD2005_0722 ///
    X2005_0712 IV2005_0712 X2005_1217 IV2005_1217 X2005_1722 IV2005_1722 ///
    X_SD2005 IV_SD2005

duplicates drop year regioncode, force
tab year  // 229 counties per year

isid year regioncode
save "$data/X_final.dta", replace
