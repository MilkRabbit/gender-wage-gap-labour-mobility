/*==================================================
  Data preprocessing
  Set Stata's working directory to the replication folder.
  Run these sections in order. Each section starts with its input data.
==================================================*/
version 18.0
set more off

/*==================================================
  1. Prepare the individual panel and deflate wages
==================================================*/
* The archived national annual price series used for the paper.
* Values retain the precision of the original Stata floats.
* The underlying published series and rebasing procedure are unverified.
clear
input int year float CPI_2010
2010 99.9999924
2011 109.770164
2012 119.745049
2013 129.236069
2014 140.048386
2015 153.382339
2016 165.925369
2017 176.951706
2018 189.997208
2019 201.544617
2020 196.510651
2021 218.926224
2022 220.908173
end
isid year
save "1.price series.dta", replace

use "2010-2022 CFPS unbalanced panel.dta", clear
set sortseed 20261017

// Keep the education interpolation used in the original preparation.
sort pid year
by pid: egen has_eduy = count(eduy)
by pid: gen eduy_filled = eduy
by pid: replace eduy_filled = eduy[_n-1] if has_eduy == 1 & missing(eduy_filled)
by pid: ipolate eduy year, gen(eduy_interp) epolate
replace eduy_filled = eduy_interp if has_eduy >= 2 & missing(eduy_filled)
replace eduy = eduy_filled
drop eduy_interp eduy_filled has_eduy

rename medsure_dum medsure
rename marrige marriage
gen log_fin = log(finance_asset)
drop if missing(industry)
drop if eduy < 0
drop if age < 16 | age > 65
drop if student == 1
gen exper = age - eduy - 6
drop if exper < 0
gen exper2 = exper^2

merge m:1 year using "1.price series.dta", keep(3) nogen
gen rwage = wage/CPI_2010*100
gen hwage = rwage/workhour
gen lhwage = log(hwage)
label variable lhwage "Log real hourly wage at the baseline interview"

keep pid year industry gender age eduy urban provcd marriage internet log_fin medsure exper exper2 work wage hwage lhwage
isid pid year
sort pid year
save "1.pre-processed.dta", replace

/*==================================================
  2. Identify moves to a different industry two years later
==================================================*/
use "1.pre-processed.dta", clear
sort pid year
by pid: gen byte has_prev = _n > 1 & year[_n-1] == year - 2
by pid: gen byte has_next = _n < _N & year[_n+1] == year + 2
drop if !has_prev & !has_next

by pid: gen industrychange = (industry != industry[_n+1]) if year[_n+1] == year + 2 & !missing(industry, industry[_n+1])
by pid: gen provcdchange = (provcd != provcd[_n+1]) if year[_n+1] == year + 2 & !missing(provcd, provcd[_n+1])
by pid: gen after_industry = industry[_n+1] if year[_n+1] == year + 2
drop if !inrange(industry,1,19)
drop has_prev has_next
label variable industrychange "Cross-industry mobility between baseline and follow-up"
label variable provcdchange "Change in recorded province between baseline and follow-up"
isid pid year
save "1.mobility panel.dta", replace

/*==================================================
  3. Define the wage sample and the fixed 2010 reference population
  Use the wage sample from section 1 and the fixed 2010 reference population.
==================================================*/
use "1.pre-processed.dta", clear
keep pid year industry gender lhwage hwage eduy age urban provcd
keep if !missing(pid, year, industry, gender, lhwage, hwage, eduy, age, urban, provcd)
keep if inrange(age,16,65) & inrange(industry,1,19) & inlist(gender,0,1)
keep if inlist(urban,0,1) & eduy >= 0 & hwage > 0
gen double gap_age2 = age^2
bysort year industry: egen long male_n = total(gender == 1)
bysort year industry: egen long female_n = total(gender == 0)
gen byte wage_fit = male_n >= 20 & female_n >= 20
sort industry year provcd gender pid
save "1.wage training sample.dta", replace

* Record each sex's coverage of age, education and both urban categories.
gen byte urban0 = urban == 0
gen byte urban1 = urban == 1
collapse (count) sex_n=age (min) age_lo=age edu_lo=eduy ///
    (max) age_hi=age edu_hi=eduy urban0 urban1, by(year industry gender)
