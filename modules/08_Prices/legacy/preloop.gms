*' @title Prices Preloop
*' @code

*'                *VARIABLE INITIALISATION*
*---
V08PriceFuelSepCarbonWght.LO(runCy,DSBS,EF,YTIME) = 0;
V08PriceFuelSepCarbonWght.L(runCy,DSBS,EF,YTIME) = i08WgtSecAvgPriFueCons(runCy,DSBS,EF);
V08PriceFuelSepCarbonWght.FX(runCy,DSBS,EF,YTIME)$DATAY(YTIME) = i08WgtSecAvgPriFueCons(runCy,DSBS,EF);
*---
$ontext
VmPriceFuelSubsecCHP.FX(runCy,DSBS,EF,YTIME)$((not An(YTIME)) $(not TRANSE(DSBS))  $SECtoEF(DSBS,EF)) =
(((VmPriceFuelSubsecCarVal.L(runCy,DSBS,EF,YTIME)+imVarCostTech(runCy,DSBS,EF,YTIME)/1000)/imUsfEneConvSubTech(runCy,DSBS,EF,YTIME)- 
(0$(not CHP(EF)) + (VmPriceFuelSubsecCarVal.L(runCy,"OI","ELC",YTIME)*smFracElecPriChp*i08ElecIndex(runCy,"2010"))$CHP(EF))) + (0.003) + 
SQRT( SQR(((VmPriceFuelSubsecCarVal.L(runCy,DSBS,EF,YTIME)+imVarCostTech(runCy,DSBS,EF,YTIME)/1000)/imUsfEneConvSubTech(runCy,DSBS,EF,YTIME)- (0$(not CHP(EF)) + 
(VmPriceFuelSubsecCarVal.L(runCy,"OI","ELC",YTIME)*smFracElecPriChp*i08ElecIndex(runCy,"2010"))$CHP(EF)))-(0.003)) + SQR(1e-7) ) )/2;
*---
$offtext
*---
* Init for the BMSWAS price factor (positive; neutral start = 1)
V08BmswasPriceFactor.LO(runCy,YTIME) = 0;
V08BmswasPriceFactor.L(runCy,YTIME)  = 1;
*---
* Initialize the first solved model year from observed base-year global demand:
* tau(t0) = A * (Qworld(base year) / biomassReferenceEJ)^2.
* This binds the policy start to fStartY/fBaseY rather than a calendar year.
$ifthenE.biomassTax %biomassReferenceEJ%>0
i08BmswasPriceAdder("%fStartY%") = i08BmswasTaxScale
  * sqr(
      sum(runCyL, V03ProdPrimary.L(runCyL,"BMSWAS","%fBaseY%"))
      * i08MtoeToEJ / %biomassReferenceEJ%
    );
$else.biomassTax
i08BmswasPriceAdder(YTIME) = 0;
$endif.biomassTax
*---
$IFTHEN %landEmiMode% == curve
* Both emulator backends use the same native-MAgPIE AFOLU history on DATAY.
* TIME values are calculated by the selected backend in postsolve.
imAfoluLandEmis(runCy,EMTYPE,YTIME)$(DATAY(YTIME) $sameas(EMTYPE,"CO2LandUse")) =
  i08AfoluLandCO2Hist(runCy,EMTYPE,YTIME);
imAfoluAgriEmis(runCy,EMTYPE,YTIME)$(DATAY(YTIME) $(sameas(EMTYPE,"CH4LandUse") or sameas(EMTYPE,"N2OLandUse"))) =
  i08AfoluAgriEmisHist(runCy,EMTYPE,YTIME);
