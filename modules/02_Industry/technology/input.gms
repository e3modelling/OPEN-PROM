*' @title Industry Inputs
*' @code

*---
table i02ElastNonSubElecData(DSBS,ETYPES,YTIME)             "Elasticities of Non Substitutable Electricity (1)"
$ondelim
$include "iElastNonSubElecData.csv"
$offdelim
;
*---
table i02ElaSub(allCy,DSBS)                                "Elasticities by subsector for all countries (1)" ;
*---
imTotFinEneDemSubBaseYr(runCy,TRANSE,YTIME)  = sum(EF$SECtoEF(TRANSE,EF),imFuelCons(runCy,TRANSE,EF,YTIME));
imTotFinEneDemSubBaseYr(runCy,INDSE,YTIME)   = SUM(EF$SECtoEF(INDSE,EF),imFuelCons(runCy,INDSE,EF,YTIME));
imTotFinEneDemSubBaseYr(runCy,DOMSE,YTIME)   = SUM(EF$SECtoEF(DOMSE,EF),imFuelCons(runCy,DOMSE,EF,YTIME));
imTotFinEneDemSubBaseYr(runCy,NENSE,YTIME)   = SUM(EF$SECtoEF(NENSE,EF),imFuelCons(runCy,NENSE,EF,YTIME));
*---
i02util(runCy,DSBS,ITECH,YTIME)$SECTTECH(DSBS,ITECH) = 1;
*' Intermittent heat sources deliver far less than their rated output over a year (MIP_REVIEW F36). With utilisation 1
*' and no fuel cost, solar thermal cost ~0.1 k$/toe useful, 5-20x cheaper than heat pumps or gas, and took up to
*' 45 EJ of agriculture + building heat. Capacity factors: solar thermal ~12%; geothermal direct use ~40% (heating
*' season load). i02util enters both the cost (Q02CapCostTech) and the delivered energy, so accounting stays consistent.
i02util(runCy,DOMSE,"TSOL",YTIME)$SECTTECH(DOMSE,"TSOL") = 0.12;
i02util(runCy,DOMSE,"TGEO",YTIME)$SECTTECH(DOMSE,"TGEO") = 0.40;
*---
$IFTHEN.calib %Calibration% == off
table i02ScaleEndogScrap(allCy,DSBS,ITECH,YTIME)       "Scale parameter for endogenous scrapping applied to the sum of full costs (1)"
$ondelim
$include"./iScaleEndogScrap.csv"
$offdelim
;
*---
table i02CalibUsefulEnergy(allCy,DSBS,YTIME)      "Calibration parameter for useful energy (1)"
$ondelim
$include"./iCalibUsefulEnergy.csv"
$offdelim
;
*---
$ELSE.calib
variable i02ScaleEndogScrap(allCy,DSBS,ITECH,YTIME)        "Scale parameter for endogenous scrapping applied to the sum of full costs (1)";
variable i02CalibUsefulEnergy(allCy,DSBS,YTIME);

i02ScaleEndogScrap.LO(runCy,DSBS,ITECH,YTIME) = 0.01;                                      
i02ScaleEndogScrap.UP(runCy,DSBS,ITECH,YTIME) = 1;
i02ScaleEndogScrap.L(runCy,DSBS,ITECH,YTIME) = 1;
i02ScaleEndogScrap.FX(runCy,DSBS,ITECH,YTIME)$(DATAY(YTIME) or not SECTTECH(DSBS,ITECH)) = 0;
i02ScaleEndogScrap.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not (INDDOM(DSBS) or sameas("NEN",DSBS) or sameas("PCH",DSBS))) = 1;
i02ScaleEndogScrap.FX(runCy,DSBS,ITECH,YTIME)$(sameas("AG",DSBS) and not EU28(runCy)) = 1;

