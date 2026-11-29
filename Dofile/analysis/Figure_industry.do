***********************************************************************
* Automation and Political Behavior
* File   : figure_industry.do
* Purpose: Construct industry-level panel (robot exposure + employment
*          shares) and produce Figure: 2005 employment share comparison
*          Korea vs. Singapore, plus correlation table
* Input  : Data interim/COE_empl_control.dta, Data cleaned/sgp_empl_long.dta
* Output : Figure: Output/Figure/emp_share_2005_korea_sg.pdf,
*          Table: Output/Table/emp_share_2005_table.xlsx
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data    "${main}/Data cleaned"
global interim "${main}/Data interim"
global table   "${main}/Output/Table"
global figure  "${main}/Output/Figure"
global log     "${main}/Output/Log"

* ===== 1. Build industry-level employment share panel =====
use "$interim/COE_empl_control.dta", clear

collapse (mean) emp_jt, by(newindcode newind year)

merge m:1 year newindcode using "$data/sgp_empl_long.dta"
keep if _merge == 3
drop _merge

bysort year: egen kr_emp_total = total(emp_jt)
bysort year: egen sg_emp_total = total(sgp_empl)
gen kr_share = emp_jt   / kr_emp_total
gen sg_share = sgp_empl / sg_emp_total

pwcorr kr_share sg_share, sig          // pooled correlation across all years
bysort year: pwcorr kr_share sg_share, sig  // year-by-year correlation

* ===== 2. Figure: 2005 employment share Korea vs. Singapore =====
preserve
    keep if year == 2005
    keep newind newindcode kr_share sg_share
    sort newindcode

    * Map numeric industry codes to English labels for the figure
    gen industry_label = newind

    replace industry_label = "Agriculture"                 if newindcode == 101
    replace industry_label = "Mining"                      if newindcode == 102
    replace industry_label = "Utilities"                   if newindcode == 103
    replace industry_label = "Construction"                if newindcode == 104
    replace industry_label = "Education and research"      if newindcode == 105
    replace industry_label = "Services"                    if newindcode == 106
    replace industry_label = "Food and beverages"          if newindcode == 107
    replace industry_label = "Textiles"                    if newindcode == 108
    replace industry_label = "Paper and printing"          if newindcode == 109
    replace industry_label = "Plastics and chemicals"      if newindcode == 110
    replace industry_label = "Minerals"                    if newindcode == 111
    replace industry_label = "Basic metals"                if newindcode == 112
    replace industry_label = "Metal products"              if newindcode == 113
    replace industry_label = "Industrial machinery"        if newindcode == 114
    replace industry_label = "Electronics"                 if newindcode == 115
    replace industry_label = "Automotive"                  if newindcode == 116
    replace industry_label = "Shipbuilding and aerospace"  if newindcode == 117
    replace industry_label = "Other manufacturing"         if newindcode == 118
    replace industry_label = "Wood and furniture"          if newindcode == 119

    * Bar chart: horizontal, sorted by Korean employment share
    graph hbar kr_share sg_share, ///
        over(industry_label, sort(kr_share) descending label(labsize(small))) ///
        bar(1, fcolor(black) lcolor(black)) ///
        bar(2, fcolor(white) lcolor(black)) ///
        legend(order(1 "Korea" 2 "Singapore") position(5) ring(0)) ///
        ytitle("Employment Share (2005)") ///
        title("") ///
        bargap(30) ///
        ysize(10) xsize(7) ///
        name(emp_share_2005, replace)
    graph export "$figure/emp_share_2005_korea_sg.pdf", ///
        replace name(emp_share_2005)

    * Append correlation row to export as Excel table
    quietly corr kr_share sg_share
    local r = r(rho)
    local n = r(N)
    local t = `r' * sqrt((`n'-2)/(1-`r'^2))
    local p = 2*ttail(`n'-2, abs(`t'))

    tostring kr_share sg_share, replace force format(%9.4f)

    local nobs = _N + 1
    set obs `nobs'
    replace industry_label = "Correlation coefficient" in `nobs'
    replace kr_share = string(`r', "%9.4f") in `nobs'
    replace sg_share = "(p value = " + string(`p', "%9.4f") + ")" in `nobs'

    export excel industry_label kr_share sg_share ///
        using "$table/emp_share_2005_table.xlsx", ///
        replace firstrow(variables) sheet("emp_share_2005")
restore
