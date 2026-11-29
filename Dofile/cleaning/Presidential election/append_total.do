***********************************************************************
* Automation and Political Behavior
* File   : append_total.do
* Purpose: Append cleaned election files for all 7 presidential elections
*          (1992–2022); construct conservative and liberal vote counts
*          for two versions (major-party only; major + minor parties);
*          compute conservative two-party vote share and turnout;
*          build LD and stacked SD outcome differences
* Input  : Data cleaned/[year]president_clean.dta (all 7 years)
*          Data cleaned/sigungu_code.dta
* Output : Data cleaned/Y_final.dta
*          (region × year panel, 229 counties × 7 election years)
*          Variables: conserv1_p, conserv2_p, turnout (levels and SD/LD diffs)
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main   "/ENTER_YOUR_PROJECT_PATH"
global data   "${main}/Data cleaned"
global interim "${main}/Data interim"
global final  "${main}/Data final"
global prof_raw "${main}/Data raw/professor_raw"

* ===== 1. Append all election years =====
use "$data/2007president_clean.dta"

append using "$data/1992president_clean.dta"
append using "$data/1997president_clean.dta"
append using "$data/2002president_clean.dta"
append using "$data/2012president_clean.dta"
append using "$data/2017president_clean.dta"
append using "$data/2022president_clean.dta"

tab year

* ===== 2. Merge county codes =====
merge m:1 sido_nm sigungu_nm year using "$data/sigungu_code.dta"

/*
tab year if _merge==2  // years without a presidential election
tab year if _merge==3
*/

keep if _merge==3
drop _merge
tab year  // 229 counties

isid regioncode year

save "$interim/PresiE/president_append.dta", replace

* ===== 3. Compute turnout =====
gen turnout = 투표수 / 선거인수  // 1 - turnout = abstention rate

* ===== 4. Map parties to conservative and liberal vote counts =====
* Party blocs by election year:
* 1992: 민주자유당 (conservative), 민주당 (liberal), 통일국민당/신정당 (conservative minor), 무소속백기완 (liberal minor)
* 1997: 한나라당 (conservative), 새정치국민회의 (liberal), 국민신당 (conservative minor), 건설국민승리 (liberal minor)
* 2002: 한나라당 (conservative), 새천년민주당 (liberal), 민주노동당 (liberal minor)
* 2007: 한나라당 (conservative), 대통합민주신당 (liberal), 무소속이회창 (conservative minor), 민주노동당/창조한국당 (liberal minor)
* 2012: 새누리당 (conservative), 민주통합당 (liberal)
* 2017: 자유한국당 (conservative), 더불어민주당 (liberal), 바른정당/국민의당 (conservative minor), 정의당 (liberal minor)
* 2022: 국민의힘 (conservative), 더불어민주당 (liberal), 정의당 (liberal minor)

order sido_nm sigungu_nm year 선거인수 투표수 유효투표수 무효투표 기권

*---------------------------------------------------------------------
* Version 1: Major parties only (conservative two-party vote share)
*---------------------------------------------------------------------
* Liberal (Democratic) party bloc
gen liberal1_st = 0
replace liberal1_st = cond(missing(민주당), 0, 민주당)                   if year == 1992
replace liberal1_st = cond(missing(새정치국민회의), 0, 새정치국민회의)   if year == 1997
replace liberal1_st = cond(missing(새천년민주당), 0, 새천년민주당)       if year == 2002
replace liberal1_st = cond(missing(대통합민주신당), 0, 대통합민주신당)   if year == 2007
replace liberal1_st = cond(missing(민주통합당), 0, 민주통합당)           if year == 2012
replace liberal1_st = cond(missing(더불어민주당), 0, 더불어민주당)       if inlist(year, 2017, 2022)

* Conservative party bloc
gen conserv1_st = 0
replace conserv1_st = cond(missing(민주자유당), 0, 민주자유당)   if year == 1992
replace conserv1_st = cond(missing(한나라당), 0, 한나라당)       if inlist(year, 1997, 2002, 2007)
replace conserv1_st = cond(missing(새누리당), 0, 새누리당)       if year == 2012
replace conserv1_st = cond(missing(자유한국당), 0, 자유한국당)   if year == 2017
replace conserv1_st = cond(missing(국민의힘), 0, 국민의힘)       if year == 2022

*---------------------------------------------------------------------
* Version 2: Including minor parties and independents (≥1% vote share)
*   1992: 통일국민당/신정당 (conservative), 무소속백기완 (liberal)
*   1997: 국민신당 (conservative), 건설국민승리 (liberal)
*   2002: 민주노동당 (liberal)
*   2007: 무소속이회창 (conservative), 민주노동당/창조한국당 (liberal)
*   2012: none
*   2017: 바른정당/국민의당 (conservative), 정의당 (liberal)
*   2022: 정의당 (liberal)
*---------------------------------------------------------------------
gen liberal2_st = liberal1_st
gen conserv2_st = conserv1_st