i02CalibUsefulEnergy.LO(runCy,DSBS,YTIME) = -0.5;  
i02CalibUsefulEnergy.UP(runCy,DSBS,YTIME) = 1;  
i02CalibUsefulEnergy.FX(runCy,DSBS,YTIME)$DATAY(YTIME) = 0;
i02CalibUsefulEnergy.FX(runCy,DSBS,YTIME)$(not (INDDOM(DSBS) or sameas("NEN",DSBS) or sameas("PCH",DSBS))) = 0;
i02CalibUsefulEnergy.FX(runCy,DSBS,YTIME)$(sameas("AG",DSBS) and not EU28(runCy)) = 0;
$ENDIF.calib
i02ElastNonSubElec(runCy,DSBS,ETYPES,YTIME) = i02ElastNonSubElecData(DSBS,ETYPES,YTIME);
*---
i02ElaSub(runCy,DSBS) = imElaSubData(DSBS);
i02ElaSub(runCy,DSBS) = 2;
*---
imCO2CaptRateIndustry(runCy,CCSTECH,YTIME) = 0.9;
*---
alias(ITECH,ITECH2);
i02numtechnologiesUsingEF(DSBS,EF)=sum(ITECH2$(ITECHtoEF(ITECH2,EF)$SECTTECH(DSBS,ITECH2)),1);
*---
i02ShareBlend(runCy,DSBS,ITECH,EF,YTIME)$(DATAY(YTIME) and SECTTECH(DSBS,ITECH) and ITECHtoEF(ITECH,EF)) =
  (
    imFuelCons(runCy,DSBS,EF,YTIME) /
    SUM(EFS2$ITECHtoEF(ITECH,EFS2), imFuelCons(runCy,DSBS,EFS2,YTIME))
  )$SUM(EFS2$ITECHtoEF(ITECH,EFS2), imFuelCons(runCy,DSBS,EFS2,YTIME)) +
  1$(not SUM(EFS2$ITECHtoEF(ITECH,EFS2), imFuelCons(runCy,DSBS,EFS2,YTIME)) and not BIOFUELS(EF));
  
i02ShareBlend(runCy,DSBS,ITECH,EF,YTIME)$AN(YTIME) = i02ShareBlend(runCy,DSBS,ITECH,EF,"%fBaseY%");
i02ShareBlend(runCy,"BU","TKRS","KRS",YTIME)$AN(YTIME) = i02ShareBlend(runCy,"BU","TKRS","KRS","%fBaseY%") - 0.006 * (ord(YTIME)-14);
i02ShareBlend(runCy,"BU","TKRS","BKRS",YTIME)$AN(YTIME) = i02ShareBlend(runCy,"BU","TKRS","BKRS","%fBaseY%") + 0.006 * (ord(YTIME)-14);
i02ShareBlend(runCy,"BU","TGDO","GDO",YTIME)$AN(YTIME) = i02ShareBlend(runCy,"BU","TGDO","GDO","%fBaseY%") - 0.004 * (ord(YTIME)-14);
i02ShareBlend(runCy,"BU","TGDO","BGDO",YTIME)$AN(YTIME) = i02ShareBlend(runCy,"BU","TGDO","BGDO","%fBaseY%") + 0.004 * (ord(YTIME)-14);

