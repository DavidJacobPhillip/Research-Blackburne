* Adapted for Jenner: macros/hanlon_paper/Winsorize_Macro.sas defines %winsor but the repo calls it only
  from h2.sas, deep inside a long multi-step pipeline that itself depends on WRDS-licensed Compustat data.
  This bundle exercises %winsor directly -- unmodified, copied byte-for-byte below -- against a small mock
  dataset of a noisy financial ratio with a couple of deliberate outliers, so the trimming/winsorizing logic
  itself (PROC UNIVARIATE percentiles + array-based clipping) is what gets tested;

*****************************************
Trim or winsorize macro
* byvar = none for no byvar;
* type  = delete/winsor (delete will trim, winsor will winsorize;
*dsetin = dataset to winsorize/trim;
*dsetout = dataset to output with winsorized/trimmed values;
*byvar = subsetting variables to winsorize/trim on;
****************************************;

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


* caller: winsorize a noisy PTBI-like ratio at the 10th/90th percentiles;
data raw_ratios;
    input gvkey $6. ptbi;
    datalines;
100001 0.081
100002 0.093
100003 0.077
100004 5.412
100005 0.065
100006 0.071
100007 0.088
100008 0.069
100009 -3.220
100010 0.079
100011 0.084
100012 0.073
;
run;

%winsor(dsetin=raw_ratios, dsetout=ratios_winsorized, byvar=none, vars=ptbi, type=winsor, pctl=10 90);

proc print data=ratios_winsorized;
    var gvkey ptbi;
run;