* Add liberal minor parties
replace liberal2_st = liberal2_st + cond(missing(무소속백기완), 0, 무소속백기완) ///
    if year == 1992
replace liberal2_st = liberal2_st + cond(missing(건설국민승리), 0, 건설국민승리) ///
    if year == 1997
replace liberal2_st = liberal2_st + cond(missing(민주노동당), 0, 민주노동당) ///
    if year == 2002
replace liberal2_st = liberal2_st + cond(missing(민주노동당), 0, 민주노동당) ///
                                  + cond(missing(창조한국당), 0, 창조한국당) ///
                                  if year == 2007
replace liberal2_st = liberal2_st + cond(missing(정의당), 0, 정의당) ///
    if year == 2017 | year == 2022

* Add conservative minor parties
replace conserv2_st = conserv2_st + cond(missing(통일국민당), 0, 통일국민당) ///
                                  + cond(missing(신정당), 0, 신정당) ///
                                  if year == 1992
replace conserv2_st = conserv2_st + cond(missing(국민신당), 0, 국민신당) ///
    if year == 1997
replace conserv2_st = conserv2_st + cond(missing(무소속이회창), 0, 무소속이회창) ///
    if year == 2007
replace conserv2_st = conserv2_st + cond(missing(바른정당), 0, 바른정당) ///
                                  + cond(missing(국민의당), 0, 국민의당) ///
                                  if year == 2017

drop 대통합민주신당 한나라당 민주노동당 민주당 창조한국당 참주인연합 경제공화당 새시대참사람연합 한국사회당 무소속이회창 민주자유당 통일국민당 신정당 대한정의당 무소속김옥선 무소속백기완 새정치국민회의 국민신당 건설국민승리 공화당 바른정치연합 통일한국당 새천년민주당 하나로국민연합 사회당 호국당 새누리당 민주통합당 무소속박종선 무소속김소연 무소속강지원 무소속김순자 더불어민주당 자유한국당 국민의당 바른정당 정의당 경제애국당 국민대통합당 늘푸른한국당 민중연합당 한국국민당 홍익당 무소속김민찬 국민의힘 기본소득당 국가혁명당 노동당 신자유민주연합 우리공화당 진보당 한류연합당

* ===== 5. Compute conservative two-party vote share =====
gen conserv1_p = conserv1_st / (conserv1_st + liberal1_st)
gen conserv2_p = conserv2_st / (conserv2_st + liberal2_st)
gen liberal1_p = liberal1_st / (conserv1_st + liberal1_st)
gen liberal2_p = liberal2_st / (conserv2_st + liberal2_st)

* Verify shares sum to 1
gen check = liberal1_p + conserv1_p
tab check
assert abs(check - 1) < 0.0001 if !missing(check)

gen check2 = liberal2_p + conserv2_p
tab check2
assert abs(check2 - 1) < 0.0001 if !missing(check2)

drop check check2

* ===== 6. Merge year-specific vote share columns for differencing =====
foreach yr in 1992 1997 2002 2007 2012 2017 2022 {
    preserve
    keep if year == `yr'
    keep regioncode conserv1_p conserv2_p turnout
    foreach var in conserv1_p conserv2_p turnout {
        rename `var' `var'_`yr'
    }
    tempfile base`yr'
    save `base`yr''
    restore
    merge m:1 regioncode using `base`yr'', nogen
}

* ===== 7. Construct LD and SD outcome differences =====
* Stacked SD cohorts: base year 2007 (0712), 2012 (1217), 2017 (1722)
* LD: 2007→2017, 2007→2022
local specs   0722   0717   9297  9702   0207   0712   1217   1722
local bases   2007   2007   1992  1997   2002   2007   2012   2017
local ends    2022   2017   1997  2002   2007   2012   2017   2022
local types   LD     LD     SD    SD     SD     SD     SD     SD

local n : word count `specs'
forvalues i = 1/`n' {
    local sp : word `i' of `specs'
    local by : word `i' of `bases'
    local en : word `i' of `ends'
    local tp : word `i' of `types'

    foreach v in conserv1_p conserv2_p turnout {
        gen `tp'_`v'_`sp' = `v'_`en' - `v'_`by' if year == `by'
        label variable `tp'_`v'_`sp' "`tp' `v' (`by'→`en')"
    }
}

* ===== 8. Stack SD into single column across all cohorts =====
foreach v in conserv1_p conserv2_p turnout {
    gen SD_`v' = .
    foreach sp in 9297 9702 0207 0712 1217 1722 {
        replace SD_`v' = SD_`v'_`sp' if !missing(SD_`v'_`sp')
    }
    label variable SD_`v' "SD `v' (stacked: 9297/9702/0207/0712/1217/1722)"
}

