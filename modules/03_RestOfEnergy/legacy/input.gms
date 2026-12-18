*' @title RestOfEnergy Inputs
*' @code

*---
table i03DataGrossInlCons(allCy,EFS,YTIME)	      "Data for Gross Inland Conusmption (Mtoe)"
$ondelim
$include"./iDataGrossInlCons.csv"
$offdelim
;
*---
table i03DataOwnConsEne(allCy,SSBS,EFS,YTIME)	      "Data for Consumption of Energy Branch (Mtoe)"
$ondelim
$include"./iDataOwnConsEne.csv"
$offdelim
;
*---
table i03FeedTransfr(allCy,EFS,YTIME)	          "Feedstocks in Transfers (Mtoe)"
$ondelim
$include"./iSuppTransfers.csv"
$offdelim
;
*---
table i03PrimProd(allCy,EFS,YTIME)	              "Primary Production (Mtoe)"
$ondelim
$include"./iPrimProd.csv"
$offdelim
;
i03PrimProd(allCy,"STE",YTIME) = 0;
*---
table i03OutTotTransfProcess(allCy,SSBS,EFS,YTIME)	      "Total transformation output of supply sectors (Mtoe)"	
$ondelim
$include"./iOutTransfProcess.csv"
$offdelim
;
*---
table i03InpTotTransfProcess(allCy,SSBS,EFS,YTIME)	      "Total transformation input of supply sectors (Mtoe)"	
$ondelim
$include"./iInpTransfProcess.csv"
$offdelim
;
*---
table i03RateEneBranCons(allCy,SSBS,EFS,YTIME)	      "Rate of Energy Branch Consumption over total transformation output (1)"
$ondelim
$include"./iRatioBranchOwnCons.csv"
$offdelim
;
*---
i03FeedTransfr(allCy,EFS,YTIME) = 0; !!FIXME: i03DataGrossInlCons must be correct to use transfers
*--
* FIXME:
* IEA TES doesn't sum up to each data, due to incorrect transformation input mappings. 
* Author: mmadianos
i03DataGrossInlCons(allCy,EFS,YTIME)$DATAY(YTIME) =
sum(DSBS,imFuelCons(allCy,DSBS,EFS,YTIME)) +
SUM(SSBS,
  i03DataOwnConsEne(allCy,SSBS,EFS,YTIME) -
  i03InpTotTransfProcess(allCy,SSBS,EFS,YTIME)
) +
imDistrLosses(allCy,EFS,YTIME) -
i03FeedTransfr(allCy,EFS,YTIME);
*---
i03RateImpGrossInlCons(allCy,EFS,YTIME)$DATAY(YTIME) = 
(
  imFuelTrade(allCy,"IMPORTS",EFS,YTIME) / 
  i03DataGrossInlCons(allCy,EFS,YTIME)
)$i03DataGrossInlCons(allCy,EFS,YTIME);
i03RateImpGrossInlCons(allCy,EFS,YTIME) = min(1, i03RateImpGrossInlCons(allCy,EFS,YTIME)); !! Ensure it is in [-1,1]
*---
i03RateExpTotImp(allCy,EFS,YTIME)$DATAY(YTIME) =
(
  imFuelTrade(allCy,"EXPORTS",EFS,YTIME) /
  SUM(runCy2, imFuelTrade(runCy2,"IMPORTS",EFS,YTIME))
)$SUM(runCy2, imFuelTrade(runCy2,"IMPORTS",EFS,YTIME));
i03RateExpTotImp(allCy,EFS,YTIME) = (i03RateExpTotImp(allCy,EFS,YTIME) / sum(runCy2,i03RateExpTotImp(runCy2,EFS,YTIME)))$sum(runCy2,i03RateExpTotImp(runCy2,EFS,YTIME));
parameter i03PolDstrbtnLagCoeffPriOilPr(kpdl)	  "Polynomial Distribution Lag Coefficients for primary oil production (1)"
/
a1 1.666706504,
a2 1.333269594,
a3 1.000071707,
a4 0.666634797,
a5 0.33343691
/;
*---
i03DataOwnConsEne(runCy,SSBS,EFS,YTIME)$(i03DataOwnConsEne(runCy,SSBS,EFS,YTIME) < 1e-4) = 0;
*---
i03TotEneBranchCons(runCy,EFS,YTIME) = SUM(SSBS,i03DataOwnConsEne(runCy,SSBS,EFS,YTIME));
*---
*i03ResRefCapacity(runCy,YTIME) = i03SupResRefCapacity(runCy,"REF_CAP_RES",YTIME);
*---
i03RateEneBranCons(runCy,SSBS,EFS,YTIME)$AN(YTIME) = i03RateEneBranCons(runCy,SSBS,EFS,"%fBaseY%");
i03RateEneBranCons(runCy,SSBS,EFS,YTIME)$(i03RateEneBranCons(runCy,SSBS,EFS,YTIME)  < 1e-6) = 0;
*---
imRateLossesFinCons(runCy,EFS,YTIME) = 
[
  imDistrLosses(runCy,EFS,YTIME) /
  (sum(DSBS,imFuelCons(runCy,DSBS,EFS,YTIME)) + i03PrimProd(runCy,"CRO",YTIME)$sameas("CRO",EFS))
]$(sum(DSBS,imFuelCons(runCy,DSBS,EFS,YTIME)) + i03PrimProd(runCy,"CRO",YTIME)$sameas("CRO",EFS));
imRateLossesFinCons(runCy,EFS,YTIME)$AN(YTIME) = imRateLossesFinCons(runCy,EFS,"%fBaseY%");
imRateLossesFinCons(runCy,"H2F",YTIME) = imRateLossesFinCons(runCy,"ELC",YTIME);
*---
i03RatioPrimaryFuels(runCy,EFS,YTIME)$DATAY(YTIME) = 
(
  i03PrimProd(runCy,EFS,YTIME) / 
  (i03PrimProd(runCy,EFS,YTIME) + SUM(SSBS,i03OutTotTransfProcess(runCy,SSBS,EFS,YTIME)))
)$(i03PrimProd(runCy,EFS,YTIME) + SUM(SSBS,i03OutTotTransfProcess(runCy,SSBS,EFS,YTIME))) +
(
  SUM(runCyL,i03PrimProd(runCyL,EFS,YTIME)) / 
  (SUM(runCyL,i03PrimProd(runCyL,EFS,YTIME)) + SUM(runCyL,SUM(SSBS,i03OutTotTransfProcess(runCyL,SSBS,EFS,YTIME))) + 1e-6)
)$(not (i03PrimProd(runCy,EFS,YTIME) + SUM(SSBS,i03OutTotTransfProcess(runCy,SSBS,EFS,YTIME))));
i03RatioPrimaryFuels(runCy,EFS,YTIME) = round(i03RatioPrimaryFuels(runCy,EFS,YTIME), 3);
*---
i03InputEffSupply(runCy,SSBS,EFS,YTIME)$DATAY(YTIME) = 
(
  -i03InpTotTransfProcess(runCy,SSBS,EFS,YTIME) / 
  SUM(EFS2, i03OutTotTransfProcess(runCy,SSBS,EFS2,YTIME))
)$SUM(EFS2, i03OutTotTransfProcess(runCy,SSBS,EFS2,YTIME)) +
(
  -SUM(runCyL,i03InpTotTransfProcess(runCyL,SSBS,EFS,YTIME)) / 
  (SUM((runCyL,EFS2),i03OutTotTransfProcess(runCyL,SSBS,EFS2,YTIME)) + 1e-6)
)$(not SUM(EFS2, i03OutTotTransfProcess(runCy,SSBS,EFS2,YTIME)));
*---
i03ratioTransfInputIS_TRANSF(runCy,IS_TRANSF,EFS,YTIME)$DATAY(YTIME) = 
(
  -i02ISTransfInEF(runCy,IS_TRANSF,EFS,YTIME) /
  SUM(EFS2,i02ISTransfOutEF(runCy,IS_TRANSF,EFS2,YTIME))
)$SUM(EFS2,i02ISTransfOutEF(runCy,IS_TRANSF,EFS2,YTIME));
*---
i03ratioOwnEnergyIS_TRANSF(runCy,IS_TRANSF,EFS,YTIME)$DATAY(YTIME) = 
(
  i02OwnEnergyTransf(runCy,IS_TRANSF,EFS,YTIME) /
  SUM(EFS2,i02ISTransfOutEF(runCy,IS_TRANSF,EFS2,YTIME))
)$SUM(EFS2,i02ISTransfOutEF(runCy,IS_TRANSF,EFS2,YTIME));
i03ratioOwnEnergyIS_TRANSF("FRA","COKEOVS",EFS,"%fBaseY%") = i03ratioOwnEnergyIS_TRANSF("FRA","COKEOVS",EFS,"2017");