$ENDIF
* Init for the BMSWAS bio-supply index variable (positive; neutral start = 1)
V08SupplyCurves.LO(runCy,EFS,YTIME) = 0;
V08SupplyCurves.L(runCy,EFS,YTIME) = 1;
V08SupplyCurves.FX(runCy,EFS,YTIME)$DATAY(YTIME) = 1;
*---
V08PricePrimary.LO(runCy,EFS,YTIME) = 0;
V08PricePrimary.L(runCy,EFS,YTIME) = 1;
V08PricePrimary.FX(runCy,EFS,YTIME)$DATAY(YTIME) = i08PrimaryPrice(runCy,EFS,YTIME);
V08PricePrimary.FX(runCy,EFS,YTIME)$sameas(EFS,"CRO") = i08PrimaryPrice(runCy,EFS,YTIME);
V08PricePrimary.FX(runCy,EFS,YTIME)$(not PRIM_PRICES(EFS)) = 0;
*---
VmCostAvgProd.LO(runCy,EFS,YTIME) = 0;
VmCostAvgProd.L(runCy,EFS,YTIME) = 1;
VmCostAvgProd.FX(runCy,EFS,YTIME)$DATAY(YTIME) = 
VmCostPowGenAvgLng.L(runCy,YTIME)$sameas("ELC",EFS) +
VmCostAvgProdH2.L(runCy,YTIME)$sameas("H2F",EFS) +
1$sameas("STE",EFS) + !! ERROR
!!VmCostAvgProdSte.L(runCy,YTIME)$sameas("STE",EFS) +
(
  SUM((SSBS,EFS2)$(SECtoEFPROD(SSBS,EFS) and SECtoEF(SSBS,EFS2)),
    (V03InpTotTransf.L(runCy,SSBS,EFS2,YTIME) + VmConsFiEneSec.L(runCy,SSBS,EFS2,YTIME)) * V08PricePrimary.L(runCy,EFS2,YTIME) +
    1e-3 * imFactorEmissProcessesCO2(runCy,SSBS,EFS2,YTIME) * sum(NAP$NAPtoALLSBS(NAP,SSBS), VmCarVal.L(runCy,NAP,YTIME)) * V03InpTotTransf.L(runCy,SSBS,EFS2,YTIME) +
    1e-3 * imFactorEmissEnergyCO2(runCy,SSBS,EFS2) * sum(NAP$NAPtoALLSBS(NAP,SSBS), VmCarVal.L(runCy,NAP,YTIME)) * VmConsFiEneSec.L(runCy,SSBS,EFS2,YTIME) + 1e-3
  ) / SUM((SSBS,EFS2)$(SECtoEFPROD(SSBS,EFS) and SECtoEF(SSBS,EFS2)), V03OutTotTransf.L(runCy,SSBS,EFS2,YTIME) + 1e-3)
)$(sameas("GSL",EFS) or sameas("GDO",EFS)) +
(
  (i02IndCosts("COKEOV",'Capex',YTIME) + i02IndCosts("COKEOV",'Fix',YTIME) + i02IndCosts("COKEOV",'Opex',YTIME)) / 0.83 + !! FIXME: Estimation for t output/toe of output for coke ovens
  SUM(EFS2, 
    (i03ratioTransfInputIS_TRANSF(runCy,"COKEOVS",EFS2,"%fBaseY%") + i03ratioOwnEnergyIS_TRANSF(runCy,"COKEOVS",EFS2,"%fBaseY%")) * VmPriceFinal.L(runCy,"IS",EFS2,YTIME) +
    i03ratioOwnEnergyIS_TRANSF(runCy,"COKEOVS",EFS2,"%fBaseY%") * VmPriceCarbon.L(runCy,"IS",EFS2,YTIME)
  )
)$(sameas("COKE",EFS) or sameas("COG",EFS)) +
(
  1
)$(not (sameas("ELC",EFS) or sameas("H2F",EFS) or sameas("STE",EFS) or sameas("GSL",EFS) or sameas("GDO",EFS) or sameas("COKE",EFS) or sameas("COG",EFS)));

*ASSUMPTION: BFG,COKE,COG prices to 90% of HCL price 
VmCostAvgProd.FX(runCy,EFS,YTIME)$(DATAY(YTIME) and sameas("BFG",EFS)) = 0.9 * VmCostAvgProd.L(runCy,'HCL',YTIME);
*---
V08CostAvgMaterial.LO(runCy,MATERIALS,YTIME) = 0;
V08CostAvgMaterial.L(runCy,MATERIALS,YTIME) = 1;
V08CostAvgMaterial.FX(runCy,MATERIALS,YTIME)$(DATAY(YTIME) and ENDGMATERIALS(MATERIALS)) = 1;
$ontext
SUM((IS_TRANSF,IS_TRANSF_TECH)$(IS_TRANSF_OUT_MATERIAL(IS_TRANSF,MATERIALS) and IS_TRANSFtoIS_TRANSF_TECH(IS_TRANSF,IS_TRANSF_TECH)),
  V03CostTotal.L(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) * (V03Cap.L(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) + 1e-6)
) /
SUM((IS_TRANSF,IS_TRANSF_TECH)$(IS_TRANSF_OUT_MATERIAL(IS_TRANSF,MATERIALS) and IS_TRANSFtoIS_TRANSF_TECH(IS_TRANSF,IS_TRANSF_TECH) and not sameas("COKEOVS",IS_TRANSF)),
  V03Cap.L(runCy,IS_TRANSF,IS_TRANSF_TECH,YTIME) + 1e-6
);
$offtext
V08CostAvgMaterial.FX(runCy,MATERIALS,YTIME)$(not ENDGMATERIALS(MATERIALS)) = 1;
*---