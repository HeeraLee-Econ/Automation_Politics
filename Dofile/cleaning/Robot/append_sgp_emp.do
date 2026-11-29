***********************************************************************
* Automation and Political Behavior
* File   : append_sgp_emp.do
* Purpose: Append Singapore employment data from DOS (2001–2025) and
*          UNIDO (manufacturing only) into a single long panel;
*          merge with industry labels; reshape to wide for use in
*          the shift-share instrument construction
* Input  : Data interim/DOS/sgp_empl2_clean.dta (2001–2007),
*          Data interim/DOS/sgp_empl3_clean.dta (2008–2025),
*          Data interim/UNIDO/sgp_empl.dta (manufacturing),
*          Data interim/newindcode.dta (industry label crosswalk)
* Output : Data cleaned/sgp_empl_long.dta (industry × year, long),
*          Data cleaned/sgp_empl.dta (industry × year, wide),
*          Data cleaned/sgp_empl_mfg.dta (manufacturing only, wide)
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

* ===== 1. Build industry label lookup from IFR crosswalk =====
use "$prof_raw/RobotInd.dta"
keep if newindcode != .
save "$interim/newindcode.dta", replace

* ===== 2. Append all Singapore employment sources =====
use "$interim/DOS/sgp_empl2_clean.dta"       // DOS: 2001–2007
append using "$interim/DOS/sgp_empl3_clean.dta"  // DOS: 2008–2025
append using "$interim/UNIDO/sgp_empl.dta"       // UNIDO manufacturing: 2005+

merge m:1 newindcode using "$interim/newindcode.dta"

br if _merge != 3  // expect only "all industries" and "metal unspecified" rows
keep if _merge == 3
drop _merge

* Restrict to years common across DOS and UNIDO (2005–2023)
keep if year >= 2005 & year <= 2023
keep newindcode year sgp_empl newind
label var sgp_empl "Singapore employment in industry j, year t"

save "$data/sgp_empl_long.dta", replace

* ===== 3. Reshape to wide (industry × year) =====
reshape wide sgp_empl, i(newindcode newind) j(year)

foreach year in 2005 2006 2007 2008 2009 2010 2011 2012 2013 ///
                2014 2015 2016 2017 2018 2019 2020 2021 2022 2023 {
    ren sgp_empl`year' sgp_empj`year'
    label var sgp_empj`year' "Singapore employment in industry j, year `year'"
}

isid newindcode
sort newindcode

save "$data/sgp_empl.dta", replace  // all industries

* Manufacturing only (newindcode 107–119)
keep if newindcode >= 107 & newindcode <= 119
save "$data/sgp_empl_mfg.dta", replace
