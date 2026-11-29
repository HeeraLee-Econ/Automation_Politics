# Automation and Political Behavior

Replication code for:

> **Automation and Political Behavior** (Heera Lee, working paper, 2026)
> [[PDF]](https://heeralee-econ.github.io/WorkingPaper/Automation_and_Political_Behavior.pdf)

---

## Overview

This repository replicates all tables and figures in the paper. The paper studies how robot exposure affects voter turnout and conservative two-party vote share across 227 Korean counties (si-gun-gu, excluding Jeju and Seogwipo), using three stacked short-difference periods (2007–2012, 2012–2017, 2017–2022) for N = 681 county–cohort observations.

**Treatment:** change in robot exposure (robots per 1,000 workers), constructed as a shift-share using 2005 Korean employment shares and Korean IFR industry robot changes.

**Instrument:** 1995 Korean employment shares × Singapore IFR industry robot changes, normalized by 2005 Singapore industry employment.

---

## Folder structure

```
MASTER_thesis/
├── Dofile/
│   ├── Cleaning/
│   │   ├── Presidential election/   # NEC election data → Y_final.dta
│   │   │   ├── 1992preappend.do
│   │   │   ├── 1997preappend.do
│   │   │   ├── 2002preappend.do
│   │   │   ├── 2007preappend.do
│   │   │   ├── 2012preappend.do
│   │   │   ├── 2017preappend.do
│   │   │   ├── 2022preappend.do
│   │   │   └── append_total.do
│   │   ├── Robot/                   # IFR + COE + Singapore emp → X_final.dta
│   │   │   ├── clean_IFR.do
│   │   │   ├── clean_COE.do
│   │   │   ├── clean_sgp_DOS.do
│   │   │   ├── clean_sgp_UNIDO.do
│   │   │   ├── append_sgp_emp.do
│   │   │   └── merge_robotemp.do
│   │   ├── Control/                 # Control variables
│   │   │   ├── clean_demoshare.do
│   │   │   ├── clean_immi.do
│   │   │   ├── clean_manu.do
│   │   │   └── clean_netmigra.do
│   │   ├── crosswalk_region.do      # County code crosswalk
│   │   └── merge_FINAL.do          # Final panel merge → Final_president.dta
│   └── Analysis/
│       ├── main table.do            # Tables 1–3
│       ├── robust.do                # Tables A1–A3
│       ├── figure_industry.do       # Figure: industry employment shares
│       └── figure_map.do            # Figure: choropleth maps
├── Data raw/        (not included; see Data availability below)
├── Data interim/    (intermediate outputs; not included)
├── Data cleaned/    (cleaned datasets; not included)
└── Data final/      (final analysis datasets; not included)
```

---

## Run order

Run scripts in the following order. All scripts require `global main` to be set to your project directory (defined at the top of each file).

**Step 1 — County code crosswalk**
```
Dofile/Cleaning/crosswalk_region.do
```

**Step 2 — Outcome variable (Y)**
```
Dofile/Cleaning/Presidential election/1992preappend.do
Dofile/Cleaning/Presidential election/1997preappend.do
Dofile/Cleaning/Presidential election/2002preappend.do
Dofile/Cleaning/Presidential election/2007preappend.do
Dofile/Cleaning/Presidential election/2012preappend.do
Dofile/Cleaning/Presidential election/2017preappend.do
Dofile/Cleaning/Presidential election/2022preappend.do
Dofile/Cleaning/Presidential election/append_total.do
```

**Step 3 — Treatment and instrument (X)**
```
Dofile/Cleaning/Robot/clean_IFR.do
Dofile/Cleaning/Robot/clean_COE.do
Dofile/Cleaning/Robot/clean_sgp_DOS.do
Dofile/Cleaning/Robot/clean_sgp_UNIDO.do
Dofile/Cleaning/Robot/append_sgp_emp.do
Dofile/Cleaning/Robot/merge_robotemp.do
```

**Step 4 — Control variables**
```
Dofile/Cleaning/Control/clean_demoshare.do
Dofile/Cleaning/Control/clean_immi.do
Dofile/Cleaning/Control/clean_manu.do
Dofile/Cleaning/Control/clean_netmigra.do
```

**Step 5 — Final panel merge**
```
Dofile/Cleaning/merge_FINAL.do
```

**Step 6 — Analysis**
```
Dofile/Analysis/main table.do        # Tables 1–3
Dofile/Analysis/robust.do            # Tables A1–A3
Dofile/Analysis/figure_industry.do   # Industry employment share figure
Dofile/Analysis/figure_map.do        # Choropleth map figures
```

---

## Software and packages

- **Stata** 17 or later
- Required packages (install with `ssc install` if missing):
  - `ivreg2` — IV regression
  - `xtivreg2` — panel IV regression with FE
  - `ranktest` — Kleibergen-Paap rank statistic
  - `weakivtest` — weak instrument tests including Anderson-Rubin
  - `esttab` / `estout` — table export
  - `spmap` — choropleth maps
  - `shp2dta` — shapefile import

---

## Data availability

The following raw data sources are used. Raw data files are **not included** in this repository due to licensing restrictions. See the links below to obtain them.

| Dataset | Description | Source |
|---|---|---|
| NEC election results | Precinct-level presidential election results, 1992–2022 | [National Election Commission statistics](https://info.nec.go.kr) (선거관리위원회) |
| IFR robot stock | Industry-level operational robot stock by country | [International Federation of Robotics](https://ifr.org) (subscription required) |
| COE employment | Korean establishment-level employment by county and industry (사업체조사) | [Statistics Korea (KOSIS)](https://kosis.kr) |
| Singapore DOS employment | Singapore non-manufacturing industry employment; 2005 values used to normalize the shift-share IV | [Singapore Department of Statistics](https://www.singstat.gov.sg) |
| UNIDO Singapore manufacturing | Singapore manufacturing employment by ISIC industry; 2005 values used to normalize the shift-share IV | [UNIDO INDSTAT](https://stat.unido.org) |
| KOSIS demographics | County-level age structure and education, 2000–2022 | [Statistics Korea (KOSIS)](https://kosis.kr) |
| Net migration | Annual net in-migration by county | [Statistics Korea (KOSIS)](https://kosis.kr) |
| Immigration | Foreign resident stock by county | [Statistics Korea (KOSIS)](https://kosis.kr) |

---

## Contact

Heera Lee — M.A. in Economics, Sungkyunkwan University (2026)
GitHub: [HeeraLee-Econ](https://github.com/HeeraLee-Econ)
Email: [heera1908@g.skku.edu]
