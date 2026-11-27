/*==================================================
  Merge the harmonized CFPS wave files
  Set Stata's working directory to the replication folder.
  Run one wave at a time, then append the seven waves.
==================================================*/
version 18.0
set more off

/*==================================================
  2022: family economy, family roster, and individual files
==================================================*/
use "2022fameco.dta", clear
merge m:1 fid22 pid using "2022famcof.dta", keep(3) nogen
merge m:1 fid22 pid using "2022adult.dta", keep(3) nogen
save "2022cfps.dta", replace

/*==================================================
  2020: family economy, family roster, and individual files
==================================================*/
use "2020fameco.dta", clear
merge m:1 fid20 pid using "2020famcof.dta", keep(3) nogen
merge m:1 fid20 pid using "2020adult.dta", keep(3) nogen
save "2020cfps.dta", replace

/*==================================================
  2018: family economy, family roster, and individual files
==================================================*/
use "2018fameco.dta", clear
merge m:1 fid18 pid using "2018famcof.dta", keep(3) nogen
merge m:1 fid18 pid using "2018adult.dta", keep(3) nogen
save "2018cfps.dta", replace

/*==================================================
  2016: family economy, family roster, and individual files
==================================================*/
use "2016fameco.dta", clear
merge m:1 fid16 pid using "2016famcof.dta", keep(3) nogen
merge m:1 fid16 pid using "2016adult.dta", keep(3) nogen
save "2016cfps.dta", replace

/*==================================================
  2014: family economy, family roster, and individual files
==================================================*/
use "2014fameco.dta", clear
merge m:1 fid14 pid using "2014famcof.dta", keep(3) nogen
merge m:1 fid14 pid using "2014adult.dta", keep(3) nogen
save "2014cfps.dta", replace

/*==================================================
  2012: family economy, family roster, and individual files
==================================================*/
use "2012fameco.dta", clear
merge m:1 fid12 pid using "2012famcof.dta", keep(3) nogen
merge m:1 fid12 pid using "2012adult.dta", keep(3) nogen
save "2012cfps.dta", replace

/*==================================================
  2010: family economy, family roster, and individual files
==================================================*/
use "2010fameco.dta", clear
merge m:1 fid10 pid using "2010famcof.dta", keep(3) nogen
merge m:1 fid10 pid using "2010adult.dta", keep(3) nogen
save "2010cfps.dta", replace

/*==================================================
  Append the seven waves and attach the county identifiers
==================================================*/
**append
use "2022cfps.dta",clear
append using "2020cfps.dta"
append using "2018cfps.dta"
append using "2016cfps.dta"
append using "2014cfps.dta"
append using "2012cfps.dta"
append using "2010cfps.dta"
merge m:1 countyid using "CFPS county crosswalk.dta", nogen
label var provname	"受访所在省份"
label var cityname	"受访所在城市"
label var countyname	"受访所在区县"
save "2010-2022 CFPS unbalanced panel.dta",replace

/*==================================================
  Job characteristics for Tables 9 and 10
  Set Stata's working directory to the replication folder.
  Place the five CFPS adult or person files in the repository root.
  Run this section before constructing the analysis panel.
==================================================*/

* Questions G2 (employer type) and G3011 (one-way commute, minutes).
* Both variables use the 2014-2022 waves. A later left merge leaves
* the 2010 and 2012 values missing.
use pid qg2 qg3011 using "cfps2014adult_201906.dta", clear
append using "cfps2016adult_201906.dta" ///
             "cfps2018person_202012.dta" ///
             "cfps2020person_202306.dta" ///
             "cfps2022person_202410.dta", ///
    keep(pid qg2 qg3011) generate(wave_file)
generate int year = 2014 + 2 * wave_file
generate long source_row = _n
drop if missing(pid)

rename qg2 employer_type
replace employer_type = . if employer_type < 0
mvdecode qg3011, mv(-10 -9 -8 -2 -1)

* For repeated person-wave records, use the last employer type and first commute.
bysort pid year (source_row): replace employer_type = employer_type[_N]
by pid year: keep if _n == 1

* Public employers are coded 1, 2 and 3. Code 77 remains available
* for the public-sector indicator to be set to missing during preprocessing.
label variable employer_type "Employer type in the baseline job (CFPS G2)"
label variable qg3011 "One-way commuting time in minutes (CFPS G3011)"
keep pid year employer_type qg3011
order pid year employer_type qg3011
isid pid year, sort
save "CFPS job characteristics.dta", replace
