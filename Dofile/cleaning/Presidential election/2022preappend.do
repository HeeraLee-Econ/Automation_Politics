***********************************************************************
* Automation and Political Behavior
* File   : 2022preappend.do
* Purpose: Import and clean raw precinct-level presidential election
*          results (2022, 20th election) from NEC Excel files;
*          standardize to 2022 county boundaries; output county-level
*          vote counts
* Input  : Data raw/President_raw/2022/ (NEC Excel files by province)
* Output : Data cleaned/2022president_clean.dta
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

global main   "/ENTER_YOUR_PROJECT_PATH"
global data   "${main}/Data cleaned"
global interim "${main}/Data interim"

local yr   2022
local elec 20
local in   "$main/Data raw/President_raw/`yr'"
local out  "$interim/대선_개표/`yr'"

**********************************************************************
* STEP 1: Import Excel files by province (NEC source)
**********************************************************************
local files `" "강원도" "경기도" "경상남도" "경상북도" "광주광역시" "대구광역시" "대전광역시" "부산광역시" "서울특별시" "울산광역시" "인천광역시" "전라남도" "전라북도" "제주특별자치도" "충청남도" "충청북도" "세종특별자치시" "'

foreach region of local files {
    import excel "`in'/개표현황[제`elec'대][대통령선거][`region'].xlsx", firstrow clear
    gen sido_nm = "`region'"
    drop in 1/3
    drop in L
    save "`out'/`region'.dta", replace
}

**********************************************************************
* STEP 2: append
**********************************************************************
use "`out'/강원도.dta", clear
foreach region of local files {
    if "`region'" != "강원도" append using "`out'/`region'.dta", force
}
save "`out'/preappend.dta", replace

**********************************************************************
* STEP 3: Clean columns and rename variables
**********************************************************************
use "`out'/preappend.dta", clear

ren 중앙선거관리위원회선거통계시스템 sigungu_nm
ren B 선거인수
ren C 투표수
ren D 더불어민주당
ren E 국민의힘
ren F 정의당
ren G 기본소득당
ren H 국가혁명당
ren I 노동당
ren J 새누리당
ren K 신자유민주연합
ren L 우리공화당
ren M 진보당
ren N 통일한국당
ren O 한류연합당
ren P 유효투표수
ren Q 무효투표
ren R 기권
drop S

order sido_nm sigungu_nm

* Trim leading/trailing whitespace from string variables
ds, has(type string)
foreach var of varlist `r(varlist)' {
    replace `var' = ustrtrim(`var') if !missing(`var')
}

* Drop header/footer rows
drop if sigungu_nm == "" | inlist(sigungu_nm, "합계", "구시군명", "시도명")

* Fix corrupted characters in county names
gen _clean = ustrregexra(sigungu_nm, "[^가-힣a-zA-Z0-9]", "")
replace sigungu_nm = _clean + "시" if sigungu_nm != _clean
drop _clean

local varlist 선거인수 투표수 더불어민주당 국민의힘 정의당 기본소득당 국가혁명당 노동당 새누리당 신자유민주연합 우리공화당 진보당 통일한국당 한류연합당 유효투표수 무효투표 기권
destring `varlist', replace ignore(",")

**********************************************************************
* STEP 4: Standardize county/district names
**********************************************************************
gen is_metro = regexm(sido_nm, "광역시|특별시|특별자치시")

* Province: strip sub-district suffix from city names (e.g. 부천시원미구 → 부천시)
replace sigungu_nm = ustrregexra(sigungu_nm, "([가-힣]+시)[가-힣]+구$", "$1") ///
    if !is_metro & regexm(sigungu_nm, "[가-힣]+시[가-힣]+구$")

* Metro city: strip city suffix from district names
replace sigungu_nm = ustrregexra(sigungu_nm, "([가-힣]+구)[가-힣]+시$", "$1") ///
    if is_metro & regexm(sigungu_nm, "[가-힣]+구[가-힣]+시$")

* Strip city suffix from county names
replace sigungu_nm = ustrregexra(sigungu_nm, "([가-힣]+군)[가-힣]+시$", "$1") ///
    if regexm(sigungu_nm, "[가-힣]+군[가-힣]+시$")
drop is_metro

**********************************************************************
* STEP 5: First collapse to county level
**********************************************************************
collapse (sum) `varlist', by(sido_nm sigungu_nm)

**********************************************************************
* STEP 6: Handle administrative boundary changes
**********************************************************************
* ── Common across years ──────────────────────────────────────────────
replace sigungu_nm = "미추홀구" if sido_nm=="인천광역시" & sigungu_nm=="남구"

replace sigungu_nm = "여주시"   if sido_nm=="경기도" & sigungu_nm=="여주군"

* ── Changwon merger: Masan-si + Jinhae-si → Changwon-si (2010)
replace sigungu_nm = "창원시" if inlist(sigungu_nm, "마산시", "진해시")

* ── Cheongju merger: Cheongwon-gun → Cheongju-si (2014)
replace sigungu_nm = "청주시" if sigungu_nm == "청원군"

* ── County-to-city reclassifications
replace sigungu_nm = "당진시" if sigungu_nm == "당진군"

**********************************************************************
* STEP 7: Second collapse after consolidation
**********************************************************************
collapse (sum) `varlist', by(sido_nm sigungu_nm)

**********************************************************************
* STEP 8: Save
**********************************************************************
gen year = `yr'
tab year  // 229 counties (Sejong 1, Jeju 2, remaining 226)

keep year sido_nm sigungu_nm `varlist'
isid sido_nm sigungu_nm
sort sido_nm sigungu_nm
save "$data/`yr'president_clean.dta", replace
