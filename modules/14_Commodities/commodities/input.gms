*' @title Agriculture Inputs
*' @code

*' Parameters
*---
i02SFC(runCy,"IS",IND_SERVS,INDITECH,EF,YTIME) = 
i02SFC(runCy,"IS",IND_SERVS,INDITECH,EF,YTIME) + 
SUM(MATERIALS,
  i02ratioMaterialCons(IND_SERVS,INDITECH,MATERIALS) * 
  i02EnergyPremium(MATERIALS,EF) 
  !!i14ratioMaterialImports(runCy,MATERIALS,YTIME)
);
*---
i14DataSigmoidTrade(runCy,"IMPORTS",MATERIALS,"b") = 1.5;
i14DataSigmoidTrade(runCy,"IMPORTS",MATERIALS,"a")$ENDGMATERIALS(MATERIALS) = 
1 / (i14CostAvgCommodities(runCy,MATERIALS,"%fBaseY%") / i14CostGlobalAvgMaterial(MATERIALS,"%fBaseY%") - i14DataSigmoidTrade(runCy,"IMPORTS",MATERIALS,"b")) *
log(
  (i12MaterialsTrade(runCy,"Import",MATERIALS,"%fBaseY%")) / SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,"%fBaseY%")) /
  (1 - (i12MaterialsTrade(runCy,"Import",MATERIALS,"%fBaseY%")) / SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,"%fBaseY%")))
)$(
  SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,"%fBaseY%")) > 1e-3
);

i14DataSigmoidTrade(runCy,"IMPORTS",MATERIALS,"b")$(i14DataSigmoidTrade(runCy,"IMPORTS",MATERIALS,"b") < -200) = -200;
*---
i14DataRateExports(runCy,MATERIALS,YTIME)$DATAY(YTIME) = 
(
  i12MaterialsTrade(runCy,"Export",MATERIALS,YTIME) / 
  SUM(runCy2, i12MaterialsTrade(runCy2,"Export",MATERIALS,YTIME))
)$SUM(runCy2, i12MaterialsTrade(runCy2,"Export",MATERIALS,YTIME));
*---
i14CalibrateExports(runCy,MATERIALS) = i14DataRateExports(runCy,MATERIALS,"%fBaseY%") * i14CostAvgCommodities(runCy,MATERIALS,"%fBaseY%") ** 4 + 1e-6;