*' @title REST OF ENERGY BALANCE SECTORS Preloop
*' @code

*'                *VARIABLE INITIALISATION*
*---
V03ConsGrssInl.LO(runCy,EFS,YTIME) = 0;
V03ConsGrssInl.L(runCy,EFS,YTIME) = i03DataGrossInlCons(runCy,EFS,"%fBaseY%");
V03ConsGrssInl.FX(runCy,EFS,YTIME)$DATAY(YTIME) = i03DataGrossInlCons(runCy,EFS,YTIME);
*---
V03Transfers.FX(runCy,EFS,YTIME)$DATAY(YTIME) = i03FeedTransfr(runCy,EFS,YTIME);
*---
V03ProdPrimary.LO(runCy,EFS,YTIME) = 0;
V03ProdPrimary.L(runCy,EFS,YTIME) = i03PrimProd(runCy,EFS,"%fBaseY%");
V03ProdPrimary.FX(runCy,EFS,YTIME)$DATAY(YTIME) = i03PrimProd(runCy,EFS,YTIME);
*---
V03Imp.LO(runCy,EFS,YTIME) = 0;
V03Imp.FX(runCy,EFS,YTIME)$DATAY(YTIME) = imFuelTrade(runCy,"IMPORTS",EFS,YTIME);
*---
V03Exp.LO(runCy,EFS,YTIME) = 0;
V03Exp.FX(runCy,EFS,YTIME)$DATAY(YTIME) = imFuelTrade(runCy,"EXPORTS",EFS,YTIME);
*---
VmConsFiEneSec.LO(runCy,SSBS,EFS,YTIME) = 0;
VmConsFiEneSec.L(runCy,SSBS,EFS,YTIME) = i03DataOwnConsEne(runCy,SSBS,EFS,"%fBaseY%");
VmConsFiEneSec.FX(runCy,SSBS,EFS,YTIME)$DATAY(YTIME) = i03DataOwnConsEne(runCy,SSBS,EFS,YTIME);
*---
VmLossesDistr.LO(runCy,EFS,YTIME) = 0;
VmLossesDistr.L(runCy,EFS,YTIME) = imDistrLosses(runCy,EFS,"%fBaseY%");
VmLossesDistr.FX(runCy,EFS,YTIME)$DATAY(YTIME) = imDistrLosses(runCy,EFS,YTIME);
*---
V03OutTotTransf.LO(runCy,SSBS,EFS,YTIME) = 0;
V03OutTotTransf.L(runCy,SSBS,EFS,YTIME) = i03OutTotTransfProcess(runCy,SSBS,EFS,"%fBaseY%");
V03OutTotTransf.FX(runCy,SSBS,EFS,YTIME)$DATAY(YTIME) = i03OutTotTransfProcess(runCy,SSBS,EFS,YTIME);
V03OutTotTransf.FX(runCy,SSBS,EFS,YTIME)$(not SECtoEFPROD(SSBS,EFS)) = 0;
*---
V03InpTotTransf.LO(runCy,SSBS,EFS,YTIME) = 0;
V03InpTotTransf.L(runCy,SSBS,EFS,YTIME) = -i03InpTotTransfProcess(runCy,SSBS,EFS,"%fBaseY%");
V03InpTotTransf.FX(runCy,SSBS,EFS,YTIME)$(DATAY(YTIME) and SECtoEF(SSBS,EFS)) = -i03InpTotTransfProcess(runCy,SSBS,EFS,YTIME);
V03InpTotTransf.FX(runCy,SSBS,EFS,YTIME)$(not SECtoEF(SSBS,EFS)) = 0;
*---
VmImpNetEneBrnch.L(runCy,EFS,YTIME) = imFuelTrade(runCy,"IMPORTS",EFS,"%fBaseY%") - imFuelTrade(runCy,"EXPORTS",EFS,"%fBaseY%");
VmImpNetEneBrnch.FX(runCy,EFS,YTIME)$DATAY(YTIME) = imFuelTrade(runCy,"IMPORTS",EFS,YTIME) - imFuelTrade(runCy,"EXPORTS",EFS,YTIME);
*---
VmFinalEnergy.LO(runCy,DSBS,EFS,YTIME) = 0;
VmFinalEnergy.L(runCy,DSBS,EFS,YTIME) = imFuelCons(runCy,DSBS,EFS,"%fBaseY%");
VmFinalEnergy.FX(runCy,DSBS,EFS,YTIME)$DATAY(YTIME) = imFuelCons(runCy,DSBS,EFS,YTIME);
VmFinalEnergy.FX(runCy,DSBS,EFS,YTIME)$(not SECtoEF(DSBS,EFS)) = 0;
VmFinalEnergy.FX(runCy,"ICT","ELC",YTIME) = i02FuelConsICT(runCy,"%ICT%","%SSP%",YTIME);
*---
V03OutputByproductEF.LO(runCy,IS_TRANSF,EFS,YTIME) = 0;
V03OutputByproductEF.L(runCy,IS_TRANSF,EFS,YTIME) = i02ISTransfOutEF(runCy,IS_TRANSF,EFS,"%fBaseY%");
V03OutputByproductEF.FX(runCy,IS_TRANSF,EFS,YTIME)$DATAY(YTIME) = i02ISTransfOutEF(runCy,IS_TRANSF,EFS,YTIME);
V03OutputByproductEF.FX(runCy,IS_TRANSF,EFS,YTIME)$(not IS_TRANSF_OUT(IS_TRANSF,EFS)) = 0;
*---
V03ISTransfInEF.LO(runCy,IS_TRANSF,EFS,YTIME) = 0;
V03ISTransfInEF.L(runCy,IS_TRANSF,EFS,YTIME) = -i02ISTransfInEF(runCy,IS_TRANSF,EFS,"%fBaseY%");
V03ISTransfInEF.FX(runCy,IS_TRANSF,EFS,YTIME)$DATAY(YTIME) = -i02ISTransfInEF(runCy,IS_TRANSF,EFS,YTIME);
*---
V03ISownEnergyTransf.LO(runCy,IS_TRANSF,EFS,YTIME) = 0;
V03ISownEnergyTransf.L(runCy,IS_TRANSF,EFS,YTIME) = i02OwnEnergyTransf(runCy,IS_TRANSF,EFS,"%fBaseY%");
V03ISownEnergyTransf.FX(runCy,IS_TRANSF,EFS,YTIME)$DATAY(YTIME) = i02OwnEnergyTransf(runCy,IS_TRANSF,EFS,YTIME);

