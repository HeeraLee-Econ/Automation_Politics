***********************************************************************
* Automation and Political Behavior
* File   : clean_IFR.do
* Purpose: Clean IFR operational robot stock data for Korea and Singapore;
*          allocate unclassified robots (industry code 300) to industries
*          proportionally; reshape to industry-level panel
* Input  : Data raw/professor_raw/IFR2023_industry.dta,
*          Data raw/professor_raw/RobotInd.dta (industry crosswalk)
* Output : Data interim/IFR/IFR_long.dta, IFR_wide.dta (interim),
*          Data cleaned/IFR_robot.dta, IFR_robot_mfg.dta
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

* ===== 1. Load and filter IFR data =====
use "$prof_raw/IFR2023_industry.dta"

merge m:1 industry using "$prof_raw/RobotInd.dta"
tab _merge  // all matched
drop _merge

compress
destring newindcode, replace
drop delivered  // use operational stock only

keep if country == "Singapore" | country == "Rep. of Korea"
keep if year >= 2005

* newindcode: 100 = all industries, 200 = metal unspecified, 300 = unspecified
tab newindcode, m
drop if newindcode == . | newindcode == 100 | newindcode == 200

* Total operational stock (including unclassified) per year-country
bysort year country: egen tot_opstock = total(op_stock)

sort country year newindcode
tab newindcode  // verify equal number of observations per industry
tab year
tab year country  // should be 20 observations per cell including unspecified

* ===== 2. Identify unclassified robots (newindcode == 300) =====
gen is_unclas = (newindcode == 300)

bysort year country: egen tot_unclas = total(op_stock * is_unclas)
label variable tot_unclas "Total unclassified op_stock (industry code 300)"

* ===== 3. Classified stock (excluding unspecified) =====
bysort year country: egen classified_opstock = total(op_stock * (is_unclas == 0))
label variable classified_opstock "Total classified op_stock (excluding code 300)"

* ===== 4. Drop unclassified rows (kept above only for aggregation) =====
sort country year newindcode
order year country industrycode industry newind newindcode countrycode op_stock ///
    tot_opstock is_unclas tot_unclas classified_opstock

* ===== 5. Industry share within classified stock =====
gen ind_share_opstock = op_stock / classified_opstock if newindcode != 300
label variable ind_share_opstock "Industry share of classified op_stock"

sort country year newindcode

* ===== 6. Allocate unclassified robots proportionally =====
* Final operational stock = observed + (unclassified total × industry share)
gen final_opstock = op_stock + (tot_unclas * ind_share_opstock) if newindcode != 300
label variable final_opstock "Final op_stock after proportional allocation of unclassified"

sort year country newindcode
drop if newindcode == 300

* ===== 7. Reshape to wide by country, then wide by year =====
drop country industrycode industry op_stock tot_opstock tot_unclas ///
    classified_opstock ind_share_opstock is_unclas

reshape wide final_opstock, i(year newindcode newind) j(countrycode) string
save "$interim/IFR/IFR_long.dta", replace

rename final_opstockKR rb_kr
rename final_opstockSG rb_sg

reshape wide rb_kr rb_sg, i(newindcode newind) j(year)
save "$interim/IFR/IFR_wide.dta", replace
save "$data/IFR_robot.dta", replace

* ===== 8. Manufacturing-only version (newindcode 107–119) =====
* Unclassified robots are NOT reallocated in this version
use "$prof_raw/IFR2023_industry.dta", clear
    merge m:1 industry using "$prof_raw/RobotInd.dta"
    drop _merge
    compress
    destring newindcode, replace
    drop delivered

    keep if country == "Singapore" | country == "Rep. of Korea"
    keep if year >= 2005

    keep if (newindcode >= 107 & newindcode <= 119)  // manufacturing industries only

    drop country industrycode industry
    reshape wide op_stock, i(year newindcode newind) j(countrycode) string
    save "$interim/IFR/IFR_long_mfg.dta", replace

    rename op_stockKR rb_kr_manu
    rename op_stockSG rb_sg_manu
    reshape wide rb_kr_manu rb_sg_manu, i(newindcode newind) j(year)
    save "$interim/IFR/IFR_wide_mfg.dta", replace
    save "$data/IFR_robot_mfg.dta", replace
