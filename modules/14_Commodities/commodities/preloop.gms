*' @title Agriculture module Preloop
*' @code

*'                *VARIABLE INITIALISATION*
V14ratioExportsMaterial.LO(runCy,MATERIALS,YTIME) = 0;
V14ratioExportsMaterial.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = 
(
  i12MaterialsTrade(runCy,"Export",MATERIALS,YTIME) / 
  SUM(allCy, i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME))
)$SUM(allCy, i12MaterialsTrade(allCy,"Export",MATERIALS,YTIME));
*---
V14Exp.LO(runCy,MATERIALS,YTIME) = 0;
V14Exp.L(runCy,MATERIALS,YTIME) = i12MaterialsTrade(runCy,"Export",MATERIALS,"%fBaseY%");
V14Exp.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = i12MaterialsTrade(runCy,"Export",MATERIALS,YTIME);
*---
V14ratioImportsMaterial.LO(runCy,MATERIALS,YTIME) = 0;
V14ratioImportsMaterial.UP(runCy,MATERIALS,YTIME) = 1;
V14ratioImportsMaterial.L(runCy,MATERIALS,YTIME) = 0.5;
V14ratioImportsMaterial.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = 
(
  i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) / 
  SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,YTIME))
)$SUM(IND_SERVS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02Activity(runCy,"IS",IND_SERVS,YTIME));
*---
V14Imp.LO(runCy,MATERIALS,YTIME) = 0;
V14Imp.L(runCy,MATERIALS,YTIME) = i12MaterialsTrade(runCy,"Import",MATERIALS,"%fBaseY%");
V14Imp.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME);
*---
V14NetTradeMaterials.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = i12MaterialsTrade(runCy,"Import",MATERIALS,YTIME) - i12MaterialsTrade(runCy,"Export",MATERIALS,YTIME);
*---
V14CostAvgCommodities.LO(runCy,MATERIALS,YTIME) = 0;
V14CostAvgCommodities.L(runCy,MATERIALS,YTIME) = i14CostAvgCommodities(runCy,MATERIALS,"%fBaseY%") + 0.1;
V14CostAvgCommodities.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = i14CostAvgCommodities(runCy,MATERIALS,YTIME);
V14CostAvgCommodities.FX(runCy,MATERIALS,YTIME)$(not DATAY(YTIME) and not ENDGMATERIALS(MATERIALS)) = i14CostAvgCommodities(runCy,MATERIALS,"%fBaseY%");
*---
V14CostGlobalAvgMaterial.LO(MATERIALS,YTIME) = 0;
V14CostGlobalAvgMaterial.L(MATERIALS,YTIME) =
SUM(runCy2,
  V14CostAvgCommodities.L(runCy2,MATERIALS,"%fBaseY%") * 
  (V14Exp.L(runCy2,MATERIALS,"%fBaseY%") + 1e-6)
) / SUM(runCy2,V14Exp.L(runCy2,MATERIALS,"%fBaseY%") + 1e-6);
V14CostGlobalAvgMaterial.FX(MATERIALS,YTIME)$DATAY(YTIME) = 
SUM(runCy2,
  V14CostAvgCommodities.L(runCy2,MATERIALS,YTIME) * 
  (V14Exp.L(runCy2,MATERIALS,YTIME) + 1e-6)
) / SUM(runCy2,V14Exp.L(runCy2,MATERIALS,YTIME) + 1e-6);