* This homework focuses on retrieving the financial ratios for Dell, Microsoft, and Apple for the past 5 years;
* Adapted for Jenner: the original script calls %getcompfunda, a macro that pulls from a WRDS/Compustat
  libname (comp.funda / comp.names / comp.company) that requires paid academic credentials. This bundle
  inlines the 15 rows of AAPL/MSFT/DELL data drawn directly from the repo's own committed
  h1_ratios/compdata.csv (the captured output of that same macro call) as DATALINES, so the
  ratio-calculation DATA step below -- the actual logic this homework is testing -- runs unmodified
  against real numbers from the author's own run;

data compdata;
    length gvkey $6 tic $8;
    input gvkey $ fyear tic $ sale rect at invt ni recd cogs ppegt ppent dp;
    datalines;
001690 2015 AAPL 233715.0000 30343.0000 290479.0000 2349.0000 53394.0000 82.0000 129589.0000 49257.0000 22471.0000 10500.0000
001690 2016 AAPL 215091.0000 29299.0000 321686.0000 2132.0000 45687.0000 53.0000 121576.0000 61245.0000 27010.0000 9800.0000
001690 2017 AAPL 229234.0000 35673.0000 375319.0000 4855.0000 48351.0000 58.0000 131648.0000 75076.0000 33783.0000 9400.0000
001690 2018 AAPL 265359.0000 48995.0000 365725.0000 3956.0000 59531.0000 . 152853.0000 90403.0000 41304.0000 10903.0000
001690 2019 AAPL 260174.0000 45804.0000 338516.0000 4106.0000 55256.0000 . 149235.0000 95957.0000 37378.0000 12547.0000
012141 2015 MSFT 93580.0000 17908.0000 176223.0000 2902.0000 12193.0000 335.0000 27638.0000 32337.0000 14731.0000 5400.0000
012141 2016 MSFT 85320.0000 18277.0000 193694.0000 2251.0000 16798.0000 426.0000 26902.0000 38156.0000 18356.0000 5878.0000
012141 2017 MSFT 89950.0000 19792.0000 241086.0000 2181.0000 21204.0000 405.0000 26461.0000 47913.0000 23734.0000 7800.0000
012141 2018 MSFT 110360.0000 26481.0000 258848.0000 2662.0000 16571.0000 377.0000 28453.0000 65369.0000 36146.0000 9900.0000
012141 2019 MSFT 125843.0000 29524.0000 286556.0000 2063.0000 39240.0000 411.0000 31310.0000 79186.0000 43856.0000 11600.0000
014489 2015 DELL . . . . . . . . . .
014489 2016 DELL 61642.0000 12642.0000 118206.0000 2538.0000 -1672.0000 46.0000 45829.0000 13114.0000 5653.0000 4839.0000
014489 2017 DELL 78660.0000 15096.0000 122281.0000 2678.0000 -3728.0000 . 53234.0000 13273.0000 5390.0000 8634.0000
014489 2018 DELL 90621.0000 16769.0000 111820.0000 3649.0000 -2310.0000 . 60864.0000 13607.0000 5259.0000 7746.0000
014489 2019 DELL 92154.0000 17379.0000 118861.0000 3281.0000 4616.0000 203.0000 59410.0000 16407.0000 7835.0000 6143.0000
;
run;

/* CALCULATING RATIOS
---------------------- */
data ratios (keep = fyear tic sale rect at invt
                    ACR_turnover_ratio R_collection_days return_on_assets profit_margin sales_turnover_ratio inv_turnover_ratio
                    pct_uncollect sales_growth inv_turnover_ratio avg_days_inv deprec_gross_plant deprec_net_plant);


    set compdata;
    * lagging the required variables;
    rect_lag = lag1(rect);
    at_lag = lag1(at);
    inv_lag = lag1(invt);
    gross_deprec_lag = lag1(ppegt);
    net_deprec_lag = lag1(ppent);

    * removing 2014 values from the list;
    if fyear = 2014 then delete;

    * accounts recievable turnover ratio;
    ACR_turnover_ratio = 2 * sale / (rect + rect_lag);

    * recievables collection period;
    R_collection_days = 365 / (2 * sale / (rect + rect_lag));

    * return on assets ratio;
    return_on_assets = 2 * ni / (at + at_lag);

    * profit margin ratio;
    profit_margin = ni / sale;

    * sales turnover ratio;
    sales_turnover_ratio = 2 * sale / (at + at_lag);

    * percent uncollectibles;
    pct_uncollect = (recd / rect) * 100;

    * sales growth;
    sales_growth = ((sale / lag1(sale)) * 100) - 100;

    * inventory turnover ratio;
    inv_turnover_ratio = 2 * cogs / (invt + inv_lag);

    * average days in inventory;
    avg_days_inv = 365 / (2 * cogs / (invt + inv_lag));

    * depreciable life of gross plant;
    deprec_gross_plant = ((PPEGT + gross_deprec_lag)/2)/DP;

    * depreciable life of net plant;
    deprec_net_plant = ((PPENT + net_deprec_lag)/2)/DP;

run;

proc print data=ratios;
run;
