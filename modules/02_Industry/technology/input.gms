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
*---
$IFTHEN.calib %Calibration% == off
table i02ScaleEndogScrap(allCy,DSBS,ITECH,YTIME)       "Scale parameter for endogenous scrapping applied to the sum of full costs (1)"
$ondelim
$include"./iScaleEndogScrap.csv"
$offdelim
;
*' Buildings (HOU, SE): heat-pump capex subsidy from 2026; hpSubsidy in main.gms
imCapCostTech(runCy,DSBS,"THEATPUMP",YTIME)$((sameas(DSBS,"HOU") or sameas(DSBS,"SE")) and ord(YTIME) >= 17) = (1 - %hpSubsidy%)*imCapCostTech(runCy,DSBS,"THEATPUMP",YTIME);
*' Industry (all INDSE subsectors): capital cost subsidies from 2026 for electric technologies (capexSubIndElec),
*' hydrogen (capexSubIndH2) and fossil technologies with CCS (capexSubIndCCS); fractions of the capex in main.gms
imCapCostTech(runCy,INDSE,ITECH,YTIME)$((sameas(ITECH,"TELC") or sameas(ITECH,"THEATPUMP")) and ord(YTIME) >= 17) = (1 - %capexSubIndElec%)*imCapCostTech(runCy,INDSE,ITECH,YTIME);
*' Light industry only (FD, EN, TX, OI): capital cost subsidy from 2026 for electric technologies (capexSubLightIndElec in main.gms)
imCapCostTech(runCy,INDSE,ITECH,YTIME)$((sameas(INDSE,"FD") or sameas(INDSE,"EN") or sameas(INDSE,"TX") or sameas(INDSE,"OI")) and (sameas(ITECH,"TELC") or sameas(ITECH,"THEATPUMP")) and ord(YTIME) >= 17) = (1 - %capexSubLightIndElec%)*imCapCostTech(runCy,INDSE,ITECH,YTIME);
imCapCostTech(runCy,INDSE,"TH2F",YTIME)$(ord(YTIME) >= 17) = (1 - %capexSubIndH2%)*imCapCostTech(runCy,INDSE,"TH2F",YTIME);
imCapCostTech(runCy,INDSE,ITECH,YTIME)$(CCSTECH(ITECH) and ord(YTIME) >= 17) = (1 - %capexSubIndCCS%)*imCapCostTech(runCy,INDSE,ITECH,YTIME);
*' No new fossil equipment (fuel with a CO2 emission factor, not CCS) in buildings (HOU, SE) from fossilBanBldg and in
*' light industry (FD, EN, TX, OI) from fossilBanLightInd (years in main.gms; ord(YTIME) = year - 2009 for the 2010 start).
*' 1 marks a banned technology; it is left out of the new-equipment shares in Q02ShareTechNewEquipUseful.
i02NewFossilBan(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and (not CCSTECH(ITECH)) and sum(EF$ITECHtoEF(ITECH,EF), imCo2EmiFac(runCy,DSBS,EF,YTIME)) and
    (((sameas(DSBS,"HOU") or sameas(DSBS,"SE")) and %fossilBanBldg% > 0 and ord(YTIME) >= %fossilBanBldg% - 2009) or
     ((sameas(DSBS,"FD") or sameas(DSBS,"EN") or sameas(DSBS,"TX") or sameas(DSBS,"OI")) and %fossilBanLightInd% > 0 and ord(YTIME) >= %fossilBanLightInd% - 2009))) = 1;
*' Model correction in every scenario: no new solar or geothermal heating equipment in buildings (HOU, SE) in any
*' model year. With almost no running cost, their cost-based share of new equipment grows far beyond realistic levels,
*' so the existing stock only retires. Not applied in maturity calibration.
$ifThen.solGeoBan not "%Calibration%" == "MatCalibration"
i02NewSolGeoBan(runCy,DSBS,ITECH,YTIME)$((sameas(DSBS,"HOU") or sameas(DSBS,"SE")) and
    (sameas(ITECH,"TSOL") or sameas(ITECH,"TGEO"))) = 1;
$endIf.solGeoBan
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
i02ShareElcHP(runCy,"HOU",YTIME) = 0.1;
i02ShareElcHP(runCy,"SE",YTIME) = 0.1;
*---
table i02FuelConsICT(allCy,ICTSCEN,SSPSCEN,YTIME)             "Electrity demand of Data centers and infrastructure (Mtoe)"
$ondelim
$include "./iFuelConsICT.csv"
$offdelim
;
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