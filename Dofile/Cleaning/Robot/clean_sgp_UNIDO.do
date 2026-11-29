***********************************************************************
* Automation and Political Behavior
* File   : clean_sgp_UNIDO.do
* Purpose: Clean UNIDO Singapore manufacturing employment data;
*          map ISIC Rev.4 industry codes to IFR newindcodes
* Input  : Data raw/professor_raw/UNIDO_singapore.xlsx (sheet: Data)
* Output : Data interim/UNIDO/sgp_empl.dta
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

* ===== 1. Import and reshape UNIDO data =====
import excel "$prof_raw/UNIDO_singapore.xlsx", sheet("Data") firstrow

compress
keep Year Activity ActivityCode Value

tab ActivityCode
destring ActivityCode, replace
ren ActivityCode isic

* ===== 2. Map ISIC Rev.4 codes to IFR newindcodes =====
* See IFR industry classification documentation for the full crosswalk
gen newindcode = .
replace newindcode = 107 if isic >= 10  & isic <= 12   // Food and beverages
replace newindcode = 108 if isic >= 13  & isic <= 15   // Textiles (including apparel)
replace newindcode = 119 if isic == 16  | isic == 31   // Wood and furniture
replace newindcode = 109 if isic == 17  | isic == 18   // Paper and printing
replace newindcode = 110 if isic >= 19  & isic <= 22   // Plastics and chemicals
replace newindcode = 111 if isic == 23                  // Non-metallic minerals
replace newindcode = 112 if isic == 24                  // Basic metals
replace newindcode = 113 if isic == 25                  // Metal products
replace newindcode = 115 if isic >= 26  & isic <= 27   // Electronics
replace newindcode = 114 if isic == 28                  // Industrial machinery
replace newindcode = 116 if isic == 29                  // Automotive
replace newindcode = 117 if isic == 30                  // Other transport (shipbuilding and aerospace)
replace newindcode = 118 if isic >= 32  & isic <= 33   // Other manufacturing

destring Year, replace
ren (Year Value) (year emp)
ren Activity isicind

collapse (sum) emp, by(year newindcode)

tab year  // should have 13 manufacturing industries
ren emp sgp_empl

replace sgp_empl = sgp_empl / 1000  // convert to thousands (match COE units)

save "$interim/UNIDO/sgp_empl.dta", replace