* ===== 9. Solid/competitive region dummies (2007–2022, >55% threshold) =====
foreach v in 1 2 {
    gen lib`v'_over55 = (liberal`v'_p > 0.55) ///
        if !missing(liberal`v'_p) & inlist(year, 2007, 2012, 2017, 2022)
    gen con`v'_over55 = (conserv`v'_p > 0.55) ///
        if !missing(conserv`v'_p) & inlist(year, 2007, 2012, 2017, 2022)

    bysort regioncode: egen solid_lib`v' = min(lib`v'_over55)
    bysort regioncode: egen solid_con`v' = min(con`v'_over55)

    gen dum_solid_lib`v'   = (solid_lib`v' == 1)
    gen dum_solid_con`v'   = (solid_con`v' == 1)
    gen dum_competitive`v' = (dum_solid_lib`v' == 0 & dum_solid_con`v' == 0)

    count if dum_solid_lib`v'==1 & dum_solid_con`v'==1  // should be 0

    drop lib`v'_over55 con`v'_over55 solid_lib`v' solid_con`v'
}

* ===== 10. Drop intermediate variables and save =====
drop 선거인수 투표수 유효투표수 무효투표 기권 liberal1_st conserv1_st liberal2_st conserv2_st liberal1_p liberal2_p turnout_1992 conserv1_p_1992 conserv2_p_1992 turnout_1997 conserv1_p_1997 conserv2_p_1997 turnout_2002 conserv1_p_2002 conserv2_p_2002 turnout_2007 conserv1_p_2007 conserv2_p_2007 turnout_2012 conserv1_p_2012 conserv2_p_2012 turnout_2017 conserv1_p_2017 conserv2_p_2017 turnout_2022 conserv1_p_2022 conserv2_p_2022

compress
sort year regioncode

tab year  // 229 counties per election year
save "$data/Y_final.dta", replace


/*
*---------------------------------------------------------------------
* Pre-trend differences (commented out; used for robustness checks in Robust.do)
*---------------------------------------------------------------------
* Version 1: Stacked (stored only at the base-year row)
local pt_specs  9702   0207
local pt_bases  1997   2002
local pt_ends   2002   2007

local n : word count `pt_specs'
forvalues i = 1/`n' {
    local sp : word `i' of `pt_specs'
    local by : word `i' of `pt_bases'
    local en : word `i' of `pt_ends'

    foreach v in conserv1_p conserv2_p turnout {
        gen D_`v'_`sp' = `v'_`en' - `v'_`by' if year == `by'
        label variable D_`v'_`sp' "Pretrend `v' (`by'→`en'), stacked"
    }
}

* Stacked combined variable (1997 row / 2002 row)
foreach v in conserv1_p conserv2_p turnout {
    gen D_`v' = .
    replace D_`v' = D_`v'_9702 if !missing(D_`v'_9702)
    replace D_`v' = D_`v'_0207 if !missing(D_`v'_0207)
    label variable D_`v' "Pretrend `v' stacked (9702@1997, 0207@2002)"
}
*/
/*
*---------------------------------------------------------------------
* Version 2: Broadcast (same value for all years, for use as control variable)
*---------------------------------------------------------------------
foreach v in conserv1_p conserv2_p turnout {
    * 9702: 1997→2002 difference broadcast to all years
    bysort regioncode: egen bc_`v'_9702 = max(D_`v'_9702)
    label variable bc_`v'_9702 "Pretrend `v' (1997→2002), broadcast all years"

    * 0207: 2002→2007 difference broadcast to all years
    bysort regioncode: egen bc_`v'_0207 = max(D_`v'_0207)
    label variable bc_`v'_0207 "Pretrend `v' (2002→2007), broadcast all years"
}
*/
/*
*---------------------------------------------------------------------
* Version 3: Matched pretrend (prior period by SD cohort, for robustness)
* cohort 1 base_year=2007: pretrend = 2002→2007 (D_`v'_0207)
* cohort 2 base_year=2012: pretrend = 2007→2012 (SD_`v'_0712)
* cohort 3 base_year=2017: pretrend = 2012→2017 (SD_`v'_1217)
*---------------------------------------------------------------------
foreach v in conserv1_p conserv2_p turnout {
    gen pre_SD_`v' = .
    replace pre_SD_`v' = D_`v'_0207    if year == 2007  // cohort 1: 2002→2007
    replace pre_SD_`v' = SD_`v'_0712   if year == 2012  // cohort 2: 2007→2012
    replace pre_SD_`v' = SD_`v'_1217   if year == 2017  // cohort 3: 2012→2017
    label variable pre_SD_`v' "Matched pretrend `v' (prior-cohort SD by base year)"
}

* LD matched pretrend (base_year=2007, pretrend=2002→2007)
foreach v in conserv1_p conserv2_p turnout {
    gen pre_LD_`v' = D_`v'_0207 if year == 2007
    label variable pre_LD_`v' "Matched pretrend `v' for LD (2002→2007 @2007)"
}

sort year regioncode
*/