* LINKS with INDUSTRIAL MODELS

table i03FinalEnergyITOM(allCy,DSBS,EFS,YTIME)	      "Final Energy from ITOM (Mtoe)"	
$ondelim
$include"./iFinalEnergyItom.csv"
$offdelim
;

table i03FinalEnergyFORECAST(allCy,DSBS,EFS,YTIME)	      "Final Energy from FORECAST (Mtoe)"	
$ondelim
$include"./iFinalEnergyForecast.csv"
$offdelim
;
table i03FinalEnergyIND(allCy,DSBS,EFS,YTIME);
if (p03LinkITOM = 1) then
  i03FinalEnergyIND(allCy,DSBS,EFS,YTIME) = i03FinalEnergyITOM(allCy,DSBS,EFS,YTIME);
elseif (p03LinkFORECAST = 1) then
  i03FinalEnergyIND(allCy,DSBS,EFS,YTIME) = i03FinalEnergyFORECAST(allCy,DSBS,EFS,YTIME);
endif;
  
table i03RatioITOM2025(allCy,DSBS,EFS,YTIME);
i03RatioITOM2025(allCy,DSBS,EFS,YTIME) = 0;
table i03RatioITOM(allCy,DSBS,EFS,YTIME)	      "Ratio for each sector and energy form (ITOM)"	
$ondelim
$include"./iRatioITOM.csv"
$offdelim
;
i03RatioITOM2025(allCy,DSBS,EFS,YTIME)$(ord(YTIME)>15) = min(1,i03RatioITOM(allCy,DSBS,EFS,"2025"));


