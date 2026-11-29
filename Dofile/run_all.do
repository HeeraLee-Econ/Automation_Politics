***********************************************************************
* Automation and Political Behavior
* File   : run_all.do
* Purpose: Master script — runs all cleaning and analysis do files
*          in dependency order to fully replicate the paper
* Author : Heera Lee
* Updated: 2026-11-30
*
* BEFORE RUNNING:
*   1. Set global main below to your project directory
*   2. Create empty subfolders if they do not exist:
*        Data cleaned/   Data interim/   Data final/   Output/
*        Data interim/IFR/   Data interim/DOS/   Data interim/UNIDO/
*        Data interim/대선_개표/
*   3. TODO: a script to build X_final_mfg.dta is missing.
*      merge_FINAL.do (Step 19) will fail on that merge.
*      See issue note below.
***********************************************************************
clear all
set more off

* ===== Set project root path (edit this line only) =====
global main "/ENTER_YOUR_PROJECT_PATH"

***********************************************************************
* STEP 1–5  Robot exposure (X) and shift-share instrument
*           Dependency chain:
*           clean_COE  ─┐
*           clean_IFR   ├─→ merge_robotemp → X_final.dta
*           clean_sgp_* ─┘
***********************************************************************

* Step 1. Korean establishment employment (COE)
*         Output: Data interim/COE_empl_control.dta
*                 Data cleaned/kor_empl.dta, kor_empl_mfg.dta
do "$main/Dofile/Cleaning/Robot/clean_COE.do"

* Step 2. IFR robot stock data and industry crosswalk
*         Output: Data cleaned/IFR_robot.dta, IFR_robot_mfg.dta
do "$main/Dofile/Cleaning/Robot/clean_IFR.do"

* Step 3. Singapore employment — UNIDO (manufacturing, pre-2005)
*         Output: Data interim/UNIDO/sgp_empl.dta
do "$main/Dofile/Cleaning/Robot/clean_sgp_UNIDO.do"

* Step 4. Singapore employment — DOS (all industries, 2001–2025)
*         Output: Data interim/DOS/sgp_empl2_clean.dta (2001–2007)
*                 Data interim/DOS/sgp_empl3_clean.dta (2008–2025)
do "$main/Dofile/Cleaning/Robot/clean_sgp_DOS.do"

* Step 5. Append and reshape Singapore employment sources
*         Needs: Steps 2 (RobotInd crosswalk), 3, 4
*         Output: Data cleaned/sgp_empl_long.dta, sgp_empl.dta, sgp_empl_mfg.dta
do "$main/Dofile/Cleaning/Robot/append_sgp_emp.do"

* Step 6. Build shift-share instrument: merge Korean employment,
*         Singapore employment, and IFR robots
*         Needs: Steps 1 (kor_empl), 2 (IFR_robot), 5 (sgp_empl)
*         Output: Data cleaned/X_final.dta
do "$main/Dofile/Cleaning/Robot/merge_robotemp.do"

***********************************************************************
* STEP 7  Region code crosswalk
*         Needs X_final.dta (Step 6) for the county list
***********************************************************************

* Step 7. Build si-gun-gu code panel (regioncode) from X_final
*         Output: Data cleaned/sigungu_code.dta
do "$main/Dofile/Cleaning/crosswalk_region.do"

***********************************************************************
* STEP 8–15  Presidential election outcomes (Y)
*            Each preappend file reads NEC Excel → saves
*            Data cleaned/[year]president_clean.dta
*            append_total then stacks all years and constructs
*            outcome differences
***********************************************************************

* Step 8–14. Clean each election year (independent of Steps 1–7
*            except Step 7: sigungu_code.dta is used in append_total)
do "$main/Dofile/Cleaning/Presidential election/1992preappend.do"
do "$main/Dofile/Cleaning/Presidential election/1997preappend.do"
do "$main/Dofile/Cleaning/Presidential election/2002preappend.do"
do "$main/Dofile/Cleaning/Presidential election/2007preappend.do"
do "$main/Dofile/Cleaning/Presidential election/2012preappend.do"
do "$main/Dofile/Cleaning/Presidential election/2017preappend.do"
do "$main/Dofile/Cleaning/Presidential election/2022preappend.do"

* Step 15. Append all years; construct turnout and conservative
*          two-party vote share; build LD and SD differences
*          Needs: Steps 8–14 ([year]president_clean.dta)
*                 Step 7 (sigungu_code.dta)
*          Output: Data cleaned/Y_final.dta
do "$main/Dofile/Cleaning/Presidential election/append_total.do"

***********************************************************************
* STEP 16–19  Control variables
*             Most are independent; clean_manu needs Step 1
***********************************************************************

* Step 16. Demographic shares (share aged 65+, share college-educated)
*          Needs: Data raw/professor_raw/sigungu1.dta
*          Output: Data cleaned/demoshare_control.dta
do "$main/Dofile/Cleaning/Control/clean_demoshare.do"

* Step 17. Immigrant share control
*          Needs: Data raw/professor_raw/KOREA_immigration.dta
*          Output: Data cleaned/immi_control.dta
do "$main/Dofile/Cleaning/Control/clean_immi.do"

* Step 18. Manufacturing employment share control
*          Needs: Step 1 (Data interim/COE_empl_control.dta)
*          Output: Data cleaned/manu_control.dta
do "$main/Dofile/Cleaning/Control/clean_manu.do"

* Step 19. Net migration rate control
*          Needs: Data raw/순이동인구.xlsx
*          Output: Data cleaned/migration_control.dta
do "$main/Dofile/Cleaning/Control/clean_netmigra.do"

***********************************************************************
* STEP 20  Final merge
*          Needs: Steps 6, 15, 16–19
*          TODO: also needs X_final_mfg.dta — no script currently
*          produces this file; merge_FINAL will error at that step.
*          Build X_final_mfg.do (manufacturing analog of merge_robotemp)
*          before running this step.
***********************************************************************

* Step 20. Merge X, Y, controls into final analysis dataset
*          Output: Data final/Final_president.dta
do "$main/Dofile/Cleaning/merge_FINAL.do"

***********************************************************************
* STEP 21–24  Analysis
*             All need Step 20 (Final_president.dta)
*             figure_industry also needs Steps 1, 5
***********************************************************************

* Step 21. Main regression tables (Table 2–5 in paper)
do "$main/Dofile/Analysis/main table.do"

* Step 22. Robustness checks (Table 6 in paper)
do "$main/Dofile/Analysis/robust.do"

* Step 23. Industry-level robot exposure figure
*          Needs: Steps 1 (COE_empl_control), 5 (sgp_empl_long)
do "$main/Dofile/Analysis/figure_industry.do"

* Step 24. Choropleth map figure
do "$main/Dofile/Analysis/figure_map.do"

di "===== All scripts completed successfully ====="