reshape wide sex_n age_lo age_hi edu_lo edu_hi urban0 urban1, i(year industry) j(gender)
gen byte cell_size_ok = !missing(sex_n0,sex_n1) & sex_n0 >= 20 & sex_n1 >= 20
gen double common_age_lo = max(age_lo0,age_lo1) if cell_size_ok
gen double common_age_hi = min(age_hi0,age_hi1) if cell_size_ok
gen double common_edu_lo = max(edu_lo0,edu_lo1) if cell_size_ok
gen double common_edu_hi = min(edu_hi0,edu_hi1) if cell_size_ok
save "1.wage cell support.dta", replace

* Intersect the 2010 age and education ranges across all size-eligible industries.
quietly summarize common_age_lo if year == 2010, meanonly
scalar wage_ref_age_lo = max(25,r(max))
quietly summarize common_age_hi if year == 2010, meanonly
scalar wage_ref_age_hi = min(54,r(min))
quietly summarize common_edu_lo if year == 2010, meanonly
scalar wage_ref_edu_lo = r(max)
quietly summarize common_edu_hi if year == 2010, meanonly
scalar wage_ref_edu_hi = r(min)

use "1.wage training sample.dta", clear
keep if year == 2010 & inrange(age,scalar(wage_ref_age_lo),scalar(wage_ref_age_hi)) ///
    & inrange(eduy,scalar(wage_ref_edu_lo),scalar(wage_ref_edu_hi))
count
scalar wage_ref_n = r(N)
quietly summarize urban, meanonly
scalar wage_ref_has_rural = r(min) == 0
scalar wage_ref_has_urban = r(max) == 1
assert scalar(wage_ref_age_lo) == 28 & scalar(wage_ref_age_hi) == 53
assert scalar(wage_ref_edu_lo) == 6 & scalar(wage_ref_edu_hi) == 15
assert scalar(wage_ref_n) == 1945
keep eduy age gap_age2 urban
save "1.wage reference 2010.dta", replace

* Every reference record must be covered by both sexes' marginal ranges.
use "1.wage cell support.dta", clear
gen byte marginal_support = cell_size_ok ///
    & common_age_lo <= scalar(wage_ref_age_lo) & common_age_hi >= scalar(wage_ref_age_hi) ///
    & common_edu_lo <= scalar(wage_ref_edu_lo) & common_edu_hi >= scalar(wage_ref_edu_hi) ///
    & (scalar(wage_ref_has_rural) == 0 | (urban00 == 1 & urban01 == 1)) ///
    & (scalar(wage_ref_has_urban) == 0 | (urban10 == 1 & urban11 == 1))
keep if marginal_support
keep year industry
isid year industry
save "1.wage supported cells.dta", replace

/*==================================================
  4. Estimate annual wages and check overlap
  Predict both sexes on the same 2010 reference records.
  Use the same observed annual province for both predictions.
==================================================*/

* 2010 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2010
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2010 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2010
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2010 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2010
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2010
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2010.dta", replace

* 2012 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2012
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2012 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2012
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2012 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2012
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2012
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2012.dta", replace

* 2014 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2014
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2014 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2014
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2014 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2014
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2014
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2014.dta", replace

* 2016 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2016
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2016 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2016
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2016 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2016
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2016
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2016.dta", replace

* 2018 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2018
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2018 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2018
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2018 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2018
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2018
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2018.dta", replace

* 2020 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2020
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2020 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2020
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2020 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2020
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2020
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2020.dta", replace

* 2022 wage and overlap models.
use "1.wage training sample.dta", clear
capture estimates drop wage_2022
regress lhwage i.gender##(i.industry c.eduy c.age c.gap_age2 i.urban) i.provcd ///
    if year == 2022 & wage_fit
quietly summarize provcd if e(sample), meanonly
scalar wage_prediction_province = r(min)
estimates store wage_2022
logit gender i.industry c.eduy c.age c.gap_age2 i.urban if year == 2022 & wage_fit, iterate(100)
assert e(converged) == 1

use "1.wage supported cells.dta", clear
keep if year == 2022
cross using "1.wage reference 2010.dta"
gen byte gender = 1
predict double male_propensity, pr
gen byte outside_overlap = missing(male_propensity) | !inrange(male_propensity,.05,.95)

estimates restore wage_2022
gen double provcd = scalar(wage_prediction_province)
predict double wage_male, xb
replace gender = 0
predict double wage_female, xb
gen double wage_difference = wage_male - wage_female

