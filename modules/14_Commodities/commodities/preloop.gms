*' @title Agriculture module Preloop
*' @code

*'                *VARIABLE INITIALISATION*
V14Exp.LO(runCy,MATERIALS,YTIME) = 0;
V14Exp.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = 10$sameas("CHA",runCy);
*---
V14Imp.LO(runCy,MATERIALS,YTIME) = 0;
V14Imp.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = 0;
*---
V14NetTradeMaterials.FX(runCy,MATERIALS,YTIME)$DATAY(YTIME) = 0;
*---
V14DemandMaterials.LO(runCy,IND_SERVS,MATERIALS,YTIME) = 0;
V14DemandMaterials.FX(runCy,IND_SERVS,MATERIALS,YTIME)$DATAY(YTIME) = i02InputMaterials(runCy,IND_SERVS,MATERIALS,YTIME);
*---
V14CostAvgCommodities.LO(runCy,COMMODITIES,YTIME) = 0;
V14CostAvgCommodities.L(runCy,COMMODITIES,YTIME) = 1;
V14CostAvgCommodities.FX(runCy,COMMODITIES,YTIME)$DATAY(YTIME) = i14CostAvgCommodities(runCy,COMMODITIES,YTIME);
*---
*V14CostGlobalAvgMaterial.LO(MATERIALS,YTIME) = 0;
V14CostGlobalAvgMaterial.FX(MATERIALS,YTIME)$DATAY(YTIME) = 
SUM(runCy2,
  V08CostAvgMaterial.L(runCy2,MATERIALS,YTIME) * 
  (V14Exp.L(runCy2,MATERIALS,YTIME) + 1e-6)
) / SUM(runCy2,V14Exp.L(runCy2,MATERIALS,YTIME) + 1e-6);