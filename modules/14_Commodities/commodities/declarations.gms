*' @title Agriculture module Declarations
*' @code
parameter
i14DataSigmoidTrade(allCy,IMPEXP,MATERIALS,SIGPARAMS)
i14DataRateExports(allCy,MATERIALS,YTIME)
i14CalibrateExports(allCy,MATERIALS)
;

Equations 
Q14Exp(allCy,MATERIALS,YTIME)
Q14Imp(allCy,MATERIALS,YTIME)
Q14NetTradeMaterials(allCy,MATERIALS,YTIME)
Q14InputMaterials(allCy,IND_SERVS,MATERIALS,YTIME)
Q14CostAvgCommodities(allCy,MATERIALS,YTIME)
Q14ratioImportsMaterial(allCy,MATERIALS,YTIME)
Q14CostGlobalAvgMaterial(MATERIALS,YTIME)
Q14ratioExportsMaterial(allCy,MATERIALS,YTIME)
;

Variables
V14Exp(allCy,MATERIALS,YTIME)
V14Imp(allCy,MATERIALS,YTIME)
V14NetTradeMaterials(allCy,MATERIALS,YTIME)
V14DemandMaterials(allCy,IND_SERVS,MATERIALS,YTIME)
V14CostAvgCommodities(allCy,MATERIALS,YTIME)
V14ratioImportsMaterial(allCy,MATERIALS,YTIME)
V14CostGlobalAvgMaterial(MATERIALS,YTIME)
V14ratioExportsMaterial(allCy,MATERIALS,YTIME)
;
