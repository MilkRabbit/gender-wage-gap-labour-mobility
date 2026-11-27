* 5. Robustness checks
* Run from the submission root in Stata 18.
* Each numbered subsection starts by opening its input dataset.
* The two-way clustering sections use vce2way.

version 18.0
set more off

* 5.1. Table 6. Standard errors clustered by worker and by industry-year.
* Pooled
use "1.cleaned data.dta", clear
keep if eligible_raw == 1
egen long cluster_iy = group(industry year)
vce2way probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.gender ///
    i.provcd i.year, cluster(pid cluster_iy)
display "Two-sided p = " 2 * ttail(min(e(N_clust1), e(N_clust2)) - 1, ///
    abs(_b[gap_jt_std_new] / _se[gap_jt_std_new]))

* Women
use "1.cleaned data.dta", clear
keep if eligible_raw == 1 & gender == 0
egen long cluster_iy = group(industry year)
vce2way probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, cluster(pid cluster_iy)
display "Two-sided p = " 2 * ttail(min(e(N_clust1), e(N_clust2)) - 1, ///
    abs(_b[gap_jt_std_new] / _se[gap_jt_std_new]))

* Men
use "1.cleaned data.dta", clear
keep if eligible_raw == 1 & gender == 1
egen long cluster_iy = group(industry year)
vce2way probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, cluster(pid cluster_iy)
display "Two-sided p = " 2 * ttail(min(e(N_clust1), e(N_clust2)) - 1, ///
    abs(_b[gap_jt_std_new] / _se[gap_jt_std_new]))

* 5.2. Table 7. Occupation-group fixed effects.
* The second regression in each group is the same-sample comparison without these effects.
* Pooled
use "1.cleaned data.dta", clear
keep if eligible_raw == 1
gen byte prof1 = floor(work / 10000) if inrange(work, 10000, 89999) & work == floor(work)
sort industry year provcd gender pid
probit industrychange gap_jt_std_new i.prof1 i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
probit industrychange gap_jt_std_new i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if e(sample), vce(cluster pid)
assert e(converged) == 1

* Women
use "1.cleaned data.dta", clear
keep if eligible_raw == 1 & gender == 0
gen byte prof1 = floor(work / 10000) if inrange(work, 10000, 89999) & work == floor(work)
sort industry year provcd gender pid
probit industrychange gap_jt_std_new i.prof1 eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if e(sample), vce(cluster pid)
assert e(converged) == 1

* Men
use "1.cleaned data.dta", clear
keep if eligible_raw == 1 & gender == 1
gen byte prof1 = floor(work / 10000) if inrange(work, 10000, 89999) & work == floor(work)
sort industry year provcd gender pid
probit industrychange gap_jt_std_new i.prof1 eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if e(sample), vce(cluster pid)
assert e(converged) == 1

* 5.3. Table 8. Baseline hourly wage control.
use "1.cleaned data.dta", clear
keep if eligible_raw == 1

* Pooled
probit industrychange gap_jt_std_new i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year ///
    if !missing(lhwage), vce(cluster pid) iterate(50)
assert e(converged) == 1
probit industrychange gap_jt_std_new i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year lhwage ///
    if !missing(lhwage), vce(cluster pid) iterate(50)
assert e(converged) == 1

* Women
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year ///
    if gender == 0 & !missing(lhwage), vce(cluster pid) iterate(50)
assert e(converged) == 1
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year lhwage ///
    if gender == 0 & !missing(lhwage), vce(cluster pid) iterate(50)
assert e(converged) == 1

* Men
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year ///
    if gender == 1 & !missing(lhwage), vce(cluster pid) iterate(50)
assert e(converged) == 1
probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year lhwage ///
    if gender == 1 & !missing(lhwage), vce(cluster pid) iterate(50)
assert e(converged) == 1

* 5.4. Figure 1. Redraw the figure and recompute p-values from the archived estimates.
use "1.cleaned data.dta", clear
keep if eligible_raw == 1
quietly probit industrychange gap_jt_std_new i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
scalar b_pooled = _b[gap_jt_std_new]
quietly probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if gender == 0, vce(cluster pid)
assert e(converged) == 1
scalar b_women = _b[gap_jt_std_new]
quietly probit industrychange gap_jt_std_new eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if gender == 1, vce(cluster pid)
assert e(converged) == 1
scalar b_men = _b[gap_jt_std_new]

import delimited using "5.permutation draws.csv", clear
isid draw sample
assert _N == 3000
assert !missing(coef) & inrange(draw, 1, 1000)
assert inlist(sample, "overall", "female", "male")
bysort sample (draw): assert draw == _n & _N == 1000

quietly count if sample == "overall" & abs(coef) >= abs(b_pooled)
display "Pooled two-sided p = " (r(N) + 1) / 1001
quietly count if sample == "female" & abs(coef) >= abs(b_women)
display "Women two-sided p = " (r(N) + 1) / 1001
quietly count if sample == "male" & abs(coef) >= abs(b_men)
display "Men two-sided p = " (r(N) + 1) / 1001

