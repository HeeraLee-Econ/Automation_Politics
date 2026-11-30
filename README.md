# Automation and Political Behavior

by Heera Lee 

> Replication code for **[[this paper]](https://heeralee-econ.github.io/WorkingPaper/Automation_and_Political_Behavior.pdf)** 

---

## Overview

This repository replicates all tables and figures in the paper. The paper studies how robot exposure affects voter turnout and conservative two-party vote share across 227 Korean counties (si-gun-gu, excluding Jeju and Seogwipo), using three stacked first-difference periods (2007–2012, 2012–2017, 2017–2022) for N = 681 county–cohort observations.

**Treatment:** change in robot exposure (robots per 1,000 workers), constructed as a shift-share using 2005 Korean employment shares and Korean IFR industry robot changes.

**Instrument:** 1995 Korean employment shares × Singapore IFR industry robot changes, normalized by 2005 Singapore industry employment.

---

## Folder structure

```
MASTER_thesis/
├── Dofile/
│   ├── run_all.do                   # Master script: runs all steps in order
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
│       ├── main table.do            # Main IV regression tables
│       ├── robust.do                # Robustness tables
│       ├── figure_industry.do       # Figure: industry employment shares
│       └── figure_map.do            # Figure: choropleth maps
├── Data raw/        (not included; see Data availability below)
├── Data interim/    (intermediate outputs; not included)
├── Data cleaned/    (cleaned datasets; not included)
└── Data final/      (final analysis datasets; not included)
```

---

## Run order

The master script runs everything in the correct order:

```stata
do "Dofile/run_all.do"   // Steps 1–9 below
```

For step-by-step execution:

| Step | Script | Purpose |
|------|--------|---------|
| 1a | `Cleaning/Robot/clean_COE.do` | Korean establishment employment by county and industry (COE) |
| 1b | `Cleaning/Robot/clean_IFR.do` | IFR robot stocks and industry crosswalk |
| 1c | `Cleaning/Robot/clean_sgp_UNIDO.do` | Singapore manufacturing employment (UNIDO) |
| 1d | `Cleaning/Robot/clean_sgp_DOS.do` | Singapore employment, all industries (DOS) |
| 1e | `Cleaning/Robot/append_sgp_emp.do` | Append Singapore employment sources |
| 1f | `Cleaning/Robot/merge_robotemp.do` | Construct robot exposure and shift-share instrument |
| 2 | `Cleaning/crosswalk_region.do` | County code crosswalk |
| 3a | `Cleaning/Presidential election/*preappend.do` | Clean each presidential election, 1992–2022 |
| 3b | `Cleaning/Presidential election/append_total.do` | Append elections; construct turnout and conservative two-party vote share |
| 4 | `Cleaning/Control/clean_*.do` | Control variables (demographic shares, immigrant share, manufacturing share, net migration) |
| 5 | `Cleaning/merge_FINAL.do` | Merge X, Y, and controls; build final analysis dataset |
| 6 | `Analysis/main table.do` | Main IV regression tables |
| 7 | `Analysis/robust.do` | Robustness tables |
| 8 | `Analysis/figure_industry.do` | Industry-level robot exposure figure |
| 9 | `Analysis/figure_map.do` | Choropleth maps |

Before running, set `global main` in `run_all.do` to your local project directory.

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
## References

Acemoglu, D., & Restrepo, P. (2020). Robots and jobs: Evidence from US labor
markets. *Journal of Political Economy*, 128(6), 2188–2244.

Autor, D., Dorn, D., Hanson, G., & Majlesi, K. (2020). Importing political
polarization? The electoral consequences of rising trade exposure.
*American Economic Review*, 110(10), 3139–3183.

Kim, H. (2024). The impact of robots on labor demand: evidence from job vacancy data in South Korea: H. Kim. *Empirical Economics*, 67(3), 1185-1209.

---
## Contact
heera1908[at]g.skku.edu
