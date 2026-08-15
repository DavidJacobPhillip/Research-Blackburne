* Adapted for Jenner: testmacro.sas calls %Daily_BHAR / %Monthly_BHAR from macros/BuyNHoldAbnormRets.sas,
  which read CRSP.dsf / CRSP.dsi / CRSP.msf / CRSP.msi -- WRDS-licensed CRSP stock and index librefs. This
  bundle points the CRSP libref at WORK and populates those four datasets with a small mock sample (same
  PERMNO/DATE/RET/ewretd/vwretd layout the macro expects) for GM (12369) and Lululemon (92203), the same
  two PERMNOs the repo's own testmacro.sas passes in. The macro body below is copied unmodified;

libname crsp (work);

data crsp.dsf;
    length PERMNO 8 DATE 8 RET 8;
    input PERMNO DATE :yymmdd10. RET;
    format DATE yymmdd10.;
    datalines;
12369 2016-01-04 -0.02958
12369 2016-01-05 0.00251
12369 2016-01-06 -0.01870
12369 2016-01-07 -0.02786
12369 2016-01-08 -0.00932
92203 2016-01-04 0.01203
92203 2016-01-05 -0.00871
92203 2016-01-06 0.02015
92203 2016-01-07 -0.01344
92203 2016-01-08 0.00988
;
run;

data crsp.dsi;
    length DATE 8 ewretd 8 vwretd 8;
    input DATE :yymmdd10. ewretd vwretd;
    format DATE yymmdd10.;
    datalines;
2016-01-04 -0.01203 -0.01532
2016-01-05 0.00189 0.00214
2016-01-06 -0.01309 -0.01417
2016-01-07 -0.02322 -0.02367
2016-01-08 -0.01067 -0.00987
;
run;

data crsp.msf;
    length PERMNO 8 DATE 8 RET 8;
    input PERMNO DATE :yymmdd10. RET;
    format DATE yymmdd10.;
    datalines;
12369 2016-01-29 -0.05389
12369 2016-02-29 0.01147
12369 2016-03-31 0.13725
92203 2016-01-29 0.02981
92203 2016-02-29 -0.03412
92203 2016-03-31 0.08874
;
run;

data crsp.msi;
    length DATE 8 ewretd 8 vwretd 8;
    input DATE :yymmdd10. ewretd vwretd;
    format DATE yymmdd10.;
    datalines;
2016-01-29 -0.04227 -0.05127
2016-02-29 0.00136 -0.00408
2016-03-31 0.07082 0.06596
;
run;

* macros/BuyNHoldAbnormRets.sas, inlined byte-for-byte (bundles are self-contained: only script.sas +
  autoexec.sas are ever uploaded, so %include of a sibling repo file cannot resolve on the server);

* gets daily buy and hold annual return;
%macro Daily_BHAR(dsetout=, permno=, startdate=, enddate=);

* Get the stock daily data;
data logRet;
    set CRSP.dsf(where=(PERMNO in &permno and &startDate<=DATE<=&endDate));
    LOG_RET = log10(1+RET);
    keep PERMNO LOG_RET
run;

* sum the logrets;
proc sql;
    create table logRetSum as
    select PERMNO, SUM(LOG_RET) as SUM_LOG_RET
    from logRet
    group by PERMNO;
quit;

* remove the log from returns;
data CompoundStock;
    set logRetSum;
    STOCK_RET = 10**SUM_LOG_RET;
    keep PERMNO STOCK_RET
run;

*====================================;
*====================================;

* get EW and VW market returns;
data marketRet;
    set crsp.dsi(where=(&startdate<=DATE<=&enddate));
    EW_LOG_RET = log10(1+ewretd);
    VW_LOG_RET = log10(1+vwretd);
    keep EW_LOG_RET ewretd VW_LOG_RET vwretd
run;

* sum the logs;
proc sql;
    create table marketRetSum as
    select SUM(EW_LOG_RET) as SUM_EW, SUM(VW_LOG_RET) as SUM_VW
    from marketRet
quit;

* remove logs from returns;
data CalcBHAR;
    set marketRetSum;
    EWR = 10**SUM_EW;
    VWR = 10**SUM_VW;
run;

* merge stock return and market return;
proc sql;
    create table BHAR_DAILY as
    select s.*, m.*
    from CalcBHAR as m, CompoundStock as s;
quit;

* calculate the buy and hold return;
data &dsetout;
    set BHAR_DAILY;
    EW_BHAR = STOCK_RET - EWR;
    VW_BHAR = STOCK_RET - VWR;
    keep PERMNO STOCK_RET EWR VWR EW_BHAR VW_BHAR
run;

%mend Daily_BHAR;


* gets monthly buy and hold annual return;
%macro Monthly_BHAR(dsetout=, permno=, startdate=, enddate=);

* Get the stock monthly data;
data logRet;
    set CRSP.msf(where=(PERMNO in &permno and &startDate<=DATE<=&endDate));
    LOG_RET = log10(1+RET);
    keep PERMNO LOG_RET
run;

* sum the logrets;
proc sql;
    create table logRetSum as
    select PERMNO, SUM(LOG_RET) as SUM_LOG_RET
    from logRet
    group by PERMNO;
quit;

* remove the log from returns;
data CompoundStock;
    set logRetSum;
    STOCK_RET = 10**SUM_LOG_RET;
    keep PERMNO STOCK_RET
run;

*====================================;
*====================================;

* get EW and VW market returns;
data marketRet;
    set crsp.msi(where=(&startdate<=DATE<=&enddate));
    EW_LOG_RET = log10(1+ewretd);
    VW_LOG_RET = log10(1+vwretd);
    keep EW_LOG_RET ewretd VW_LOG_RET vwretd
run;

* sum the logs;
proc sql;
    create table marketRetSum as
    select SUM(EW_LOG_RET) as SUM_EW, SUM(VW_LOG_RET) as SUM_VW
    from marketRet
quit;

* remove logs from returns;
data CalcBHAR;
    set marketRetSum;
    EWR = 10**SUM_EW;
    VWR = 10**SUM_VW;
run;

* merge stock return and market return;
proc sql;
    create table BHAR_MONTHLY as
    select s.*, m.*
    from CalcBHAR as m, CompoundStock as s;
quit;

* calculate the buy and hold return;
data &dsetout;
    set BHAR_MONTHLY;
    EW_BHAR = STOCK_RET - EWR;
    VW_BHAR = STOCK_RET - VWR;
    keep PERMNO STOCK_RET EWR VWR EW_BHAR VW_BHAR
run;

%mend Monthly_BHAR;

%Daily_BHAR(dsetout=BHARD, permno=(12369 92203), startdate='01JAN2016'd, enddate='31JAN2016'd);
%Monthly_BHAR(dsetout=BHARM, permno=(12369 92203), startdate='01JAN2016'd, enddate='31MAR2016'd);

proc print data=BHARD;
    title "Daily Data";
run;
proc print data=BHARM;
    title "Monthly Data";
run;
