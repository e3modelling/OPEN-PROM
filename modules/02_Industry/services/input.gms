*' @title Industry Inputs
*' @code
*---
table i02NonEnergyFuelCons(allCy,DSBS,EF,YTIME)	      "Non-energy fuel consumption (Mtoe)"	
$ondelim
$include"./iFuelConsNEN.csv"
$offdelim
;
i02NonEnergyFuelCons(allCy,DSBS,EF,YTIME)$(i02NonEnergyFuelCons(allCy,DSBS,EF,YTIME)<0) = 0;
*---
table i02ActIS(allCy,YTIME)	      "(1)"	
$ondelim
$include"../targets/tIronAndSteel.csv"
$offdelim
;
*---
parameter i02ratioMaterialCons(IND_SERVS,TECH,MATERIALS)      "Material consumption: (ton/ton of steel)"/
PRIM_STEEL.EAF.SPNGIRN 0.99
PRIM_STEEL.EAF.SCRAP 0.19
SEC_STEEL.EAF.SCRAP 1.10
PRIM_STEEL.BOF.PIGIRON 0.9
PRIM_STEEL.BOF.SCRAP 0.19
PRIM_STEEL.BOF.IRONORE 0.01
PIGIRON.BF.IRONORE 1.5891
PIGIRON.BFCCS.IRONORE 1.5891
SPNGIRN.CONVDRI.IRONORE 1.38
SPNGIRN.CONVDRICCS.IRONORE 1.38
SPNGIRN.GREENDRI.IRONORE 1.38
/;
*---
table i02Capacity(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)	      ""	
$ondelim
$include"./iProductionIS.csv"
$offdelim
;
i02Capacity(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(i02Capacity(allCy,INDDOM,IND_SERVS,INDITECH,YTIME) < 1e-6) = 0;
i02Capacity(allCy,"IS","PIGIRON","BF",YTIME) = i02ratioMaterialCons("PRIM_STEEL","BOF","PIGIRON") * i02Capacity(allCy,"IS","PRIM_STEEL","BOF",YTIME);
i02Capacity(allCy,"IS","SPNGIRN","CONVDRI",YTIME) = i02ratioMaterialCons("PRIM_STEEL","EAF","SPNGIRN") * i02Capacity(allCy,"IS","PRIM_STEEL","EAF",YTIME);
*---
table i12MaterialsTrade(allCy,*,MATERIALS,YTIME)	      ""
$ondelim
$include"./iMaterialsTrade.csv"
$offdelim
;
i12MaterialsTrade(allCy,"Import",MATERIALS,YTIME)$(i12MaterialsTrade(allCy,"Import",MATERIALS,YTIME) < 0) = 0;
i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME)$(i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME) < 0) = 0;
i12MaterialsTrade(allCy,"Import",MATERIALS,YTIME)$(ord(YTIME) < 10) = 0;
i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME)$(ord(YTIME) < 10) = 0;

i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME)$DATAY(YTIME) = 
SUM(runcy2, i12MaterialsTrade(runcy2,"Import",MATERIALS,YTIME)) /
SUM(runcy2, i12MaterialsTrade(runcy2,"Export",MATERIALS,YTIME)) * i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME);
*---
table i02IndCosts(TECH,*,YTIME)	      "Costs for industry technologies (Capex, Opex, OM) in billion $2015/ Million tonnes of steel"	
$ondelim
$include"./iIndustryCosts.csv"
$offdelim
;
*---
table i02FuelConsICT(allCy,ICTSCEN,SSPSCEN,YTIME)             "Electrity demand of Data centers and infrastructure (Mtoe)"
$ondelim
$include "./iFuelConsICT.csv"
$offdelim
;
*---
table i02ISTransfOutEF(allCy,IS_TRANSF,EF,YTIME)	      ""	
$ondelim
$include"./iOutFullTransfProcess.csv"
$offdelim
;
*---
table i02FuelConsPerService(allCy,INDDOM,IND_SERVS,EF,YTIME)	      ""	
$ondelim
$include"./IDataFuelConsPerService.csv"
$offdelim
;
*---
table i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EF,YTIME)	      "Specific fuel consumption of industry technologies (mtoe/mtoe or mtoe/Million tonnes of steel)"	
$ondelim
$include"./iDataIndustrySFC.csv"
$offdelim
;

