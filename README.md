# Cross-industry mobility and the gender wage gap

This repository contains the Stata code for Tables 1–11, Appendix Table B1, and Figure 1, along with the aggregate estimates plotted in Figure 1. The figure can be redrawn immediately. The tables require authorized local survey inputs. The [CFPS input list](#cfps-input-files) identifies the exact survey releases and the intermediate files required to start the analysis.

## Run order

Use Stata 18. Set its working directory to the folder containing this README. Open each file in the Do-file Editor and run its sections in order. All paths are relative to the repository root. Keep the scripts, authorized local inputs and generated files beside this README.

| File | What to run |
| --- | --- |
| `1.1.Data merge.do` | Merge the harmonized person, roster and financial files for each wave, then append the seven waves. The final block creates the employer-type and commuting-time input from the five official 2014–2022 personal files. |
| `1.2.data_preprocess.do` | Start from the merged panel and the job-characteristics input. Construct two-year moves, fit the annual wage equations, construct the industry gaps and the sex-specific deviations, and save the analysis panel. Sections on sample support use quantities calculated in the preceding blocks. |
| `2.Descriptive statistics.do` | Table 1. |
| `3.Baseline regression.do` | Tables 2–3 and the probability changes in Section 4.1. |
| `4.Endogeneity tests.do` | Tables 4–5. First construct the instruments from the additional sources below. Then run the pooled, women's and men's blocks. Each first-stage regression uses the preceding IV-probit estimation sample. |
| `5.Robustness checks.do` | Tables 6–8, Figure 1 and Appendix Table B1. The figure section uses stored model estimates. The following section estimates one example reassignment. |
| `6.Mechanism analysis.do` | Tables 9–11. |

Table 4 uses `ivreg2` (version 4.1.12 in the original analysis) and `ranktest` (2.0.04). Tables 6 and B1 use `vce2way` (1.0.2). These Stata packages are available through `ssc install`. Run `which ivreg2`, `which ranktest` and `which vce2way` to check installed versions.

## Data access

- **China Family Panel Studies.** Peking University provides access under the CFPS data-use agreement. Keep survey records and survey-derived inputs on the authorized user's computer. The public merge script starts from author-harmonized files. Access to the official releases alone is insufficient to rebuild the full package. [CFPS access](https://www.isss.pku.edu.cn/cfps/en/data/public/index.htm) · [CFPS input files](#cfps-input-files)
- **U.S. Current Population Survey, Tables 4–5.** Obtain the IPUMS CPS extract used for the six even years 2010–2020, with the basic monthly outgoing rotation observations. Use numeric IPUMS codes and Stata's lowercase names for `YEAR SEX AGE EMPSTAT IND1990 UNION ELIGORG EARNWT MISH CLASSWKR ASECFLAG EARNWEEK UHRSWORKORG`. Place the Stata file at `cps_00001.dta`. The script includes the industry crosswalk and U.S. annual CPI-U values (series CUUR0000SA0). [IPUMS CPS](https://cps.ipums.org/cps/) · [BLS CPI-U](https://data.bls.gov/timeseries/CUUR0000SA0)
- **Chinese employment shares, Tables 4–5.** The exact calculation uses the authors' historical stacked analysis archive (`9.1_有条件性别工资差距与基准回归.dta`). Researchers with authorized access can place a local copy at `2010 share source.dta`. The script reads only year, industry and gender. It counts every archived 2010 row with an industry code across all five stacked groups, as in the original calculation. The public package does not reconstruct this archive. Only file 4 needs it.
- **Chinese price series.** Step 1.2 includes the 13 national annual values used in the archived analysis at their original Stata precision. The archived variable is named `CPI_2010`. The underlying publication series and rebasing procedure have not been verified.

## CFPS input files

Place the authorized survey files in the repository root on your own computer. The public repository contains code and aggregate model estimates. The CFPS access agreement governs the survey records and derived datasets. [CFPS data access](https://www.isss.pku.edu.cn/cfps/en/data/public/index.htm) · [CFPS data-use rules](https://www.isss.pku.edu.cn/cfps/sjzx/AIsyglgd/index.htm)

### The seven-wave panel

The first blocks of `1.1.Data merge.do` read three **author-harmonized** files per wave from the repository root. For each year from 2010 to 2022 in two-year steps, the filenames are `YYYYadult.dta` (people), `YYYYfamcof.dta` (household roster) and `YYYYfameco.dta` (household finances). The append block also reads `CFPS county crosswalk.dta`. The script joins the records using the wave-specific family identifier and the person identifier, appends all seven waves, and attaches the county labels.

The script starts **after** wave-specific questionnaire harmonization. Researchers need authorized access to those harmonized inputs and the crosswalk, or to the exact merged file, `2010-2022 CFPS unbalanced panel.dta`. The latter can be used directly in step 1.2. The official survey files below identify the source releases. Renaming an official file does not perform harmonization.

| Wave | Adult or person file | Household roster | Household finances |
| --- | --- | --- | --- |
| 2010 | cfps2010adult_201906.dta | cfps2010famconf_report_nat072016.dta | cfps2010famecon_201906.dta |
| 2012 | cfps2012adult_201906.dta | cfps2012famconf_092015.dta | cfps2012famecon_201906.dta |
| 2014 | cfps2014adult_201906.dta | cfps2014famconf_170630.dta | cfps2014famecon_201906.dta |
| 2016 | cfps2016adult_201906.dta | cfps2016famconf_201804.dta | cfps2016famecon_201807.dta |
| 2018 | cfps2018person_202012.dta | cfps2018famconf_202008.dta | cfps2018famecon_202101.dta |
| 2020 | cfps2020person_202306.dta | cfps2020famconf_202306.dta | cfps2020famecon_202306.dta |
| 2022 | cfps2022person_202410.dta | cfps2022famconf_202410.dta | cfps2022famecon_202410.dta |

The final block of step 1.1 reads the five official adult or person files for 2014–2022 from the repository root. It creates `CFPS job characteristics.dta` with employer type and commuting time. Run this block even when starting from the merged panel, unless the matching job-characteristics file is already available locally.

## Figure 1 and checks

The CSV contains one estimated coefficient per draw and sample, covering 1,000 draws each for the pooled, women's and men's samples. It has three fields (`draw`, `sample`, `coef`). To redraw the figure without either survey, run the following from the repository root with Python, pandas and Matplotlib installed.

```sh
python "5.Figure 1.py"
```

The PDF is saved beside the script. This command redraws the archived estimates. The public code does not rerun all 3,000 placebo regressions.

The preparation code includes checks against the archived counts of 66 supported industry–wave cells, 55 supported baseline cells and 7,203 observations for Table 1. The file paths and script dependencies were checked and the Python figure was rendered. A complete Stata run from the required private inputs remains unverified.

Table 1 uses the equal-variance two-sample t test in the original Stata output. The draft table note specifies unequal variance. The two calculations give the same displayed significance stars for all 13 mean differences.