i02ShareElcHP(runCy,"HOU",YTIME) = 0.1;
i02ShareElcHP(runCy,"SE",YTIME) = 0.1;
*---
*' Climate feedback loop 1 (switch climFeedback): degree-day feedback on buildings demand.
*' i02ClimDD : HDD/CDD of year t divided by 2023 (RIME, SSP2, population-weighted). Default 1.
*' i02ShHeat : space-heating share of V02DemSubUsefulSubsec (IEA End-uses and Efficiency Indicators). Default 0.
*' i02ShCool : cooling share of V02UsefulElecNonSubIndTert (IEA End-uses and Efficiency Indicators). Default 0.
*' i02ElDD   : elasticity of the climate-sensitive part of demand to degree days. Default 1.
*' Defaults are neutral, so climFeedback == on without data reproduces climFeedback == off.
*' Assumptions: no adaptation, shares fixed at 2023, AC uptake only via existing income/activity elasticities.
i02ClimDD(DDTYPE,runCy,YTIME) = 1;
i02ShHeat(runCy,DSBS) = 0;
i02ShCool(runCy,DSBS) = 0;
i02ElDD("HDD") = 1;
i02ElDD("CDD") = 1;
$ifthen.climFB %climFeedback% == on
* Data come from ./data (generated by mrprom). If a file is absent there, the neutral
* template tracked in the repository is used instead. Later checks take precedence.
* TODO: produce iClimDegDays.csv and iClimShares.csv in mrprom (RIME degree days, IEA end-use shares).
$setglobal climDDFile "./modules/02_Industry/technology/templates/iClimDegDays.csv"
$if exist "./data/iClimDegDays.csv" $setglobal climDDFile "./data/iClimDegDays.csv"
$if exist "./iClimDegDays.csv"      $setglobal climDDFile "./iClimDegDays.csv"
$setglobal climShFile "./modules/02_Industry/technology/templates/iClimShares.csv"
$if exist "./data/iClimShares.csv"  $setglobal climShFile "./data/iClimShares.csv"
$if exist "./iClimShares.csv"       $setglobal climShFile "./iClimShares.csv"
$log *** climFeedback=on: degree days read from %climDDFile%
$log *** climFeedback=on: climate shares read from %climShFile%
table i02ClimDDData(DDTYPE,allCy,YTIME)        "Degree-day ratio to 2023 as read from file (1)"
$ondelim
$include "%climDDFile%"
$offdelim
;
table i02ClimShData(allCy,DSBS,DDTYPE)         "Climate-sensitive shares as read from file: HDD = heating, CDD = cooling (1)"
$ondelim
$include "%climShFile%"
$offdelim
;
* Missing (or zero) degree-day entries keep the neutral value 1.
i02ClimDD(DDTYPE,runCy,YTIME)$i02ClimDDData(DDTYPE,runCy,YTIME) = i02ClimDDData(DDTYPE,runCy,YTIME);
* Only buildings subsectors (HOU, SE) can be climate-sensitive.
i02ShHeat(runCy,DOMSE) = i02ClimShData(runCy,DOMSE,"HDD");
i02ShCool(runCy,DOMSE) = i02ClimShData(runCy,DOMSE,"CDD");
abort$sum((DDTYPE,runCy,YTIME)$(i02ClimDD(DDTYPE,runCy,YTIME) < 0), 1) "iClimDegDays.csv: degree-day ratios must be non-negative";
abort$sum((runCy,DSBS)$(i02ShHeat(runCy,DSBS) < 0 or i02ShHeat(runCy,DSBS) > 1 or i02ShCool(runCy,DSBS) < 0 or i02ShCool(runCy,DSBS) > 1), 1) "iClimShares.csv: shares must lie in [0,1]";
$endif.climFB
* Climate index: only the climate-sensitive share of demand scales with degree days.
* Forced to 1 outside the projection years, so calibration/historical years are unaffected.
i02ClimIdx(runCy,DSBS,"HDD",YTIME)$An(YTIME) = 1 + i02ShHeat(runCy,DSBS) * (i02ClimDD("HDD",runCy,YTIME) ** i02ElDD("HDD") - 1);
i02ClimIdx(runCy,DSBS,"CDD",YTIME)$An(YTIME) = 1 + i02ShCool(runCy,DSBS) * (i02ClimDD("CDD",runCy,YTIME) ** i02ElDD("CDD") - 1);
i02ClimIdx(runCy,DSBS,DDTYPE,YTIME)$(not An(YTIME)) = 1;
*---
table i02FuelConsICT(allCy,ICTSCEN,SSPSCEN,YTIME)             "Electrity demand of Data centers and infrastructure (Mtoe)"
$ondelim
$include "./iFuelConsICT.csv"
$offdelim
;
*' The ICT input extrapolates an exponential fit with no saturation (≈ 5%/yr after 2050 even in "Lower",
*' about 15,000 TWh by 2100; MIP_REVIEW F22). After S02ICTSatStartY, the year-on-year growth of the input is
*' damped linearly to zero at the end of the horizon, so demand saturates instead of doubling every ~14 years.
*' Years up to S02ICTSatStartY keep the input exactly. Set S02ICTSatStartY >= %fEndHorizon% to switch off.
scalar S02ICTSatStartY "Year after which exogenous ICT demand growth is damped to zero by the end of the horizon (year)" /2050/;
parameter i02FuelConsICTRaw(allCy,ICTSCEN,SSPSCEN,YTIME) "ICT electricity demand as read from the input, before damping (Mtoe)";
i02FuelConsICTRaw(allCy,ICTSCEN,SSPSCEN,YTIME) = i02FuelConsICT(allCy,ICTSCEN,SSPSCEN,YTIME);
loop YTIME$(YTIME.val > S02ICTSatStartY) do
  i02FuelConsICT(allCy,ICTSCEN,SSPSCEN,YTIME)$i02FuelConsICTRaw(allCy,ICTSCEN,SSPSCEN,YTIME-1) =
    i02FuelConsICT(allCy,ICTSCEN,SSPSCEN,YTIME-1) *
    (i02FuelConsICTRaw(allCy,ICTSCEN,SSPSCEN,YTIME) / i02FuelConsICTRaw(allCy,ICTSCEN,SSPSCEN,YTIME-1)) **
    max(0, (%fEndHorizon% - YTIME.val) / (%fEndHorizon% - S02ICTSatStartY));
endloop;
*---
$IFTHEN.calib %Calibration% == MatCalibration
table t02SharesFuelBuildings(allCy,DSBS,EFS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tSharesFuelBuildings.csv"
$offdelim;

table t02SharesFuelINDSE(allCy,DSBS,EFS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tSharesINDSE.csv"
$offdelim;

table t02FinalEnergyDOMSE(allCy,DSBS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tProjectionsFuelBuildings.csv"
$offdelim;

table t02FinalEnergyINDSE(allCy,DSBS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tProjectionsINDSE.csv"
$offdelim;
$ENDIF.calib