* 4. Endogeneity tests
* Tables 4 and 5. Run from the submission root in Stata 18.
* Build the two instruments first. Then run each group from its use command.
* Table 4 uses ivreg2 and ranktest. Table 5 uses Stata's ivprobit.
* z_between is US female union coverage by industry.
* z_within uses CPI-U-deflated US women's hourly wages.

version 18.0
set more off

/* 2010 Chinese industry shares.
   Use the authors' original stacked analysis archive (see README).
   Its five data groups were pooled in the historical share calculation. */
use year industry gender using "2010 share source.dta", clear
keep if year == 2010 & !missing(industry)
generate double female = gender == 0
collapse (mean) fem_share=female, by(industry)
isid industry
save "4.female employment shares.dta", replace

/* U.S. women's union coverage and hourly pay, using the authors' crosswalk
   from CPS IND1990 to the 19 Chinese industry categories. */
use year sex age empstat ind1990 union eligorg earnwt mish classwkr asecflag ///
    earnweek uhrsworkorg using "cps_00001.dta", clear
keep if inlist(year,2010,2012,2014,2016,2018,2020) & sex == 2
keep if inrange(age,16,65) & inlist(empstat,10,12)

generate byte industry = .
replace industry = 1 if inlist(ind1990,10,11,12,20,30,31,32,230)
replace industry = 2 if inlist(ind1990,40,41,42,50)
replace industry = 3 if inlist(ind1990,100,101,102,110,111,112,120,121,122,130,132,140,141,142,150,151,152) ///
    | inlist(ind1990,160,161,162,171,172,180,181,182,190,191,192,200,201,210,211,212) ///
    | inlist(ind1990,220,221,222,229,231,232,241,242,250,251,252,261,262,270,271,272) ///
    | inlist(ind1990,280,281,282,290,291,292,300,301,310,311,312,320,321,322,331,332) ///
    | inlist(ind1990,340,341,342,350,351,352,360,361,362,370,371,372,380,381,390,391,392)
replace industry = 4 if inlist(ind1990,450,451,452,470,472)
replace industry = 5 if ind1990 == 60
replace industry = 6 if inlist(ind1990,400,401,402,410,411,412,420,421,422,432)
replace industry = 7 if inlist(ind1990,440,441,442,732)
replace industry = 8 if inlist(ind1990,500,501,502,510,511,512,521,530,531,532,540,541,542,550,551,552) ///
    | inlist(ind1990,560,561,562,571,580,581,582,590,591,592,600,601,602,610,611,612) ///
    | inlist(ind1990,620,621,622,623,630,631,632,633,640,642,650,651,652,660,661,662) ///
    | inlist(ind1990,663,670,671,672,681,682,691)
replace industry = 9 if inlist(ind1990,641,762,770)
replace industry = 10 if inlist(ind1990,700,701,702,710,711)
replace industry = 11 if inlist(ind1990,712,722)
replace industry = 12 if inlist(ind1990,721,731,740,741,742,841,890,892,893)
replace industry = 13 if inlist(ind1990,882,891)
replace industry = 14 if ind1990 == 471
replace industry = 15 if inlist(ind1990,750,751,752,760,761,771,772,780,781,782,790,791)
replace industry = 16 if inlist(ind1990,842,850,851,852,860,861,862,863)
replace industry = 17 if inlist(ind1990,812,820,821,822,830,831,832,840,870,871)
replace industry = 18 if inlist(ind1990,800,801,802,810,872)
replace industry = 19 if inlist(ind1990,873,880,881,900,901,910,921,922,930,931,932)
drop if missing(industry)

* Union coverage uses outgoing rotation groups in the basic monthly survey.
generate byte union_sample = asecflag != 1 & eligorg == 1 & inlist(mish,4,8) ///
    & inrange(classwkr,20,28) & classwkr != 26 & inlist(union,1,2,3) & earnwt > 0 & earnwt < .
generate double union_weight = cond(union_sample, earnwt, 0)
generate double covered_weight = cond(union_sample & inlist(union,2,3), earnwt, 0)

* The wage sample uses valid weekly earnings and usual weekly hours.
generate double wage_per_hour = earnweek/uhrsworkorg
generate byte wage_sample = eligorg == 1 & earnweek > 0 & earnweek < 9999.99 ///
    & uhrsworkorg > 0 & uhrsworkorg < 999 & earnwt > 0 & earnwt < . & inrange(wage_per_hour,1,150)
generate double wage_weight = cond(wage_sample, earnwt, 0)
generate double weighted_log_wage = cond(wage_sample, earnwt*ln(wage_per_hour), 0)
collapse (sum) union_weight covered_weight wage_weight weighted_log_wage, by(industry year)
generate double union_coverage = covered_weight/union_weight
isid industry year
save "4.US industry totals.dta", replace

use "4.US industry totals.dta", clear
collapse (sum) wage_weight weighted_log_wage, by(year)
assert wage_weight > 0
generate double national_log_wage = weighted_log_wage/wage_weight
sort year
assert year[1] == 2010 & _N == 6
generate double nominal_shift = national_log_wage - national_log_wage[1]
* U.S. Bureau of Labor Statistics, annual average CPI-U, U.S. city average,
* all items, 1982-84 = 100 (CUUR0000SA0).
generate double cpi_u = 218.056 if year == 2010
replace cpi_u = 229.594 if year == 2012
replace cpi_u = 236.736 if year == 2014
replace cpi_u = 240.007 if year == 2016
replace cpi_u = 251.107 if year == 2018
replace cpi_u = 258.811 if year == 2020
assert !missing(cpi_u,nominal_shift)
keep year cpi_u nominal_shift
save "4.US wage shifts.dta", replace

/* The two instruments use the same 55 industry-year cells as the
   wage-gap decomposition. Each observed baseline wave receives equal weight. */