V03IronSteelSector.FX(runCy,EFS,YTIME)$DATAY(YTIME) = 
(VmFinalEnergy.L(runCy,"IS",EFS,YTIME) +
    SUM(IS_TRANSF,
      V03ISTransfInEF.L(runCy,IS_TRANSF,EFS,YTIME) +
      V03ISownEnergyTransf.L(runCy,IS_TRANSF,EFS,YTIME)
    ) -
    SUM(IS_TRANSF,
      V03OutputByproductEF.L(runCy,IS_TRANSF,EFS,YTIME)
    ) + VmLossesDistr.L(runCy,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")) + 
    sum(DSBS,VmFinalEnergy.L(runCy,DSBS,EFS,YTIME)$(not sameas(DSBS,"IS") and (sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")))) +
    SUM(SSBS,
      V03InpTotTransf.L(runCy,SSBS,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")) +
      VmConsFiEneSec.L(runCy,SSBS,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE"))
    ) + V03Exp.L(runCy,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")) + 
    sqrt(sqr(
       VmFinalEnergy.L(runCy,"IS",EFS,YTIME) +
    SUM(IS_TRANSF,
      V03ISTransfInEF.L(runCy,IS_TRANSF,EFS,YTIME) +
      V03ISownEnergyTransf.L(runCy,IS_TRANSF,EFS,YTIME)
    ) -
    SUM(IS_TRANSF,
      V03OutputByproductEF.L(runCy,IS_TRANSF,EFS,YTIME)
    ) + VmLossesDistr.L(runCy,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")) + 
    sum(DSBS,VmFinalEnergy.L(runCy,DSBS,EFS,YTIME)$(not sameas(DSBS,"IS") and (sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")))) +
    SUM(SSBS,
      V03InpTotTransf.L(runCy,SSBS,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")) +
      VmConsFiEneSec.L(runCy,SSBS,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE"))
    ) + V03Exp.L(runCy,EFS,YTIME)$(sameas(EFS,"BFG") or sameas(EFS,"COG") or sameas(EFS,"COKE")) 
    ))    
    )/2;

* Iron and Steel Data
parameter p03ISFinal(allCy,EFS,YTIME);
execute_load 'C:\Users\rcd_mb107\CODING\OPEN-PROM\blablaIS.gdx', p03ISFinal= V03IronSteelSector.L;

