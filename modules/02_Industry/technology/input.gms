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
*' Industry (all INDSE subsectors): capital cost subsidy from 2026 to 2030, the industry and CCS target year
*' (ord(YTIME) 17 to 21; subsidiesToEnd and leversEndY move the end, see endSub30 in main.gms), for fossil technologies with CCS (capexSubIndCCS in main.gms, fraction of the capex).
imCapCostTech(runCy,INDSE,ITECH,YTIME)$(CCSTECH(ITECH) and ord(YTIME) >= 17 and ord(YTIME) <= %endSub30%) = (1 - %capexSubIndCCS%)*imCapCostTech(runCy,INDSE,ITECH,YTIME);
*' Electric equipment in buildings (HOU, SE; TELC, THEATPUMP): capital cost subsidy from 2026 to 2030, the buildings
*' target year (ord(YTIME) 17 to 21; subsidiesToEnd and leversEndY move the end, see endSub30 in main.gms); elecTechCostSubBldg in main.gms, fraction of the capex. Operating costs and
*' electricity prices are unchanged.
imCapCostTech(runCy,DSBS,ITECH,YTIME)$(DOMSE(DSBS) and (sameas(ITECH,"TELC") or sameas(ITECH,"THEATPUMP")) and ord(YTIME) >= 17 and ord(YTIME) <= %endSub30%) =
    (1 - %elecTechCostSubBldg%) * imCapCostTech(runCy,DSBS,ITECH,YTIME);
*' Industry and buildings (INDSE, DOMSE): capital cost subsidy from 2026 to 2050, the bioenergy target year
*' (ord(YTIME) 17 to 41; subsidiesToEnd and leversEndY move the end, see endSub50 in main.gms), for biomass boilers and furnaces (TBMSWAS);
*' capexSubBiomass in main.gms, fraction of the capex
imCapCostTech(runCy,DSBS,"TBMSWAS",YTIME)$((INDSE(DSBS) or DOMSE(DSBS)) and ord(YTIME) >= 17 and ord(YTIME) <= %endSub50%) = (1 - %capexSubBiomass%)*imCapCostTech(runCy,DSBS,"TBMSWAS",YTIME);
*' No new fossil equipment (fuel with a CO2 emission factor, not CCS) in buildings (HOU, SE) from fossilBanBldg and in
*' light industry (FD, EN, TX, OI) from fossilBanLightInd (years in main.gms; ord(YTIME) = year - 2009 for the 2010 start).
*' 1 marks a banned technology; it is left out of the new-equipment shares in Q02ShareTechNewEquipUseful.
*' The end year moves with leversEndY in main.gms (endBan; no end by default).
i02NewFossilBan(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and (not CCSTECH(ITECH)) and sum(EF$ITECHtoEF(ITECH,EF), imCo2EmiFac(runCy,DSBS,EF,YTIME)) and
    (((sameas(DSBS,"HOU") or sameas(DSBS,"SE")) and %fossilBanBldg% > 0 and ord(YTIME) >= %fossilBanBldg% - 2009 and ord(YTIME) <= %endBan%) or
     ((sameas(DSBS,"FD") or sameas(DSBS,"EN") or sameas(DSBS,"TX") or sameas(DSBS,"OI")) and %fossilBanLightInd% > 0 and ord(YTIME) >= %fossilBanLightInd% - 2009 and ord(YTIME) <= %endBan%))) = 1;
*' Model correction in every scenario: solar and geothermal heating in buildings (HOU, SE) get a fixed share of new
*' equipment instead of a cost-based one. With almost no running cost, their cost-based share grows far beyond realistic
*' levels. The set share (i02ShareNewSolGeo) is each region's base-year share (preloop). Not applied in maturity
*' calibration.
i02SolGeoFixed(runCy,DSBS,ITECH) = 0;
$ifThen.solGeoFixed not "%Calibration%" == "MatCalibration"
i02SolGeoFixed(runCy,DSBS,ITECH)$((sameas(DSBS,"HOU") or sameas(DSBS,"SE")) and SECTTECH(DSBS,ITECH) and
    (sameas(ITECH,"TSOL") or sameas(ITECH,"TGEO"))) = 1;
$endIf.solGeoFixed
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
$ifThenE.bioMethane %bioMethaneMandate%>0
*' Biomethane blending obligation (bioMethaneMandate in main.gms): minimum biogas share in the gas used by gas equipment
*' (TNGS: NGS and BGAS) in industry and buildings, rising linearly from 0 in 2025 (ord(YTIME) = 16) to the 2050 value
*' (ord(YTIME) = 41) and held after; a higher base-year share is kept. Natural gas takes the rest. The blended price
*' enters the technology cost (Q02VarCostTech), so gas users pay the obligation's extra cost.
*' The end year moves with leversEndY in main.gms (endMandate; no end by default).
i02ShareBlend(runCy,DSBS,"TNGS","BGAS",YTIME)$((INDSE(DSBS) or DOMSE(DSBS)) and SECTTECH(DSBS,"TNGS") and ord(YTIME) >= 17) =
  max(i02ShareBlend(runCy,DSBS,"TNGS","BGAS",YTIME), %bioMethaneMandate% * min(1, (ord(YTIME) - 16) / (41 - 16))$(ord(YTIME) <= %endMandate%));
i02ShareBlend(runCy,DSBS,"TNGS","NGS",YTIME)$((INDSE(DSBS) or DOMSE(DSBS)) and SECTTECH(DSBS,"TNGS") and ord(YTIME) >= 17) =
  1 - i02ShareBlend(runCy,DSBS,"TNGS","BGAS",YTIME);
$endIf.bioMethane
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