parameter i02EffImprovement(TECH)      "Eff improvement per year"/
EAF 0.005
BOF 0.003
CONVDRI 0.005
CONVDRICCS 0.005
GREENDRI 0.008
COKEOV 0.002
BF 0.003
BFCCS 0.003
/;

** EFF improvement
i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EF,YTIME)$(ord(YTIME) < 42 and not DATAY(YTIME)) = 
i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EF,"%fBaseY%") * 
(1-i02EffImprovement(INDITECH)) ** (2010 + ord(YTIME) - %fBaseY% - 1);
i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EF,YTIME)$(ord(YTIME) >= 42) = i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EF,"2050");
*---
table i02ISTransfInEF(allCy,IS_TRANSF,EF,YTIME)	      ""	
$ondelim
$include"./iInpFullTransfProcess.csv"
$offdelim
;
*---
table i02OwnEnergyTransf(allCy,IS_TRANSF,EF,YTIME)	      ""	
$ondelim
$include"./IDataOwnEnergyTransf.csv"
$offdelim
;
*---
$IFTHEN.calib %Calibration% == off
*$ontext
table i02ScaleEndogScrap(allCy,DSBS,TECH,YTIME)       "Scale parameter for endogenous scrapping applied to the sum of full costs (1)"
$ondelim
$include"./iScaleEndogScrap.csv"
$offdelim
;
*$offtext
*---
table i02CalibUsefulEnergy(allCy,INDDOM,YTIME)      "Calibration parameter for useful energy (1)"
$ondelim
$include"./iCalibUsefulEnergy.csv"
$offdelim
;
*---
$ELSE.calib
variable i02ScaleEndogScrap(allCy,INDDOM,INDITECH,YTIME)        "Scale parameter for endogenous scrapping applied to the sum of full costs (1)";
variable i02CalibUsefulEnergy(allCy,INDDOM,YTIME);

i02ScaleEndogScrap.LO(runCy,INDDOM,INDITECH,YTIME) = 0.01;                                      
i02ScaleEndogScrap.UP(runCy,INDDOM,INDITECH,YTIME) = 10;
i02ScaleEndogScrap.L(runCy,INDDOM,INDITECH,YTIME) = 1;
i02ScaleEndogScrap.FX(runCy,INDDOM,INDITECH,YTIME)$(not CALIB_DSBS(INDDOM)) = 1;
*i02ScaleEndogScrap.FX(runCy,INDDOM,INDITECH,YTIME)$(DATAY(YTIME) or not SECTTECH(INDDOM,INDITECH)) = 0;

