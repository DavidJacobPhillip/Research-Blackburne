* Adapted for Jenner: h2.sas replicates Hanlon's book-tax-differences paper. The full original pipeline
  starts with %getcompfunda (WRDS/Compustat, paid academic access) and derives avg_at / PTBI_AHEAD via a
  self-referencing lag-and-lead DATA step over the raw Compustat panel. This bundle substitutes mock,
  already-lagged firm-year rows (avg_at, ptbi_lead, mii_lead, avg_at_lead pre-computed, as data_all_vars
  would produce them) for 8 firm-years across 3 firms, so the ratio construction, winsorizing, and both
  regression tables below -- the actual empirical logic of the replication -- run unmodified on the
  author's own formulas;

%macro winsor(dsetin=, dsetout=, byvar=none, vars=, type=winsor, pctl=1 99);

%if &dsetout = %then %let dsetout = &dsetin;

%let varL=;
%let varH=;
%let xn=1;

%do %until ( %scan(&vars,&xn)= );
    %let token = %scan(&vars,&xn);
    %let varL = &varL &token.L;
    %let varH = &varH &token.H;
    %let xn=%EVAL(&xn + 1);
%end;

%let xn=%eval(&xn-1);

data xtemp;
    set &dsetin;
    run;

%if &byvar = none %then %do;

    data xtemp;
        set xtemp;
        xbyvar = 1;
        run;

    %let byvar = xbyvar;

%end;

proc sort data = xtemp;
    by &byvar;
    run;

proc univariate data = xtemp noprint;
    by &byvar;
    var &vars;
    output out = xtemp_pctl PCTLPTS = &pctl PCTLPRE = &vars PCTLNAME = L H;
    run;

data &dsetout;
    merge xtemp xtemp_pctl;
    by &byvar;
    array trimvars{&xn} &vars;
    array trimvarl{&xn} &varL;
    array trimvarh{&xn} &varH;

    do xi = 1 to dim(trimvars);

        %if &type = winsor %then %do;
            if not missing(trimvars{xi}) then do;
              if (trimvars{xi} < trimvarl{xi}) then trimvars{xi} = trimvarl{xi};
              if (trimvars{xi} > trimvarh{xi}) then trimvars{xi} = trimvarh{xi};
            end;
        %end;

        %else %do;
            if not missing(trimvars{xi}) then do;
              if (trimvars{xi} < trimvarl{xi}) then delete;
              if (trimvars{xi} > trimvarh{xi}) then delete;
            end;
        %end;

    end;
    drop &varL &varH xbyvar xi;
    run;

%mend winsor;


* mock stand-in for data all_vars: 8 firm-years, 3 firms, with avg_at / ptbi_lead / mii_lead /
  avg_at_lead already computed the way the original lag-and-lead DATA step would have produced them;
data all_vars;
    length gvkey $6 fic $3;
    input gvkey $ fyear pi mii avg_at ptbi_lead mii_lead avg_at_lead
          OANCF TXPD XIDOC txt txdi TXDFED TXDFO IB SEQ prcc_f csho CEQ DLC DLTT SPI fic $ sic tlcf;
    datalines;
100001 1995 812 12 5100 895 15 5300 640 210 5 240 40 60 30 620 3900 41.2 95 1050 320 610 88 USA 3670 .
100001 1996 895 15 5300 940 18 5500 700 225 4 260 45 55 35 700 4100 44.0 95 1080 330 590 60 USA 3670 .
100002 1995 210 5 1800 245 6 1950 150 60 1 70 12 10 8 190 1200 12.5 60 380 90 210 5 USA 2834 .
100002 1996 245 6 1950 260 7 2000 165 65 2 75 14 11 9 205 1250 13.1 60 400 95 205 4 USA 2834 .
100003 1995 3400 40 22000 3650 45 23500 2800 900 15 980 180 200 120 2600 15400 88.0 210 4900 1500 2600 340 USA 3674 .
100003 1996 3650 45 23500 3810 50 24100 2950 940 18 1020 190 210 130 2740 15900 92.5 210 5100 1550 2650 355 USA 3674 .
100003 1997 3810 50 24100 . . . 3050 970 20 1060 200 215 135 2850 16200 95.0 210 5250 1600 2700 360 USA 3674 .
100002 1997 260 7 2000 . . . 175 68 2 78 15 12 10 215 1300 13.8 60 415 100 210 6 USA 2834 .
;
run;

* calculate the other ratios;
data scaled_values;
    set all_vars;

    * pre-tax book income;
    if avg_at>0 then PTBI = DIVIDE((pi - MII), avg_at);

    * year ahead pre-tax book income;
    if avg_at_lead>0 then PTBI_AHEAD = DIVIDE((ptbi_lead - mii_lead), avg_at_lead);

    * pre-tax cash flow;
    if avg_at>0 then PTCF = DIVIDE((OANCF + TXPD - XIDOC), avg_at);

    *current tax;
    current_tax = (txt-txdi)/0.35;
    if avg_at>0 then CURTAX = DIVIDE(current_tax, avg_at);

    * deferred tax expense;
    def_tax_expense = TXDFED+TXDFO;
    if def_tax_expense=. then
        def_tax_expense = TXDI;

    if avg_at>0 then DTE = DIVIDE(((def_tax_expense)/0.35), avg_at);

    * pre-tax accruals;
    PTACC = PTBI - PTCF;

    * earnings/avg shareholder's equity;
    ROE = DIVIDE(IB, SEQ);

    * market value of equity;
    MVE = prcc_f * csho;

    * book value to market value of equity ratio;
    BM = DIVIDE(CEQ, MVE);

    * effective tax rate;
    ETR = DIVIDE(TXT, PI);

    * current effective tax rate;
    CETR = DIVIDE((TXT - TXDI), PI);

    * deb-to-equity ratio;
    LEVERAGE = DIVIDE((DLC + DLTT), SEQ);

    * special items;
    SPECITEMS = DIVIDE(SPI, avg_at);

run;


data filter_ratios;
    set scaled_values;

    if mve =. then delete;

    * get firms from the USA;
    if fic ~= "USA" then delete;

    if ptbi =. then delete;

    if ptbi_ahead =. then delete;

    if ptcf =. then delete;

    if dte =. then delete;

    * filter out pre-tax income (financial loss);
    if ptbi <= 0 then delete;

    * filter out negative current tax expense;
    if curtax <=0 then delete;

    * filter out positive tax loss carry forward;
    if tlcf =. then tlcf = 0;
    if tlcf ~=0 then delete;

    * filter out financial services and utilities;
    industry_code = FLOOR(sic/100);
    if (60 <= industry_code <= 69 or industry_code = 49) then delete;
run;


* winsorize the ratios;
 %winsor(dsetin=filter_ratios, dsetout=ratios_winsorized, byvar=none, vars=ptbi_ahead ptbi dte ptcf ptacc curtax, type=winsor, pctl=1 99);



*==============================================;
* Table 1
*==============================================;
* Panel A: Descriptive statistics;
proc means data=ratios_winsorized mean stddev q1 median q3;
    var ptbi_ahead ptbi ptcf ptacc dte avg_at curtax;
run;

* Panel B: Pearsona and Spearman Correlations;
proc corr data=ratios_winsorized Pearson Spearman;
    var ptbi_ahead ptbi ptcf ptacc dte;
    with ptbi_ahead ptbi ptcf ptacc dte;
run;



*==============================================;
* Table 3
*==============================================;
* panel A;
proc reg data=ratios_winsorized;
    model PTBI_AHEAD = PTBI;
run;
quit;
