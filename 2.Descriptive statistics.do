* Table 1. Descriptive statistics
* Run from the replication package root after preparing the cleaned data.
version 18.0
set more off
set linesize 160

use "1.cleaned data.dta", clear
keep if sample_FULL == 1

* Full-sample counts, means, and standard deviations.
tabulate industrychange
tabstat industrychange gap_jt_std_new gap_j_bar_new gap_jt_within_new ///
    age eduy exper marriage urban internet log_fin medsure provcdchange gender, ///
    statistics(n mean sd) columns(statistics)

* Stayers (0) and movers (1).
tabstat gap_jt_std_new gap_j_bar_new gap_jt_within_new ///
    age eduy exper marriage urban internet log_fin medsure provcdchange gender, ///
    by(industrychange) statistics(n mean sd) columns(statistics) nototal

* Two-sided tests of the mean difference: stayers minus movers.
* The original table calculations used Stata's equal-variance test.
* The current manuscript note specifies unequal variances.
* Both tests give the same significance stars on the original sample.
ttest gap_jt_std_new, by(industrychange)
ttest gap_j_bar_new, by(industrychange)
ttest gap_jt_within_new, by(industrychange)
ttest age, by(industrychange)
ttest eduy, by(industrychange)
ttest exper, by(industrychange)
ttest marriage, by(industrychange)
ttest urban, by(industrychange)
ttest internet, by(industrychange)
ttest log_fin, by(industrychange)
ttest medsure, by(industrychange)
ttest provcdchange, by(industrychange)
ttest gender, by(industrychange)