i02CalibUsefulEnergy.LO(runCy,INDDOM,YTIME) = -0.05;  
i02CalibUsefulEnergy.UP(runCy,INDDOM,YTIME) = 0.05;  
i02CalibUsefulEnergy.FX(runCy,INDDOM,YTIME)$DATAY(YTIME) = 0;
i02CalibUsefulEnergy.FX(runCy,INDDOM,YTIME)$(not CALIB_DSBS(INDDOM)) = 0;
*---
table t02SharesFuelBuildings(allCy,DSBS,EFS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tSharesFuelBuildings.csv"
$offdelim
;

table t02SharesFuelINDSE(allCy,DSBS,EFS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tSharesINDSE.csv"
$offdelim
;

table t02FinalEnergyDOMSE(allCy,DSBS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tProjectionsFuelBuildings.csv"
$offdelim
;

table t02FinalEnergyINDSE(allCy,DSBS,YTIME)    "Targets for share of new passenger cars"
$ondelim
$include "../targets/tProjectionsINDSE.csv"
$offdelim
;
$ENDIF.calib
*---
imTotFinEneDemSubBaseYr(runCy,DSBS,YTIME)  = sum(EF$SECtoEF(DSBS,EF),imFuelCons(runCy,DSBS,EF,YTIME));
*---
imCO2CaptRateIndustry(runCy,CCSITECH,YTIME) = 0.8;
*---
i02Activity(runCy,INDDOM,IND_SERVS,YTIME)$INDDOMtoSERVS(INDDOM,IND_SERVS) = 
SUM(INDITECH,i02Capacity(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)) +
SUM(MATERIALS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS),
  i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) - 
  i12MaterialsTrade(runCy,"Export",MATERIALS,YTIME)
)$sameas("IS",INDDOM);

i02Activity(runCy,INDDOM,IND_SERVS,YTIME)$(i02Activity(runCy,INDDOM,IND_SERVS,YTIME) < 0) = 0;
*---
imCapCostTech(runCy,"IS",INDITECH,YTIME) = i02IndCosts(INDITECH,'Capex',YTIME); 
*---
imFixOMCostTech(runCy,"IS",INDITECH,YTIME) = i02IndCosts(INDITECH,'Fix',YTIME);  !!Units for other industries than IS needs to be checked to remove sUnitToKUnit
*--
imVarCostTech(runCy,"IS",INDITECH,YTIME)= i02IndCosts(INDITECH,'Opex',YTIME);  !!Units for other industries than IS needs to be checked to remove sUnitToKUnit
*--
VmLft.FX(runCy,INDSE,INDITECH,YTIME)=imDataIndTechnology(INDSE,INDITECH,"LFT");
VmLft.FX(runCy,INDSE,INDITECH,YTIME)$(sameas("TGEO",INDITECH) or sameas("TSOL",INDITECH) or sameas("TH2F",INDITECH)) = 25; !!FIX ME: revisit this

display imUsfEneConvSubTech, VmLft.L,imDisc,imCapCostTech;

$ontext
i02SpecificFuelConsData(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) or SERVStoTECH(IND_SERVS,INDITECH)) = 1;
i02SpecificFuelConsData(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) or SERVStoTECH(IND_SERVS,INDITECH)) = 
(i02SpecificFuelConsData(runCy,INDDOM,IND_SERVS,INDITECH,YTIME) / i02DataEnergyService(runCy,INDDOM,IND_SERVS,YTIME) *
SUM((INDITECH2,EFS)$(INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH2) and INDITECHTOEF(INDITECH2,EFS)),
  i02FuelConsPerService(runCy,INDDOM,IND_SERVS,EFS,YTIME) / i02SpecificFuelConsData(runCy,INDDOM,IND_SERVS,INDITECH2,YTIME)
)
)$(i02DataEnergyService(runCy,INDDOM,IND_SERVS,YTIME) and SUM(EFS,i02FuelConsPerService(runCy,INDDOM,IND_SERVS,EFS,YTIME))) +
1e-6;
$offtext
*---
*i02Capacity(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH)) = SUM(EFS$INDITECHTOEF(INDITECH,EFS), i02FuelConsPerService(runCy,INDDOM,IND_SERVS,EFS,YTIME)) / i02SpecificFuelConsData(runCy,INDDOM,IND_SERVS,INDITECH,YTIME);
*---
$ontext
i02DataShareBlend(runCy,INDDOM,IND_SERVS,INDITECH,EF,YTIME)$(DATAY(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH) and INDITECHTOEF(INDITECH,EF)) = 
(i02FuelConsPerService(runCy,INDDOM,IND_SERVS,EF,YTIME) + 1e-6) /
SUM(EF2$(INDDOMtoSERVS(INDDOM,IND_SERVS) or SERVStoTECH(IND_SERVS,INDITECH) and INDITECHTOEF(INDITECH,EF2)),
    i02FuelConsPerService(runCy,INDDOM,IND_SERVS,EF2,YTIME) + 1e-6
);
$offtext
*---
i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME)$(DATAY(YTIME) and IS_TRANSFtoIS_TRANSF_TECH(IS_TRANSF,IS_TRANSF_TECH) and not sameas("GREENDRI",IS_TRANSF_TECH) and not sameas("CONVDRICCS",IS_TRANSF_TECH)) = 
SUM((INDITECH,MATERIALS)$IS_TRANSF_OUT_MATERIAL(IS_TRANSF,MATERIALS),
  i02ratioMaterialCons("PRIM_STEEL",INDITECH,MATERIALS) *
  i02Capacity(runCy,"IS","PRIM_STEEL",INDITECH,YTIME)
);
*---
i02ratioTransfInputIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$DATAY(YTIME) =
(
  -i02ISTransfInEF(runCy,IS_TRANSF,EFS,YTIME) / 
  i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME)
)$i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) +
(
  -SUM(runCy2,i02ISTransfInEF(runCy2,IS_TRANSF,EFS,YTIME)) /
  SUM(runCy2,i03DataCap(runCy2,IS_TRANSF,IS_TRANSF_TECH,YTIME))
)$(not i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) and (SUM(runCy2,i03DataCap(runCy2,IS_TRANSF,IS_TRANSF_TECH,YTIME)) > 0));
* Handle the case where there is capacity but no historical fuel
i02ratioTransfInputIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$(DATAY(YTIME) and (i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) > 0) and (SUM(EFS2,i02ISTransfInEF(runCy,IS_TRANSF,EFS2,YTIME)) = 0)) =
-SUM(runCy2,i02ISTransfInEF(runCy2,IS_TRANSF,EFS,YTIME)) /
SUM(runCy2,i03DataCap(runCy2,IS_TRANSF,IS_TRANSF_TECH,YTIME));
*---
i02ratioOwnEnergyTransfIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$DATAY(YTIME) = 
(
  i02OwnEnergyTransf(runCy,IS_TRANSF,EFS,YTIME) / 
  i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME)
)$i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) +
(
  SUM(runCy2,i02OwnEnergyTransf(runCy2,IS_TRANSF,EFS,YTIME)) /
  SUM(runCy2,i03DataCap(runCy2,IS_TRANSF,IS_TRANSF_TECH,YTIME))
)$(not i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) and (SUM(runCy2,i03DataCap(runCy2,IS_TRANSF,IS_TRANSF_TECH,YTIME)) > 0)) +
0*(
  6.6 * 0.02388 * i05H2Production("INOUT_ELC","weg",YTIME)
);!!$(sameas("GREENDRI",IS_TRANSF_TECH) and sameas("DRI",IS_TRANSF) and sameas("ELC",EFS));

