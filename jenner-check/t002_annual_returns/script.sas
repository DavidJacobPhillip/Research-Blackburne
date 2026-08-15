/********************************************************************************************************************
*   Description: calculating the annual returns of General Motors based on CRSP monthly & daily data                *
*	Written by:		Santosh Ramesh																        			*
*	Date written:	August 27, 2021   																				*
* 	Date modified:	August 28, 2021																					*
*
*   Adapted for Jenner: the original script reads CRSP.msf / CRSP.dsf, WRDS-licensed librefs requiring a paid
*   academic subscription. This bundle inlines a small sample of GM (PERMNO 12369) monthly and daily returns
*   with the same column layout (PERMNO DATE RET) so the log-return / annualization logic below -- identical
*   to the original -- runs unmodified. Trimmed to GM only and 12 monthly + 20 daily rows to keep the bundle
*   small; the LULU block in the original repeats the exact same logic against a second PERMNO;
********************************************************************************************************************/

options errorabend;

/* GM Calculations */
* Monthly;

data GM_Monthly;
    length PERMNO 8 DATE 8 RET 8;
    input PERMNO DATE :yymmdd10. RET;
    format DATE yymmdd10.;

	LOG_RET=log10(1+RET);

    keep PERMNO DATE RET LOG_RET;
    datalines;
12369 2016-01-29 -0.05389
12369 2016-02-29 0.01147
12369 2016-03-31 0.13725
12369 2016-04-29 0.03014
12369 2016-05-31 0.02271
12369 2016-06-30 -0.03734
12369 2016-07-29 0.06034
12369 2016-08-31 -0.00299
12369 2016-09-30 0.02508
12369 2016-10-31 -0.03411
12369 2016-11-30 0.11258
12369 2016-12-30 0.05412
;
run;

proc means data=GM_Monthly sum noprint;
    var LOG_RET;
	output out=GM_Monthly_Sum
	sum = LOG_RET_SUM;
run;

data GM_Monthly_Annual;
	set GM_Monthly_Sum;

	ANNUAL_RETURN=(10**LOG_RET_SUM - 1);
run;

proc print data=GM_Monthly_Annual;
	title 'GM Monthly 01/29/2016 - 12/30/2016';
run;

* Daily;
data GM_Daily;
    length PERMNO 8 DATE 8 RET 8;
    input PERMNO DATE :yymmdd10. RET;
    format DATE yymmdd10.;

	LOG_RET=log10(1+RET);

    keep PERMNO DATE RET LOG_RET;
    datalines;
12369 2016-01-04 -0.02958
12369 2016-01-05 0.00251
12369 2016-01-06 -0.01870
12369 2016-01-07 -0.02786
12369 2016-01-08 -0.00932
12369 2016-01-11 0.01108
12369 2016-01-12 0.01642
12369 2016-01-13 -0.02481
12369 2016-01-14 0.02245
12369 2016-01-15 -0.02034
12369 2016-01-19 -0.00591
12369 2016-01-20 -0.01423
12369 2016-01-21 0.00822
12369 2016-01-22 0.03251
12369 2016-01-25 -0.01549
12369 2016-01-26 0.01397
12369 2016-01-27 -0.00842
12369 2016-01-28 0.00934
12369 2016-01-29 0.02613
12369 2016-02-01 -0.00612
;
run;

proc means data=GM_Daily sum noprint;
    var LOG_RET;
	output out=GM_Daily_Sum
	sum = LOG_RET_SUM;
run;

data GM_Daily_Annual;
	set GM_Daily_Sum;

	ANNUAL_RETURN=(10**LOG_RET_SUM - 1);
run;

proc print data=GM_Daily_Annual;
	title 'GM Daily sample (20 trading days)';
run;
