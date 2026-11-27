* Tables 2 and 3. Baseline probit regressions and wage gap decomposition
* Run from the replication package root after preparing the cleaned data.
version 18.0
set more off
set linesize 160

* Table 2, columns (1)-(3). Separate province and year fixed effects.
use "1.cleaned data.dta", clear
sort industry year provcd gender pid

* (1) Pooled
probit industrychange gap_jt_std_new i.gender eduy exper exper2 marriage urban ///
    internet log_fin medsure provcdchange i.provcd i.year ///
    if sample_FULL == 1, vce(cluster pid)

* (2) Women
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban ///
    internet log_fin medsure provcdchange i.provcd i.year ///
    if sample_FULL == 1 & gender == 0, vce(cluster pid)

* (3) Men
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban ///
    internet log_fin medsure provcdchange i.provcd i.year ///
    if sample_FULL == 1 & gender == 1, vce(cluster pid)

* Table 2, columns (4)-(6). Province-by-industry and province-by-year fixed effects.
use "1.cleaned data.dta", clear
sort industry year provcd gender pid

* (4) Pooled
probit industrychange gap_jt_std_new i.gender eduy exper exper2 marriage urban ///
    internet log_fin medsure provcdchange i.provcd#i.industry i.provcd#i.year ///
    if sample_FULL == 1, vce(cluster pid)

* (5) Women
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban ///
    internet log_fin medsure provcdchange i.provcd#i.industry i.provcd#i.year ///
    if sample_FULL == 1 & gender == 0, vce(cluster pid)

* (6) Men
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban ///
    internet log_fin medsure provcdchange i.provcd#i.industry i.provcd#i.year ///
    if sample_FULL == 1 & gender == 1, vce(cluster pid)

* Table 3. Joint decomposition, with separate province and year fixed effects.
* The decomposition requires at least two valid baseline waves per industry.
use "1.cleaned data.dta", clear
sort industry year provcd gender pid
keep if sample_FULL == 1 & !missing(gap_j_bar_new, gap_jt_within_new, gap_j_nyears_new) ///
    & gap_j_nyears_new >= 2

* (1) Pooled
probit industrychange gap_j_bar_new gap_jt_within_new i.gender ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, vce(cluster pid)

* Average predicted probability changes for 0.10-log-point increases.
* Change one component at a time on the pooled estimation sample.
predict double mobility_index if e(sample), xb
generate double delta_between = normal(mobility_index + 0.10*_b[gap_j_bar_new]) ///
    - normal(mobility_index) if e(sample)
generate double delta_within = normal(mobility_index + 0.10*_b[gap_jt_within_new]) ///
    - normal(mobility_index) if e(sample)
summarize delta_between delta_within industrychange if e(sample)

* (2) Women
probit industrychange gap_j_bar_new gap_jt_within_new ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year if gender == 0, vce(cluster pid)

* (3) Men
probit industrychange gap_j_bar_new gap_jt_within_new ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year if gender == 1, vce(cluster pid)