use industry year gap_jt_std_new using "1.gap components.dta", clear
keep if inrange(year,2010,2020) & !missing(gap_jt_std_new)
isid industry year
assert _N == 55
merge 1:1 industry year using "4.US industry totals.dta", keep(master match) keepusing(union_coverage)
assert _merge == 3
drop _merge
merge m:1 year using "4.US wage shifts.dta", keep(master match)
assert _merge == 3
drop _merge
merge m:1 industry using "4.female employment shares.dta", keep(master match)
assert _merge == 3
drop _merge
assert !missing(union_coverage, nominal_shift, fem_share, cpi_u)

* The nominal interaction was stored as a Stata float before the CPI adjustment.
generate float nominal_interaction = fem_share*nominal_shift
generate double real_interaction = nominal_interaction - fem_share*ln(cpi_u/218.056)
bysort industry: egen double zb_B010 = mean(union_coverage)
bysort industry: egen double industry_real_mean = mean(real_interaction)
generate double zw_W002 = real_interaction - industry_real_mean
keep industry year zb_B010 zw_W002
isid industry year
save "1.instruments.dta", replace

* Pooled
use "1.cleaned data.dta", clear
merge m:1 industry year using "1.instruments.dta", keep(1 3) nogen
rename zb_B010 z_between
rename zw_W002 z_within
keep if eligible_raw == 1 & gap_j_nyears_new >= 2
drop if missing(industrychange, gap_j_bar_new, gap_jt_within_new, z_between, ///
    z_within, pid, year, industry, provcd, eduy, exper, exper2, marriage, ///
    urban, internet, log_fin, medsure, provcdchange)
isid pid year
sort industry year provcd gender pid

* Table 5. Joint maximum-likelihood IV-probit and Wald test of exogeneity.
ivprobit industrychange i.gender eduy exper exper2 marriage urban internet ///
    log_fin medsure provcdchange i.provcd i.year ///
    (gap_j_bar_new gap_jt_within_new = z_between z_within), ml vce(cluster pid)
assert e(converged) == 1
test (/athrho2_1 = 0) (/athrho3_1 = 0)

* Table 4. Auxiliary linear first stages on the actual IV-probit sample.
* The first-stage output reports the excluded-instrument F and conditional F.
* The linear system also reports the Kleibergen-Paap rank Wald F.
keep if e(sample)
ivreg2 industrychange i.gender eduy exper exper2 marriage urban internet ///
    log_fin medsure provcdchange i.provcd i.year ///
    (gap_j_bar_new gap_jt_within_new = z_between z_within), cluster(pid) ///
    partial(i.gender eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year) small first
assert e(sample) == 1

* Women
use "1.cleaned data.dta", clear
merge m:1 industry year using "1.instruments.dta", keep(1 3) nogen
rename zb_B010 z_between
rename zw_W002 z_within
keep if eligible_raw == 1 & gap_j_nyears_new >= 2 & gender == 0
drop if missing(industrychange, gap_j_bar_new, gap_jt_within_new, z_between, ///
    z_within, pid, year, industry, provcd, eduy, exper, exper2, marriage, ///
    urban, internet, log_fin, medsure, provcdchange)
isid pid year
sort industry year provcd gender pid

* Table 5. Joint maximum-likelihood IV-probit and Wald test of exogeneity.
ivprobit industrychange eduy exper exper2 marriage urban internet ///
    log_fin medsure provcdchange i.provcd i.year ///
    (gap_j_bar_new gap_jt_within_new = z_between z_within), ml vce(cluster pid)
assert e(converged) == 1
test (/athrho2_1 = 0) (/athrho3_1 = 0)

* Table 4. Auxiliary linear first stages on the actual IV-probit sample.
* The first-stage output reports the excluded-instrument F and conditional F.
* The linear system also reports the Kleibergen-Paap rank Wald F.
keep if e(sample)
ivreg2 industrychange eduy exper exper2 marriage urban internet ///
    log_fin medsure provcdchange i.provcd i.year ///
    (gap_j_bar_new gap_jt_within_new = z_between z_within), cluster(pid) ///
    partial(eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year) small first
assert e(sample) == 1

* Men
use "1.cleaned data.dta", clear
merge m:1 industry year using "1.instruments.dta", keep(1 3) nogen
rename zb_B010 z_between
rename zw_W002 z_within
keep if eligible_raw == 1 & gap_j_nyears_new >= 2 & gender == 1
drop if missing(industrychange, gap_j_bar_new, gap_jt_within_new, z_between, ///
    z_within, pid, year, industry, provcd, eduy, exper, exper2, marriage, ///
    urban, internet, log_fin, medsure, provcdchange)
isid pid year
sort industry year provcd gender pid

* Table 5. Joint maximum-likelihood IV-probit and Wald test of exogeneity.
ivprobit industrychange eduy exper exper2 marriage urban internet ///
    log_fin medsure provcdchange i.provcd i.year ///
    (gap_j_bar_new gap_jt_within_new = z_between z_within), ml vce(cluster pid)
assert e(converged) == 1
test (/athrho2_1 = 0) (/athrho3_1 = 0)

* Table 4. Auxiliary linear first stages on the actual IV-probit sample.
* The first-stage output reports the excluded-instrument F and conditional F.
* The linear system also reports the Kleibergen-Paap rank Wald F.
keep if e(sample)
ivreg2 industrychange eduy exper exper2 marriage urban internet ///
    log_fin medsure provcdchange i.provcd i.year ///
    (gap_j_bar_new gap_jt_within_new = z_between z_within), cluster(pid) ///
    partial(eduy exper exper2 marriage urban internet log_fin medsure provcdchange i.provcd i.year) small first
assert e(sample) == 1
