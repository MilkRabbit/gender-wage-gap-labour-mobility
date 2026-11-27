* Run from the root folder of the replication package.
* Tables 9-11. Mechanism analysis
version 18.0

* Table 9. Public-sector employment
* Source specification and sample: experiment 54.
use "1.cleaned data.dta", clear
keep if inlist(industrychange, 0, 1) & inrange(industry, 1, 19)

* Column (1): Pooled sample
probit industrychange c.gap_j_bar_new c.gap_jt_within_new c.public_sector ///
    c.gap_j_bar_new#c.public_sector c.gap_jt_within_new#c.public_sector ///
    eduy exper exper2 marriage urban internet medsure log_fin provcdchange ///
    gender i.provcd i.year, vce(cluster pid)

* Between-industry gap slopes in the probit index by employment sector
lincom gap_j_bar_new
lincom gap_j_bar_new + c.gap_j_bar_new#c.public_sector

* Column (2): Women
probit industrychange c.gap_j_bar_new c.gap_jt_within_new c.public_sector ///
    c.gap_j_bar_new#c.public_sector c.gap_jt_within_new#c.public_sector ///
    eduy exper exper2 marriage urban internet medsure log_fin provcdchange ///
    i.provcd i.year if gender == 0, vce(cluster pid)

* Column (3): Men
probit industrychange c.gap_j_bar_new c.gap_jt_within_new c.public_sector ///
    c.gap_j_bar_new#c.public_sector c.gap_jt_within_new#c.public_sector ///
    eduy exper exper2 marriage urban internet medsure log_fin provcdchange ///
    i.provcd i.year if gender == 1, vce(cluster pid)


* Table 10. One-way commuting time in minutes
* Source specification and sample: experiment 54.
use "1.cleaned data.dta", clear
keep if inlist(industrychange, 0, 1) & inrange(industry, 1, 19)

* Column (1): Pooled sample
probit industrychange c.gap_j_bar_new c.gap_jt_within_new c.qg3011 ///
    c.gap_j_bar_new#c.qg3011 c.gap_jt_within_new#c.qg3011 ///
    eduy exper exper2 marriage urban internet medsure log_fin provcdchange ///
    gender i.provcd i.year, vce(cluster pid)

* Column (2): Women
probit industrychange c.gap_j_bar_new c.gap_jt_within_new c.qg3011 ///
    c.gap_j_bar_new#c.qg3011 c.gap_jt_within_new#c.qg3011 ///
    eduy exper exper2 marriage urban internet medsure log_fin provcdchange ///
    i.provcd i.year if gender == 0, vce(cluster pid)

* Change in the within-industry gap slope per 10 minutes, then its level at 20 and 30 minutes
lincom 10 * c.gap_jt_within_new#c.qg3011
lincom gap_jt_within_new + 20 * c.gap_jt_within_new#c.qg3011
lincom gap_jt_within_new + 30 * c.gap_jt_within_new#c.qg3011

* Column (3): Men
probit industrychange c.gap_j_bar_new c.gap_jt_within_new c.qg3011 ///
    c.gap_j_bar_new#c.qg3011 c.gap_jt_within_new#c.qg3011 ///
    eduy exper exper2 marriage urban internet medsure log_fin provcdchange ///
    i.provcd i.year if gender == 1, vce(cluster pid)


* Table 11. Male and female wage deviations
* Source wage deviations: experiment 57. Use the Table 3 sample.
use "1.cleaned data.dta", clear
keep if f4_origin_eligible == 1 & gap_j_nyears_new >= 2
drop if missing(industrychange, gap_jt_std_new, gap_j_bar_new, gap_jt_within_new, ///
    gap_j_nyears_new, male_dev, female_dev, eduy, exper, exper2, marriage, ///
    urban, internet, log_fin, medsure, provcdchange, year, provcd, industry, pid)

* Columns (1)-(2): Pooled sample
probit industrychange gap_j_bar_new gap_jt_within_new i.gender ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, vce(cluster pid)
generate byte pooled_estimation_sample = e(sample)

probit industrychange gap_j_bar_new male_dev female_dev i.gender ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, vce(cluster pid)
assert pooled_estimation_sample == e(sample)
margins, dydx(female_dev)
matrix female_wage_ame = r(b)
display "Pooled, change in probability (percentage points) per -0.10 log points: " ///
    %6.2f (-10 * female_wage_ame[1,1])

* Columns (3)-(4): Women
probit industrychange gap_j_bar_new gap_jt_within_new ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year if gender == 0, vce(cluster pid)
generate byte women_estimation_sample = e(sample)

probit industrychange gap_j_bar_new male_dev female_dev ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year if gender == 0, vce(cluster pid)
assert women_estimation_sample == e(sample)
margins, dydx(female_dev)
matrix female_wage_ame = r(b)
display "Women, change in probability (percentage points) per -0.10 log points: " ///
    %6.2f (-10 * female_wage_ame[1,1])

* Columns (5)-(6): Men
probit industrychange gap_j_bar_new gap_jt_within_new ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year if gender == 1, vce(cluster pid)
generate byte men_estimation_sample = e(sample)

probit industrychange gap_j_bar_new male_dev female_dev ///
    eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year if gender == 1, vce(cluster pid)
assert men_estimation_sample == e(sample)
