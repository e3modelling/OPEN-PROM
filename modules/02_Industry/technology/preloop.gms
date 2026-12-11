*' @title INDUSTRY  - DOMESTIC - NON ENERGY USES - BUNKERS VARIABLES Preloop
*' @code
 
*'                *VARIABLE INITIALISATION*
*---
V02FinalElecNonSubIndTert.FX(runCy,DSBS,YTIME)$(not An(YTIME)) = imFuelCons(runCy,DSBS,"ELC",YTIME) * imShrNonSubElecInTotElecDem(runCy,DSBS);
V02FinalElecNonSubIndTert.FX(runCy,DSBS,YTIME)$sameas("AG",DSBS) = 0;
*---
V02UsefulElecNonSubIndTert.LO(runCy,INDDOM,YTIME) = 0;
V02UsefulElecNonSubIndTert.L(runCy,INDDOM,YTIME) = V02FinalElecNonSubIndTert.L(runCy,INDDOM,"%fBaseY%") * imUsfEneConvSubTech(runCy,INDDOM,"TELC","%fBaseY%");
V02UsefulElecNonSubIndTert.FX(runCy,INDDOM,YTIME)$DATAY(YTIME) = V02FinalElecNonSubIndTert.L(runCy,INDDOM,YTIME) * imUsfEneConvSubTech(runCy,INDDOM,"TELC",YTIME);
*----
* Needs to be divided with average efficiency --- WHICH ONE?
*---
* Levels in other variables?
$ontext
V02ShareTechNewEquipUseful(allCy,DSBS,ITECH,YTIME)
$offtext
*---
alias(ITECH,ITECH2);
V02EquipCapTechSubsec.LO(runCy,DSBS,ITECH,YTIME) = 0;
V02EquipCapTechSubsec.L(runCy,DSBS,ITECH,YTIME)$((INDDOM(DSBS) or sameas("NEN",DSBS) or sameas("PCH",DSBS)) and SECTTECH(DSBS,ITECH)) = 1;
V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and DATAY(YTIME) and not TRANSE(DSBS) and not CCSTECH(ITECH) and not sameas(ITECH,"TELC")) = sum(EF$ITECHtoEF(ITECH,EF), imFuelCons(runCy,DSBS,EF,YTIME)/sum(ITECH2$(ITECHtoEF(ITECH2,EF) and SECTTECH(DSBS,ITECH2) and not CCSTECH(ITECH2)),1)) / i02Util(runCy,DSBS,ITECH,YTIME);
!!V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not An(YTIME) and not TRANSE(DSBS) and not CCSTECH(ITECH) and not sameas(ITECH,"TELC")) = sum(EF$TECHtoEF(ITECH,EF),imFuelConsPerFueSub(runCy,DSBS,EF,YTIME)/ i02Util(runCy,DSBS,ITECH,YTIME));
!!V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not An(YTIME) and not TRANSE(DSBS) and not sameas(ITECH,"TELC")) = sum(EF$TECHtoEF(ITECH,EF), imFuelConsPerFueSub(runCy,DSBS,EF,YTIME)/sum(ITECH2$(TECHtoEF(ITECH2,EF) and SECTTECH(DSBS,ITECH2)),1)) / i02Util(runCy,DSBS,ITECH,YTIME);
*V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not An(YTIME) and not TRANSE(DSBS) and sameas(ITECH,"TELC")) = sum(EF$ITECHtoEF(ITECH,EF), imFuelConsPerFueSub(runCy,DSBS,"ELC",YTIME) * (1-imShrNonSubElecInTotElecDem(runCy,DSBS))/sum(ITECH2$(ITECHtoEF(ITECH2,EF)$SECTTECH(DSBS,ITECH2)),1)) / i02Util(runCy,DSBS,ITECH,YTIME);
V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not An(YTIME) and not TRANSE(DSBS) and sameas(ITECH,"TELC")) = (1-i02ShareElcHP(runCy,DSBS,YTIME)) * imFuelCons(runCy,DSBS,"ELC",YTIME) * (1-imShrNonSubElecInTotElecDem(runCy,DSBS));
V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not An(YTIME) and not TRANSE(DSBS) and sameas(ITECH,"THEATPUMP")) = i02ShareElcHP(runCy,DSBS,YTIME) * imFuelCons(runCy,DSBS,"ELC",YTIME) * (1-imShrNonSubElecInTotElecDem(runCy,DSBS));

