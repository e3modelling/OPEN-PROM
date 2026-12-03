*' @title Equations of OPEN-PROMs Agriculture module
*' @code

*' GENERAL INFORMATION

*' Equation format: "typical useful energy demand equation"
*' The main explanatory variables (drivers) are activity indicators (economic activity) and corresponding energy costs.
*' The type of "demand" is computed based on its past value, the ratio of the current and past activity indicators (with the corresponding elasticity), 
*' and the ratio of lagged energy costs (with the corresponding elasticities). This type of equation captures both short term and long term reactions to energy costs. 

*' * Commodities module
* We need another driver for food crops: 1st generation biofuels.

Q14ratioExportsMaterial(allCy,MATERIALS,YTIME)$(TIME(YTIME)$runCy(allCy))..
    V14ratioExportsMaterial(allCy,MATERIALS,YTIME)
      =E=
    i14CalibrateExports(allCy,MATERIALS) * 
    V14CostAvgCommodities(allCy,MATERIALS,YTIME-1) ** (-4) /
    SUM(runCy2,
      i14CalibrateExports(runCy2,MATERIALS) *
      V14CostAvgCommodities(runCy2,MATERIALS,YTIME-1) ** (-4)
    );
  
Q14Exp(allCy,MATERIALS,YTIME)$(TIME(YTIME) $runCy(allCy))..
    V14Exp(allCy,MATERIALS,YTIME)
      =E=
    V14ratioExportsMaterial(allCy,MATERIALS,YTIME) *
    SUM(runCy2,V14Imp(runCy2,MATERIALS,YTIME-1));

Q14ratioImportsMaterial(allCy,MATERIALS,YTIME)$(TIME(YTIME)$runCy(allCy))..
    V14ratioImportsMaterial(allCy,MATERIALS,YTIME)
      =E=
    1 / (1 + exp(-i14DataSigmoidTrade(allCy,"IMPORTS",MATERIALS,"a") * (V14CostAvgCommodities(allCy,MATERIALS,YTIME-1) / V14CostGlobalAvgMaterial(MATERIALS,YTIME-1) - i14DataSigmoidTrade(allCy,"IMPORTS",MATERIALS,"b"))));

Q14Imp(allCy,MATERIALS,YTIME)$(TIME(YTIME)$runCy(allCy))..
    V14Imp(allCy,MATERIALS,YTIME)
        =E=
    V14ratioImportsMaterial(allCy,MATERIALS,YTIME) *
    SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS),
      V02Activity(allCy,"IS",IND_SERVS,YTIME)
    );

Q14NetTradeMaterials(allCy,MATERIALS,YTIME)$(TIME(YTIME)$runCy(allCy))..
    V14NetTradeMaterials(allCy,MATERIALS,YTIME)
        =E=
    V14Imp(allCy,MATERIALS,YTIME) -
    V14Exp(allCy,MATERIALS,YTIME);

Q14InputMaterials(allCy,IND_SERVS,MATERIALS,YTIME)$(TIME(YTIME) and runCy(allCy))..
    V14DemandMaterials(allCy,IND_SERVS,MATERIALS,YTIME)
        =E=
    SUM(INDITECH,
      i02ratioMaterialCons(IND_SERVS,INDITECH,MATERIALS) *
      V02Capacity(allCy,"IS",IND_SERVS,INDITECH,YTIME)
    );

Q14CostAvgCommodities(allCy,MATERIALS,YTIME)$(TIME(YTIME)$runCy(allCy)$ENDGMATERIALS(MATERIALS))..
    V14CostAvgCommodities(allCy,MATERIALS,YTIME)
      =E=
    SUM((IND_SERVS,INDITECH)$(SERVStoTECH(IND_SERVS,INDITECH)$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS)),
      V02CostTotal(allCy,"IS",IND_SERVS,INDITECH,YTIME) * (V02Capacity(allCy,"IS",IND_SERVS,INDITECH,YTIME) + 1e-6)
    ) /
    SUM((IND_SERVS,INDITECH)$(SERVStoTECH(IND_SERVS,INDITECH)$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS)),
      V02Capacity(allCy,"IS",IND_SERVS,INDITECH,YTIME) + 1e-6
    );

Q14CostGlobalAvgMaterial(MATERIALS,YTIME)$(TIME(YTIME))..
    V14CostGlobalAvgMaterial(MATERIALS,YTIME)
      =E=
    SUM(runCy2,
      V14CostAvgCommodities(runCy2,MATERIALS,YTIME-1) * 
      (V14Exp(runCy2,MATERIALS,YTIME-1) + 1e-6)
    ) / SUM(runCy2,V14Exp(runCy2,MATERIALS,YTIME-1) + 1e-6);