table i03RatioFORECAST2025(allCy,DSBS,EFS,YTIME);
i03RatioFORECAST2025(allCy,DSBS,EFS,YTIME) = 0;
table i03RatioFORECAST(allCy,DSBS,EFS,YTIME)	      "Ratio for each sector and energy form (FORECAST)"	
$ondelim
$include"./iRatioFORECAST.csv"
$offdelim
;
i03RatioFORECAST2025(allCy,DSBS,EFS,YTIME)$(ord(YTIME)>15) = min(1,i03RatioFORECAST(allCy,DSBS,EFS,"2025"));

table i03RatioIND2025(allCy,DSBS,EFS,YTIME);
if (p03LinkITOM = 1) then
  i03RatioIND2025(allCy,DSBS,EFS,YTIME) = i03RatioITOM2025(allCy,DSBS,EFS,YTIME);
elseif (p03LinkFORECAST = 1) then
  i03RatioIND2025(allCy,DSBS,EFS,YTIME) = i03RatioFORECAST2025(allCy,DSBS,EFS,YTIME);
endif;


table i03ITOMCO2IS(allCy,DSBS,YTIME)           ""
$ondelim
$include"./iCO2EmissionsITOMIS.csv"
$offdelim
;

table i03FORECASTCO2IS(allCy,DSBS,YTIME)           ""
$ondelim
$include"./iCO2EmissionsFORECASTEnergyDemand.csv"
$offdelim
;
table i03INDCO2IS(allCy,DSBS,YTIME);
if (p03LinkITOM = 1) then
  i03INDCO2IS(allCy,DSBS,YTIME) = i03ITOMCO2IS(allCy,DSBS,YTIME);
elseif (p03LinkFORECAST = 1) then
  i03INDCO2IS(allCy,DSBS,YTIME) = i03FORECASTCO2IS(allCy,DSBS,YTIME);
endif;
