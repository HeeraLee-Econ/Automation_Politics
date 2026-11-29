***********************************************************************
* Automation and Political Behavior
* File   : clean_netmigra.do
* Purpose: Clean annual net migration data (net in-migration by county)
*          from KOSIS; standardize administrative boundaries to 2022 vintage;
*          used as a robustness control variable
* Input  : Data raw/순이동인구.xlsx
* Output : Data cleaned/migration_control.dta
* Author : Heera Lee
* Updated: 2026-11-29
***********************************************************************
clear all

* ===== Set project root path =====
* Update this to your project directory before running
global main "/ENTER_YOUR_PROJECT_PATH"
global data "${main}/Data cleaned"

* ===== 1. Import and reshape net migration data =====
import excel "$main/Data raw/순이동인구.xlsx", sheet("데이터")

ren A sido_nm
ren B sigungu_nm
drop C

ren (D E F G H I J K L M N O P Q R S T U V W X Y Z AA AB AC) ///
    (y2000 y2001 y2002 y2003 y2004 y2005 y2006 y2007 y2008 y2009 ///
     y2010 y2011 y2012 y2013 y2014 y2015 y2016 y2017 y2018 y2019 ///
     y2020 y2021 y2022 y2023 y2024 y2025)

drop in 1/2  // remove header rows

destring y2000-y2025, replace force

* Forward-fill province names (blank in merged cells)
replace sido_nm = sido_nm[_n-1] if sido_nm == ""

* Drop sub-total rows
drop if sigungu_nm == "소계"

* ===== 2. Standardize administrative boundaries =====
gen sigungu_nm2 = sigungu_nm

* Gunwi-gun: reclassified to Daegu Metro City in 2024; keep pre-annexation boundary
replace sido_nm = "경상북도" if sido_nm == "대구광역시" & sigungu_nm == "군위군"

* Incheon: Jung-gu renamed to Michuhol-gu
replace sigungu_nm = "미추홀구" if sido_nm == "인천광역시" & sigungu_nm == "남  구"

* Yeongi-gun merged into Sejong Special Self-Governing City
replace sigungu_nm = "세종특별자치시" if sigungu_nm == "연기군"
replace sido_nm    = "세종특별자치시" if sigungu_nm == "세종특별자치시"

* County-to-city reclassifications
replace sigungu_nm = "여주시"  if sigungu_nm == "여주군"
replace sigungu_nm = "화성시"  if sigungu_nm == "화성군"
replace sigungu_nm = "광주시"  if sigungu_nm == "광주군"
replace sigungu_nm = "파주시"  if sigungu_nm == "파주군"
replace sigungu_nm = "이천시"  if sigungu_nm == "이천군"
replace sigungu_nm = "용인시"  if sigungu_nm == "용인군"
replace sigungu_nm = "안성시"  if sigungu_nm == "안성군"
replace sigungu_nm = "김포시"  if sigungu_nm == "김포군"
replace sigungu_nm = "당진시"  if sigungu_nm == "당진군"
replace sigungu_nm = "양주시"  if sigungu_nm == "양주군"
replace sigungu_nm = "포천시"  if sigungu_nm == "포천군"

* Masan and Jinhae merged into Changwon
replace sigungu_nm = "창원시" if sigungu_nm == "마산시"
replace sigungu_nm = "창원시" if sigungu_nm == "진해시"

* Jeju island: historical county names → current city names
replace sigungu_nm = "제주시"   if sigungu_nm == "북제주군"
replace sigungu_nm = "서귀포시" if sigungu_nm == "남제주군"

* Cheongwon-gun merged into Cheongju
replace sigungu_nm = "청주시" if sigungu_nm == "청원군"

* Drop units that no longer exist as independent counties
drop if sigungu_nm == "양산군"  // merged into Yangsan City
drop if sigungu_nm == "울산시"  // became Ulsan Metropolitan City
drop if sigungu_nm == "여천군"  // merged into Yeosu
drop if sigungu_nm == "여천시"  // merged into Yeosu
drop if sigungu_nm == "논산군"  // became Nonsan City

collapse (sum) y*, by(sido_nm sigungu_nm)

order sido_nm sigungu_nm
replace sigungu_nm = subinstr(sigungu_nm, " ", "", .)

* ===== 3. Reshape from wide to long =====
reshape long y, i(sido_nm sigungu_nm) j(year)

replace sido_nm = "전라북도" if sido_nm == "전북특별자치도"
replace sido_nm = "강원도"   if sido_nm == "강원특별자치도"

* ===== 4. Merge county codes =====
merge m:1 year sido_nm sigungu_nm using "$data/sigungu_code.dta"

tab year if _merge == 1  // 2023–2025 (outside sample)
tab year if _merge == 2  // 1995–1999 (outside raw data coverage)

keep if _merge == 3
drop _merge

ren y pop_migra

save "$data/migration_control.dta", replace