* Handle the case where there is capacity but no historical fuel
i02ratioOwnEnergyTransfIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$(DATAY(YTIME) and (i03DataCap(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) > 0) and (SUM(EFS2,i02OwnEnergyTransf(runCy,IS_TRANSF,EFS2,YTIME)) = 0)) =
SUM(runCy2,i02OwnEnergyTransf(runCy2,IS_TRANSF,EFS,YTIME)) /
SUM(runCy2,i03DataCap(runCy2,IS_TRANSF,IS_TRANSF_TECH,YTIME));

* Add extra consumption for CCS 
i02SFC(runCy,"IS","SPNGIRN", "CONVDRICCS",EFS,YTIME) = i02SFC(runCy,"IS","SPNGIRN", "CONVDRI",EFS,YTIME) + 0.00573$sameas("ELC",EFS);
i02SFC(runCy,"IS","SPNGIRN", "GREENDRI",EFS,YTIME) = (6.6 * 0.02388)$sameas("H2F",EFS); !!* i05H2Production("INOUT_ELC","weg",YTIME)
i02SFC(runCy,"IS","PIGIRON", "BFCCS",EFS,YTIME) = i02SFC(runCy,"IS","PIGIRON", "BF",EFS,YTIME) + 0.0193$sameas("ELC",EFS);

* Efficiency improvements
i02ratioOwnEnergyTransfIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$(ord(YTIME) < 42 and not DATAY(YTIME)) = 
i02ratioOwnEnergyTransfIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,"%fBaseY%") *
(1-i02EffImprovement(IS_TRANSF_TECH)) ** (2010 + ord(YTIME) - %fBaseY% - 1);
i02ratioOwnEnergyTransfIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$(ord(YTIME) >= 42) = i02ratioOwnEnergyTransfIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,"2050");