collapse (mean) gap_rebuilt=wage_difference wage_male wage_female (count) predictions=wage_difference ///
    (min) ps_min_rebuilt=male_propensity (max) ps_max_rebuilt=male_propensity outside_overlap, ///
    by(year industry)
replace gap_rebuilt = . if outside_overlap | predictions != scalar(wage_ref_n)
save "1.wage gap 2022.dta", replace

/*==================================================
  5. Calculate the industry-year wage gaps
==================================================*/
use "1.wage gap 2010.dta", clear
append using "1.wage gap 2012.dta" ///
    "1.wage gap 2014.dta" "1.wage gap 2016.dta" ///
    "1.wage gap 2018.dta" "1.wage gap 2020.dta" ///
    "1.wage gap 2022.dta"
rename gap_rebuilt gap_jt_std_new
keep year industry gap_jt_std_new wage_male wage_female
isid industry year
save "1.wage predictions.dta", replace

* Keep every industry and survey wave, including cells without a supported gap.
clear
set obs 133
gen byte industry = mod(_n-1,19) + 1
gen int year = 2010 + 2*floor((_n-1)/19)
merge 1:1 industry year using "1.wage predictions.dta", ///
    assert(master match) nogen
bysort industry: egen double gap_j_bar_new = mean(cond(inrange(year,2010,2020),gap_jt_std_new,.))
bysort industry: egen int gap_j_nyears_new = total(inrange(year,2010,2020) & !missing(gap_jt_std_new))
gen double gap_jt_within_new = gap_jt_std_new - gap_j_bar_new
label variable gap_j_bar_new "Mean gap over observed baseline waves, 2010-2020"
label variable gap_jt_within_new "Current gap minus the industry mean"
keep year industry gap_jt_std_new gap_j_nyears_new gap_j_bar_new gap_jt_within_new
isid industry year
count if !missing(gap_jt_std_new)
assert r(N) == 66
save "1.gap components.dta", replace

/*==================================================
  6. Calculate male and female wage deviations for Table 11
==================================================*/
use "1.mobility panel.dta", clear
keep industry year
duplicates drop
keep if inrange(year,2010,2020)
merge 1:1 industry year using "1.wage predictions.dta", keep(match) nogen
drop if missing(gap_jt_std_new)
assert _N == 55
bysort industry: egen double male_industry_mean = mean(wage_male)
bysort industry: egen double female_industry_mean = mean(wage_female)
gen double male_dev = wage_male - male_industry_mean
gen double female_dev = wage_female - female_industry_mean
merge 1:1 industry year using "1.gap components.dta", ///
    keep(match) keepusing(gap_jt_within_new) nogen
assert abs(male_dev - female_dev - gap_jt_within_new) < 1e-6
keep industry year male_dev female_dev
isid industry year
save "1.wage deviations.dta", replace

/*==================================================
  7. Attach the wage and job variables to the mobility panel
==================================================*/
use "1.mobility panel.dta", clear
merge m:1 industry year using "1.gap components.dta", keep(1 3) nogen
merge 1:1 pid year using "CFPS job characteristics.dta", keep(1 3) keepusing(employer_type qg3011) nogen
gen byte public_sector = inlist(employer_type,1,2,3) if !missing(employer_type) & employer_type != 77
label variable public_sector "Public-sector employment"
label variable qg3011 "One-way commuting time in minutes"
merge m:1 industry year using "1.wage deviations.dta", keep(1 3) keepusing(male_dev female_dev) nogen

/*==================================================
  8. Mark the analysis samples and save the panel
==================================================*/
gen byte f4_origin_eligible = !missing(pid,year,industry,gender) & inrange(age,16,65) & inrange(industry,1,19) & inlist(gender,0,1) & inlist(industrychange,0,1)
egen int industry_year = group(industry year)
gen byte eligible_raw = f4_origin_eligible == 1 & !missing(industrychange,gap_jt_std_new,pid,industry,year,provcd,industry_year,gender,eduy,exper,exper2,marriage,urban,internet,log_fin,medsure,provcdchange)
gen byte sample_FULL = eligible_raw
label variable sample_FULL "Complete base sample for Table 1"
isid pid year
count if sample_FULL == 1
assert r(N) == 7203
sort industry year provcd gender pid
save "1.cleaned data.dta", replace