*V02EquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and not An(YTIME) and not TRANSE(DSBS) and sameas(ITECH,"TELC")) = imFuelConsPerFueSub(runCy,DSBS,"ELC",YTIME) * (1-imShrNonSubElecInTotElecDem(runCy,DSBS));
V02EquipCapTechSubsec.FX(runCy,DSBS,CCSTECH,YTIME)$(SECTTECH(DSBS,CCSTECH) and not An(YTIME)) = 0;
*---
V02DemSubUsefulSubsec.LO(runCy,INDDOM,YTIME) = 0;
V02DemSubUsefulSubsec.L(runCy,INDDOM,YTIME) = 1;
V02DemSubUsefulSubsec.FX(runCy,INDDOM,YTIME)$(not An(YTIME)) = SUM(ITECH$SECTTECH(INDDOM,ITECH),
      V02EquipCapTechSubsec.L(runCy,INDDOM,ITECH,YTIME) *
      imUsfEneConvSubTech(runCy,INDDOM,ITECH,YTIME) *
      i02util(runCy,INDDOM,ITECH,YTIME)
    );
*' Solar and geothermal heating in buildings (model correction, see input.gms): each model year they get a set share of
*' the new useful heat that continues the region's own 2016-base year trend.
*' Data years: their share of the substitutable useful heat.
i02ShareNewSolGeo(runCy,DSBS,ITECH,YTIME)$(i02SolGeoFixed(runCy,DSBS,ITECH) and DATAY(YTIME) and V02DemSubUsefulSubsec.L(runCy,DSBS,YTIME) > 0) =
    V02EquipCapTechSubsec.L(runCy,DSBS,ITECH,YTIME) * imUsfEneConvSubTech(runCy,DSBS,ITECH,YTIME) *
    i02util(runCy,DSBS,ITECH,YTIME) / V02DemSubUsefulSubsec.L(runCy,DSBS,YTIME);
*' Model years: the base-year share plus the average yearly change from 2016 to the base year, continued as a straight line.
*' It never falls below the base-year share (regions that have it keep it) and never rises above 30% (solar) or 5%
*' (geothermal), or the base-year share if that is higher. A region without it in the base year stays at 0.
*' ord(YTIME) - (%fBaseY% - 2009) = years after the base year (ord(YTIME) = year - 2009 for the 2010 start).
i02ShareNewSolGeo(runCy,DSBS,ITECH,YTIME)$(i02SolGeoFixed(runCy,DSBS,ITECH) and An(YTIME)) =
    min(
      max(0.30$sameas(ITECH,"TSOL") + 0.05$sameas(ITECH,"TGEO"), i02ShareNewSolGeo(runCy,DSBS,ITECH,"%fBaseY%")),
      max(
        i02ShareNewSolGeo(runCy,DSBS,ITECH,"%fBaseY%"),
        i02ShareNewSolGeo(runCy,DSBS,ITECH,"%fBaseY%") +
        (i02ShareNewSolGeo(runCy,DSBS,ITECH,"%fBaseY%") - i02ShareNewSolGeo(runCy,DSBS,ITECH,"2016")) / (%fBaseY% - 2016) *
        (ord(YTIME) - (%fBaseY% - 2009))
      )
    );
*V02DemSubUsefulSubsec.FX(runCy,INDDOM,YTIME)$(not An(YTIME)) = max(imTotFinEneDemSubBaseYr(runCy,INDDOM,YTIME) - V02UsefulElecNonSubIndTert.L(runCy,INDDOM,YTIME), 1e-5) * 0.5;
V02DemSubUsefulSubsec.FX(runCy,NENSE,YTIME)$(not An(YTIME)) = SUM(ITECH$SECTTECH(NENSE,ITECH),
      V02EquipCapTechSubsec.L(runCy,NENSE,ITECH,YTIME) *
      imUsfEneConvSubTech(runCy,NENSE,ITECH,YTIME) *
      i02util(runCy,NENSE,ITECH,YTIME)
    );