i02ratioTransfInputIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$(ord(YTIME) < 42 and not DATAY(YTIME)) = 
i02ratioTransfInputIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,"%fBaseY%") *
(1-i02EffImprovement(IS_TRANSF_TECH)) ** (2010 + ord(YTIME) - %fBaseY% - 1);
i02ratioTransfInputIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,YTIME)$(ord(YTIME) >= 42) = i02ratioTransfInputIS(runCy,IS_TRANSF,IS_TRANSF_TECH,EFS,"2050");
*---
i02InputMaterials(runCy,IND_SERVS,MATERIALS,YTIME) = 
SUM(INDITECH,
  i02ratioMaterialCons(IND_SERVS,INDITECH,MATERIALS) *
  i02Capacity(runCy,"IS",IND_SERVS,INDITECH,YTIME) + 
  i02Capacity(runCy,"IS",IND_SERVS,INDITECH,YTIME)
);
*---
i02DataCostVariable(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and (sameas("SPNGIRN", IND_SERVS) or sameas("PIGIRON", IND_SERVS)) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH)) = 
SUM(EFS$INDITECHTOEF(INDITECH,EFS),
  i02SFC(runCy,INDDOM,IND_SERVS,INDITECH,EFS,YTIME) *
  (
    imFuelPrice(runCy,INDDOM,EFS,YTIME) +
    !!imCO2CaptRateIndustry(allCy,INDITECH,YTIME) * VmCstCO2SeqCsts(allCy,YTIME) * 1e-3 * imCo2EmiFac(allCy,INDDOM,EFS,YTIME) +
    (1-imCO2CaptRateIndustry(runCy,INDITECH,YTIME)) * 1e-3 * iCarbValYrExog(runCy,YTIME) * imCo2EmiFac(runCy,INDDOM,EFS,YTIME)
  )
) / imUsfEneConvSubTech(runCy,INDDOM,INDITECH,YTIME) +
imVarCostTech(runCy,INDDOM,INDITECH,YTIME) +
SUM(MATERIALS,
  i02ratioMaterialCons(IND_SERVS,INDITECH,MATERIALS) *
  iPriceMaterial(runCy,MATERIALS,YTIME)
);
*---
iPriceMaterial(runCy,"SPNGIRN",YTIME) = i02IndCosts("CONVDRI",'Capex',YTIME) * imCGI(runCy,YTIME) + i02IndCosts("CONVDRI",'Fix',YTIME) + i02DataCostVariable(runCy,"IS","SPNGIRN","CONVDRI",YTIME);
iPriceMaterial(runCy,"PIGIRON",YTIME) = i02IndCosts("BF",'Capex',YTIME) * imCGI(runCy,YTIME) + i02IndCosts("BF",'Fix',YTIME) + i02DataCostVariable(runCy,"IS","PIGIRON","BF",YTIME);
*---
i02DataCostVariable(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH)) = 
SUM(EFS$INDITECHTOEF(INDITECH,EFS),
  i02SFC(runCy,INDDOM,IND_SERVS,INDITECH,EFS,YTIME) *
  (
    imFuelPrice(runCy,INDDOM,EFS,YTIME) +
    !!imCO2CaptRateIndustry(allCy,INDITECH,YTIME) * VmCstCO2SeqCsts(allCy,YTIME) * 1e-3 * imCo2EmiFac(allCy,INDDOM,EFS,YTIME) +
    (1-imCO2CaptRateIndustry(runCy,INDITECH,YTIME)) * 1e-3  * iCarbValYrExog(runCy,YTIME) * imCo2EmiFac(runCy,INDDOM,EFS,YTIME)
  )
) / imUsfEneConvSubTech(runCy,INDDOM,INDITECH,YTIME) +
imVarCostTech(runCy,INDDOM,INDITECH,YTIME) +
SUM(MATERIALS,
  i02ratioMaterialCons(IND_SERVS,INDITECH,MATERIALS) *
  iPriceMaterial(runCy,MATERIALS,YTIME)
);
*---
i02EnergyPremium("SPNGIRN","ELC") = 0.01027;
*---
i02DataCostTotal(runCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH)) = 
( 
  imCapCostTech(runCy,INDDOM,INDITECH,YTIME) * imCGI(runCy,YTIME) +
  imFixOMCostTech(runCy,INDDOM,INDITECH,YTIME)
) / imUsfEneConvSubTech(runCy,INDDOM,INDITECH,YTIME) +
i02DataCostVariable(runCy,INDDOM,IND_SERVS,INDITECH,YTIME);
*---
i14CostAvgCommodities(runCy,MATERIALS,YTIME)$(DATAY(YTIME) and ENDGMATERIALS(MATERIALS)) = 
(
  SUM((IND_SERVS,INDITECH)$(SERVStoTECH(IND_SERVS,INDITECH)$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS)),
    i02DataCostTotal(runCy,"IS",IND_SERVS,INDITECH,YTIME) * (i02Capacity(runCy,"IS",IND_SERVS,INDITECH,YTIME) + 1e-6)
  ) /
  SUM((IND_SERVS,INDITECH)$(SERVStoTECH(IND_SERVS,INDITECH)$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS)),
    i02Capacity(runCy,"IS",IND_SERVS,INDITECH,YTIME) + 1e-6
  )
);
i14CostAvgCommodities(runCy,MATERIALS,YTIME)$(DATAY(YTIME) and not ENDGMATERIALS(MATERIALS)) = 1;
*---
iPriceMaterial(runCy,MATERIALS,YTIME)$(sameas("PRIM_STEEL",MATERIALS) OR sameas("SEC_STEEL",MATERIALS)) = i14CostAvgCommodities(runCy,MATERIALS,YTIME);
*---
i14CostGlobalAvgMaterial(MATERIALS,YTIME)$DATAY(YTIME) = 
SUM(runCy2,
  i14CostAvgCommodities(runCy2,MATERIALS,YTIME) * 
  (i12MaterialsTrade(runCy2,"Export",MATERIALS,YTIME) + 1e-6)
) / SUM(runCy2,i12MaterialsTrade(runCy2,"Export",MATERIALS,YTIME) + 1e-6);
*---
i02CalibSteelShares(runCy,STEEL_SECTORS) = 
i02Activity(runCy,"IS",STEEL_SECTORS,"%fBaseY%") / SUM(STEEL_SECTORS2, i02Activity(runCy,"IS",STEEL_SECTORS2,"%fBaseY%"))*
SUM(MATERIALS$IND_SERVStoMATERIAL(STEEL_SECTORS,MATERIALS), iPriceMaterial(runCy,MATERIALS,"%fBaseY%") ** (2));
*---
i02Utilisation(runCy,IND_SERVS,INDITECH,YTIME)$(DATAY(YTIME) and SERVStoTECH(IND_SERVS,INDITECH)) = 1;
*---
i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME)$(ENDGMATERIALS(MATERIALS) and
  i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) > SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,YTIME))
) = SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,YTIME));

