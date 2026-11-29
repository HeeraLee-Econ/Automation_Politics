***********************************************************************
* Automation and Political Behavior
* File   : 1997preappend.do
* Purpose: Import and clean raw precinct-level presidential election
*          results (1997, 15th election) from NEC Excel files;
*          standardize to 2022 county boundaries; output county-level
*          vote counts
* Input  : Data raw/President_raw/1997/ (NEC Excel files by province)
* Output : Data cleaned/1997president_clean.dta
* Author : Heera Lee
* Updated: 2026-11-30
***********************************************************************
clear all

global main   "/ENTER_YOUR_PROJECT_PATH"
global data   "${main}/Data cleaned"
global interim "${main}/Data interim"

local yr   1997
local elec 15
local in   "$main/Data raw/President_raw/`yr'"
local out  "$interim/대선_개표/`yr'"

**********************************************************************
* STEP 1: Import Excel files by province (NEC source)
**********************************************************************
* 1997 files use abbreviated province names (e.g. "강원" not "강원도")
local files    `" "강원" "경기" "경남" "경북" "광주" "대구" "대전" "부산" "서울" "울산" "인천" "전남" "전북" "제주" "충남" "충북" "'
local sidonames `" "강원도" "경기도" "경상남도" "경상북도" "광주광역시" "대구광역시" "대전광역시" "부산광역시" "서울특별시" "울산광역시" "인천광역시" "전라남도" "전라북도" "제주특별자치도" "충청남도" "충청북도" "'

local n = wordcount(`"`files'"')
forvalues i = 1/`n' {
    local region : word `i' of `files'
    local sidonm : word `i' of `sidonames'
    import excel "`in'/개표현황[제`elec'대][대통령선거][`region'].xlsx", firstrow clear
    gen sido_nm = "`sidonm'"
    drop in 1/3
    drop in L
    save "`out'/`region'.dta", replace
}

**********************************************************************
* STEP 2: append
**********************************************************************
use "`out'/강원.dta", clear
foreach region of local files {
    if "`region'" != "강원" append using "`out'/`region'.dta", force
}
save "`out'/preappend.dta", replace

**********************************************************************
* STEP 3: Clean columns and rename variables
**********************************************************************
use "`out'/preappend.dta", clear

ren 중앙선거관리위원회선거통계시스템 sigungu_nm
ren B 선거인수
ren C 투표수
ren D 한나라당
ren E 새정치국민회의
ren F 국민신당
ren G 건설국민승리
ren H 공화당
ren I 바른정치연합
ren J 통일한국당
ren K 유효투표수
ren L 무효투표
ren M 기권
drop N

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

* Remove district subdivision suffixes (갑/을/병/정)
replace sigungu_nm = ustrregexra(sigungu_nm, "[갑을병정]$", "") ///
    if regexm(sigungu_nm, "[갑을병정]$")

local varlist 선거인수 투표수 한나라당 새정치국민회의 국민신당 건설국민승리 공화당 바른정치연합 통일한국당 유효투표수 무효투표 기권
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

* Manual corrections
replace sigungu_nm = "중구" if sido_nm=="서울특별시" & sigungu_nm=="중구서울시"

**********************************************************************
* STEP 5: First collapse to county level
**********************************************************************
collapse (sum) `varlist', by(sido_nm sigungu_nm)

**********************************************************************
* STEP 6: Handle administrative boundary changes
**********************************************************************
* ── Common across years ──────────────────────────────────────────────
replace sigungu_nm = "미추홀구" if sido_nm=="인천광역시" & sigungu_nm=="남구"

replace sigungu_nm = "세종특별자치시" if sigungu_nm == "연기군"
replace sido_nm = "세종특별자치시" if sigungu_nm=="세종특별자치시"

replace sigungu_nm = "여주시"   if sido_nm=="경기도" & sigungu_nm=="여주군"

* ── Changwon merger: Masan-si + Jinhae-si → Changwon-si (2010)
replace sigungu_nm = "창원시" if inlist(sigungu_nm, "마산시", "진해시")

* ── Cheongju merger: Cheongwon-gun → Cheongju-si (2014)
replace sigungu_nm = "청주시" if sigungu_nm == "청원군"

* ── Yeosu merger: Yeocheon-gun + Yeocheon-si → Yeosu-si (1998)
replace sigungu_nm = "여수시" if inlist(sigungu_nm, "여천군", "여천시")

* ── Jeju restructuring: Namjeju-gun → Seogwipo-si, Bukjeju-gun → Jeju-si (2006)
replace sigungu_nm = "서귀포시" if sigungu_nm == "남제주군"
replace sigungu_nm = "제주시"   if sigungu_nm == "북제주군"

* ── County-to-city reclassifications
foreach pair in "당진군:당진시" "김포군:김포시" "화성군:화성시" "안성군:안성시" ///
                "광주군:광주시" "양주군:양주시" "포천군:포천시" {
    local old = substr("`pair'", 1, strpos("`pair'", ":")-1)
    local new = substr("`pair'", strpos("`pair'", ":")+1, .)
    replace sigungu_nm = "`new'" if sigungu_nm == "`old'"
}

**********************************************************************
* STEP 7: Second collapse after consolidation
**********************************************************************
collapse (sum) `varlist', by(sido_nm sigungu_nm)

**********************************************************************
* STEP 8: Split newly created districts (pre-2003 data)
**********************************************************************
* Create Jeungpyeong-gun: split 50/50 from Goesan-gun (established 2003)
foreach var of local varlist {
    replace `var' = `var' / 2 if sigungu_nm=="괴산군" & sido_nm=="충청북도"
}
expand 2 if sigungu_nm=="괴산군" & sido_nm=="충청북도"
bysort sido_nm sigungu_nm: gen _seq = _n if sigungu_nm=="괴산군"
replace sigungu_nm = "증평군" if _seq == 2
drop _seq

* Create Gyeryong-si: split 50/50 from Nonsan-si (established 2003)
foreach var of local varlist {
    replace `var' = `var' / 2 if sigungu_nm=="논산시" & sido_nm=="충청남도"
}
expand 2 if sigungu_nm=="논산시" & sido_nm=="충청남도"
bysort sido_nm sigungu_nm: gen _seq = _n if sigungu_nm=="논산시"
replace sigungu_nm = "계룡시" if _seq == 2
drop _seq

**********************************************************************
* STEP 9: Save
**********************************************************************
gen year = `yr'
tab year  // 228 counties (excluding Sejong)

keep year sido_nm sigungu_nm `varlist'
isid sido_nm sigungu_nm
sort sido_nm sigungu_nm
save "$data/`yr'president_clean.dta", replace