*V02DemSubUsefulSubsec.FX(runCy,"HOU",YTIME)$(not An(YTIME)) = max(imTotFinEneDemSubBaseYr(runCy,"HOU",YTIME) - V02UsefulElecNonSubIndTert.L(runCy,"HOU",YTIME)-i02ExogDemOfBiomass(runCy,"HOU",YTIME),1e-5) * 0.8;
 
 
 
*i02Share(runCy,DSBS,ITECH,EF,YTIME)$(SECTTECH(DSBS,ITECH) and ITECHtoEF(ITECH,EF)) = (imFuelConsPerFueSub(runCy,DSBS,EF,YTIME)/sum(ITECH2$(ITECHtoEF(ITECH2,EF)$SECTTECH(DSBS,ITECH2)),1)) / V02EquipCapTechSubsec(runCy,DSBS,ITECH,YTIME);
*---
* V02UsefulElecNonSubIndTert.FX(runCy,INDDOM,YTIME)$(not An(YTIME)) = imFuelConsPerFueSub(runCy,INDDOM,"ELC",YTIME) * imShrNonSubElecInTotElecDem(runCy,INDDOM) / imUsfEneConvSubTech(runCy,INDDOM,"TELC",YTIME);
*---
VmConsFuel.LO(runCy,DSBS,EF,YTIME) = 0;
VmConsFuel.L(runCy,DSBS,EF,YTIME) = imFuelCons(runCy,DSBS,EF,"%fBaseY%");
VmConsFuel.FX(runCy,DSBS,EF,YTIME)$(not (INDDOM(DSBS) or NENSE(DSBS)) or not SECtoEF(DSBS,EF)) = 0;
VmConsFuel.FX(runCy,DSBS,EF,YTIME)$(not TRANSE(DSBS) and not sameas(DSBS,"ICT") and DATAY(YTIME)) = imFuelCons(runCy,DSBS,EF,YTIME);
*---
*vmConsTotElecInd.FX(runCy,YTIME)$(not An(YTIME))= SUM(INDSE,VmConsElecNonSubIndTert.l(runCy,INDSE,YTIME));
 
*vmDemFinSubFuelInd.FX(runCy,YTIME)$(not An(YTIME))= SUM(INDSE,VmDemFinSubFuelSubsec.L(runCy,INDSE,YTIME));
*---
V02VarCostTech.LO(runCy,DSBS,ITECH,YTIME) = 0;
V02VarCostTech.L(runCy,DSBS,ITECH,YTIME)$SECTTECH(DSBS,ITECH) = 2;
V02VarCostTech.FX(runCy,DSBS,ITECH,YTIME)$(DATAY(YTIME) and (INDDOM(DSBS) or NENSE(DSBS)) and SECTTECH(DSBS,ITECH)) =
  (
    sum(EF$ITECHtoEF(ITECH,EF),
      i02ShareBlend(runCy,DSBS,ITECH,EF,YTIME) *
      (
        (
          VmPriceFuelSubsecCarVal.L(runCy,DSBS,EF,YTIME) +
          imCO2CaptRateIndustry(runCy,ITECH,YTIME) * VmCstCO2SeqCsts.L(runCy,YTIME) * 1e-3 * imCo2EmiFac(runCy,DSBS,EF,YTIME)  +
          (1-imCO2CaptRateIndustry(runCy,ITECH,YTIME)) * 1e-3 * imCo2EmiFac(runCy,DSBS,EF,YTIME)  *
          sum(NAP$NAPtoALLSBS(NAP,"PG"), VmCarVal.L(runCy,NAP,YTIME))
        )
      )
    ) +
    imVarCostTech(runCy,DSBS,ITECH,YTIME) / sUnitToKUnit
  ) / imUsfEneConvSubTech(runCy,DSBS,ITECH,YTIME);