i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME)$(ENDGMATERIALS(MATERIALS) and
  i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) eq SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,YTIME))
) = i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) * 0.99;

i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME)$(ENDGMATERIALS(MATERIALS) and
  i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) eq 0
) = 1e-2;
*---
i02BlendNgas(runCy,"NGS",YTIME) = (imFuelCons(runCy,"IS","NGS","%fBaseY%") + 1e-6) / (imFuelCons(runCy,"IS","NGS","%fBaseY%") + 1e-6 + imFuelCons(runCy,"IS","BGAS","%fBaseY%")) *
imFuelPrice(runCy,"IS","NGS","%fBaseY%") ** (2);
i02BlendNgas(runCy,"BGAS",YTIME) = imFuelCons(runCy,"IS","BGAS","%fBaseY%") / (imFuelCons(runCy,"IS","NGS","%fBaseY%") + 1e-6 + imFuelCons(runCy,"IS","BGAS","%fBaseY%")) *
(imFuelPrice(runCy,"IS","BGAS","%fBaseY%")) ** (2);
i02BlendNgas(runCy,"BGAS",YTIME)$(not DATAY(YTIME) and ord(YTIME) < 31) = i02BlendNgas(runCy,"BGAS","%fBaseY%") + (2010 + ord(YTIME) - %fBaseY% - 1) * (i02BlendNgas(runCy,"NGS","%fBaseY%")-i02BlendNgas(runCy,"BGAS","%fBaseY%")) / (2040 - %fBaseY%);
i02BlendNgas(runCy,"BGAS",YTIME)$(not DATAY(YTIME) and ord(YTIME) >= 31) = i02BlendNgas(runCy,"NGS","%fBaseY%");