histogram coef if sample == "overall", frequency bin(40) ///
    xline(0, lcolor(gs8) lpattern(dot)) ///
    title("Pooled") xtitle("Placebo coefficient") xline(`=b_pooled', lcolor(maroon)) ///
    name(placebo_pooled, replace) nodraw
histogram coef if sample == "female", frequency bin(40) ///
    xline(0, lcolor(gs8) lpattern(dot)) ///
    title("Women") xtitle("Placebo coefficient") xline(`=b_women', lcolor(maroon)) ///
    name(placebo_women, replace) nodraw
histogram coef if sample == "male", frequency bin(40) ///
    xline(0, lcolor(gs8) lpattern(dot)) ///
    title("Men") xtitle("Placebo coefficient") xline(`=b_men', lcolor(maroon)) ///
    name(placebo_men, replace) nodraw
graph combine placebo_pooled placebo_women placebo_men, rows(1) ///
    title("Placebo test: 1,000 reassignments of industry-year wage gaps")
graph export "5.placebo figure.png", replace

* 5.5. Figure 1. One reproducible example of the industry-year reassignment.
* The archived draws used their original cell order. This example orders cells
* by industry and year. Set a different seed to estimate a different draw.
use "1.cleaned data.dta", clear
keep if eligible_raw == 1

capture frame drop placebo_cells
capture frame drop placebo_values
frame put industry year gap_jt_std_new, into(placebo_cells)
frame placebo_cells: bysort industry year (gap_jt_std_new): ///
    assert gap_jt_std_new[1] == gap_jt_std_new[_N]
frame placebo_cells: by industry year: keep if _n == 1
frame placebo_cells: isid industry year, sort
frame placebo_cells: assert _N == 55
frame placebo_cells: generate long cellid = _n
frame copy placebo_cells placebo_values

set rng mt64
set seed 20261126
frame placebo_values: generate double random_order = runiform()
frame placebo_values: sort random_order
frame placebo_values: replace cellid = _n
frame placebo_values: rename gap_jt_std_new gap_perm
frame placebo_cells: frlink 1:1 cellid, frame(placebo_values)
frame placebo_cells: frget gap_perm, from(placebo_values)
frlink m:1 industry year, frame(placebo_cells)
frget gap_perm, from(placebo_cells)
assert !missing(gap_perm)

* Pooled
probit industrychange gap_perm i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1

* Women
probit industrychange gap_perm eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if gender == 0, vce(cluster pid)
assert e(converged) == 1

* Men
probit industrychange gap_perm eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year if gender == 1, vce(cluster pid)
assert e(converged) == 1

frame drop placebo_cells
frame drop placebo_values

* 5.6. Appendix Table B1. Two-way clustering for the wage-gap decomposition.
* Pooled
use "1.cleaned data.dta", clear
keep if eligible_raw == 1
keep if gap_j_nyears_new >= 2 & !missing(gap_j_bar_new, gap_jt_within_new, gap_j_nyears_new)
egen long cluster_iy = group(industry year)
sort industry year provcd gender pid
probit industrychange gap_j_bar_new gap_jt_within_new i.gender eduy exper exper2 ///
    marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
matrix reference_b = e(b)
keep if e(sample)
vce2way version 18: probit industrychange gap_j_bar_new gap_jt_within_new ///
    i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, cluster(pid cluster_iy) from(reference_b, skip)
scalar cluster_df = min(e(N_clust1), e(N_clust2)) - 1
lincom gap_j_bar_new, df(`=cluster_df')
lincom gap_jt_within_new, df(`=cluster_df')

* Women
use "1.cleaned data.dta", clear
keep if eligible_raw == 1 & gender == 0
keep if gap_j_nyears_new >= 2 & !missing(gap_j_bar_new, gap_jt_within_new, gap_j_nyears_new)
egen long cluster_iy = group(industry year)
sort industry year provcd gender pid
probit industrychange gap_j_bar_new gap_jt_within_new i.gender eduy exper exper2 ///
    marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
matrix reference_b = e(b)
keep if e(sample)
vce2way version 18: probit industrychange gap_j_bar_new gap_jt_within_new ///
    i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, cluster(pid cluster_iy) from(reference_b, skip)
scalar cluster_df = min(e(N_clust1), e(N_clust2)) - 1
lincom gap_j_bar_new, df(`=cluster_df')
lincom gap_jt_within_new, df(`=cluster_df')

* Men
use "1.cleaned data.dta", clear
keep if eligible_raw == 1 & gender == 1
keep if gap_j_nyears_new >= 2 & !missing(gap_j_bar_new, gap_jt_within_new, gap_j_nyears_new)
egen long cluster_iy = group(industry year)
sort industry year provcd gender pid
probit industrychange gap_j_bar_new gap_jt_within_new i.gender eduy exper exper2 ///
    marriage urban internet log_fin medsure provcdchange i.provcd i.year, vce(cluster pid)
assert e(converged) == 1
matrix reference_b = e(b)
keep if e(sample)
vce2way version 18: probit industrychange gap_j_bar_new gap_jt_within_new ///
    i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange ///
    i.provcd i.year, cluster(pid cluster_iy) from(reference_b, skip)
scalar cluster_df = min(e(N_clust1), e(N_clust2)) - 1
lincom gap_j_bar_new, df(`=cluster_df')
lincom gap_jt_within_new, df(`=cluster_df')