V02VarCostTech.FX(runCy,"ICT",ITECH,YTIME) = 0;
*---
V02CapCostTech.FX(runCy,DSBS,ITECH,YTIME)$(not An(YTIME) and (INDDOM(DSBS) or NENSE(DSBS)) and SECTTECH(DSBS,ITECH)) = ((
      (
        (imDisc(runCy,DSBS,YTIME)$(not TSTEAM(ITECH)) + imDisc(runCy,"PG",YTIME)$TSTEAM(ITECH)) * !! in case of chp plants we use the discount rate of power generation sector
        exp((imDisc(runCy,DSBS,YTIME)$(not TSTEAM(ITECH)) + imDisc(runCy,"PG",YTIME)$TSTEAM(ITECH)) * VmLft.L(runCy,DSBS,ITECH,YTIME))
      ) /
      (exp((imDisc(runCy,DSBS,YTIME)$(not TSTEAM(ITECH)) + imDisc(runCy,"PG",YTIME)$TSTEAM(ITECH)) * VmLft.L(runCy,DSBS,ITECH,YTIME)) - 1)
    ) *
    imCapCostTech(runCy,DSBS,ITECH,YTIME) * imCGI(runCy,YTIME) +
    imFixOMCostTech(runCy,DSBS,ITECH,YTIME) / sUnitToKUnit)
    / imUsfEneConvSubTech(runCy,DSBS,ITECH,YTIME);
*---
V02CostTech.LO(runCy,DSBS,ITECH,YTIME) = 0;
V02CostTech.L(runCy,DSBS,ITECH,YTIME) = 1;
V02CostTech.FX(runCy,DSBS,ITECH,YTIME)$DATAY(YTIME) = V02VarCostTech.L(runCy,DSBS,ITECH,YTIME) + V02CapCostTech.L(runCy,DSBS,ITECH,YTIME);
V02CostTech.FX(runCy,"ICT",ITECH,YTIME) = 0;
*---
VmConsFuelShare.LO(runCy,DSBS,EF,YTIME) = 0;
VmConsFuelShare.FX(runCy,DSBS,EF,YTIME)$DATAY(YTIME) = (imFuelCons(runCy,DSBS,EF,YTIME) / SUM(EF2, imFuelCons(runCy,DSBS,EF2,YTIME)))$SUM(EF2, imFuelCons(runCy,DSBS,EF2,YTIME));
*---
V02DemUsefulSubsecRemTech.LO(runCy,DSBS,YTIME) = 0;
V02DemUsefulSubsecRemTech.L(runCy,DSBS,YTIME)$(INDDOM(DSBS) or NENSE(DSBS)) = 2;
V02DemUsefulSubsecRemTech.FX(runCy,DSBS,YTIME)$(DATAY(YTIME) or not (INDDOM(DSBS) or NENSE(DSBS))) = 0;
*---
V02RemEquipCapTechSubsec.LO(runCy,DSBS,ITECH,YTIME) = 0;
V02RemEquipCapTechSubsec.L(runCy,DSBS,ITECH,YTIME)$((INDDOM(DSBS) or NENSE(DSBS)) and SECTTECH(DSBS,ITECH)) = 1;
V02RemEquipCapTechSubsec.FX(runCy,DSBS,ITECH,YTIME)$(DATAY(YTIME) or not SECTTECH(DSBS,ITECH) or not (INDDOM(DSBS) or NENSE(DSBS))) = 0;
*---
V02GapUsefulDemSubsec.LO(runCy,DSBS,YTIME) = 0;
V02GapUsefulDemSubsec.L(runCy,DSBS,YTIME)$(INDDOM(DSBS) or NENSE(DSBS)) = 1;
V02GapUsefulDemSubsec.FX(runCy,DSBS,YTIME)$(DATAY(YTIME) or not (INDDOM(DSBS) or NENSE(DSBS))) = 0;
*---
V02RatioRem.LO(runCy,DSBS,ITECH,YTIME) = 0;
V02RatioRem.L(runCy,DSBS,ITECH,YTIME)$(SECTTECH(DSBS,ITECH) and (INDDOM(DSBS) or NENSE(DSBS))) = 0.5;
V02RatioRem.FX(runCy,DSBS,ITECH,YTIME)$(not SECTTECH(DSBS,ITECH) or not (INDDOM(DSBS) or NENSE(DSBS))) = 0;