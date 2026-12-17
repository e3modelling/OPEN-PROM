*' @title Equations of OPEN-PROMs Heat module
*' @code

*' GENERAL INFORMATION

*' Equation format: "typical useful energy demand equation"
*' The main explanatory variables (drivers) are activity indicators (economic activity) and corresponding energy costs.
*' The type of "demand" is computed based on its past value, the ratio of the current and past activity indicators (with the corresponding elasticity), 
*' and the ratio of lagged energy costs (with the corresponding elasticities). This type of equation captures both short term and long term reactions to energy costs. 

*' * Heat module

*' This equation calculates the total heat demand in the system. It takes into account the overall need for steam
*' across sectors like transportation, industry, and power generation, adjusted for any transportation losses or distribution inefficiencies.
Q09DemTotSte(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmDemTotSte(allCy,YTIME)
        =E=
    V03ConsGrssInl(allCy,"STE",YTIME) - VmImpNetEneBrnch(allCy,"STE",YTIME);

Q09ScrapRate(allCy,TSTEAM,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V09ScrapRate(allCy,TSTEAM,YTIME)
        =E=
    1 - (1 - 1 / i09ProdLftSte(TSTEAM)) *
    V09ScrapRatePremature(allCy,TSTEAM,YTIME)
$ifThen.coalPhaseOut %coalPhaseOut% == on
*' Coal phase-out (coalPhaseOut in main.gms): coal CHP and coal heat-only plants retire linearly from 2026 to zero by 2030
*' in EU/OECD regions and by 2040 elsewhere, as the coal power plants in Q04ScrpRate.
*' With leversEndY in main.gms it ends after the region's phase-out year (2030 in EU/USA/JPN/CAZ, 2040 elsewhere) or after leversEndY, whichever is first (endCoal).
    * (1 - (1 / max(1, 31 - 10$(EU28(allCy) or sameas(allCy,"USA") or sameas(allCy,"JPN") or sameas(allCy,"CAZ")) - ord(YTIME) + 1))
           $((sameas(TSTEAM,"TSTE1AL") or sameas(TSTEAM,"TSTE1AH") or sameas(TSTEAM,"TSTE2LGN") or sameas(TSTEAM,"TSTE2OSL")) and ord(YTIME) >= 17 and ord(YTIME) <= %endCoal% and (not %leversEndY% or ord(YTIME) <= 31 - 10$(EU28(allCy) or sameas(allCy,"USA") or sameas(allCy,"JPN") or sameas(allCy,"CAZ")))))
$endIf.coalPhaseOut
    ;

Q09CapSte(allCy,TSTEAM,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCapSte(allCy,TSTEAM,YTIME)
        =E=
    (1-V09ScrapRate(allCy,TSTEAM,YTIME)) * VmCapSte(allCy,TSTEAM,YTIME-1) +
    V09GapShareSte(allCy,TSTEAM,YTIME) * V09DemGapSte(allCy,YTIME);

Q09ProdSte(allCy,TSTEAM,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmProdSte(allCy,TSTEAM,YTIME)
        =E=
    VmDemTotSte(allCy,YTIME) /
    SUM(TSTEAM2, VmCapSte(allCy,TSTEAM2,YTIME)) * 
    VmCapSte(allCy,TSTEAM,YTIME);

Q09DemGapSte(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V09DemGapSte(allCy,YTIME)
        =E=
  ( 
      VmDemTotSte(allCy,YTIME) -
      sum(TSTEAM,
        (1-V09ScrapRate(allCy,TSTEAM,YTIME)) *
        VmCapSte(allCy,TSTEAM,YTIME-1)
      ) +
  SQRT(SQR(
      VmDemTotSte(allCy,YTIME) -
      sum(TSTEAM,
        (1-V09ScrapRate(allCy,TSTEAM,YTIME)) *
        VmCapSte(allCy,TSTEAM,YTIME-1)
      )
  ))
  ) / 2 + 1e-3;

Q09CostVarProdSte(allCy,TSTEAM,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V09CostVarProdSte(allCy,TSTEAM,YTIME)
        =E=
    sum(EFS$TSTEAMTOEF(TSTEAM,EFS),
      i09ShareFuel(allCy,TSTEAM,EFS,"%fBaseY%") * 
      (
        VmPriceFuelSubsecCarVal(allCy,"STEAMP",EFS,YTIME) +
        V09CaptRateSte(allCy,TSTEAM,YTIME) * (imCo2EmiFac(allCy,"STEAMP",EFS,YTIME) + 4.17$(sameas("BMSWAS", EFS))) * VmCstCO2SeqCsts(allCy,YTIME) * 1e-3 +
        (1-V09CaptRateSte(allCy,TSTEAM,YTIME)) * 1e-3 * (imCo2EmiFac(allCy,"STEAMP",EFS,YTIME)) *
        (
          sum(NAP$NAPtoALLSBS(NAP,"STEAMP"),VmCarVal(allCy,NAP,YTIME))
*' Steam/heat production CO2 cost (costSteam in main.gms, US$/tCO2) from 2026, paid only on uncaptured CO2
*' The end year moves with leversEndY in main.gms (endCO2cost; no end by default).
          + %costSteam%$(ord(YTIME) >= 17 and ord(YTIME) <= %endCO2cost%)
        )
      )
    ) / SUM(STECH$sameas(STECH,TSTEAM),imPlantEffByType(allCy,STECH,"effHeat","%fBaseY%")) + !!i09EffSteThrm(TSTEAM,YTIME) +
    i09CostVOMSteProd(TSTEAM,YTIME) * 1e-3 -!!/ smTWhToMtoe / SUM(TCHP$sameas(TCHP,TSTEAM),VmPriceElecInd(allCy,TCHP,YTIME)) -
    (
      VmPriceFuelSubsecCarVal(allCy,"OI","ELC",YTIME) *
      smFracElecPriChp /
      SUM(TCHP$sameas(TCHP,TSTEAM),VmPriceElecInd(allCy,TCHP,YTIME))
    )$TCHP(TSTEAM);

Q09CostCapProdSte(allCy,TSTEAM,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V09CostCapProdSte(allCy,TSTEAM,YTIME)
        =E=
    (
      imDisc(allCy,"STEAMP",YTIME) * 
      exp(imDisc(allCy,"STEAMP",YTIME)* i09ProdLftSte(TSTEAM)) /
      (exp(imDisc(allCy,"STEAMP",YTIME) * i09ProdLftSte(TSTEAM))-1) * 
      (
        i09CostInvCostSteProd(TSTEAM,YTIME) * imCGI(allCy,YTIME) +
        i09CostFixOMSteProd(TSTEAM,YTIME)
      )
    ) / (i09PowToHeatRatio(TSTEAM,YTIME) + 1$TDHP(TSTEAM)) /
    (
      i09AvailRateSteProd(TSTEAM,YTIME) * 
      smGwToTwhPerYear(YTIME) * 
      smTWhToMtoe * 1e3
    );

Q09CostProdSte(allCy,TSTEAM,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V09CostProdSte(allCy,TSTEAM,YTIME)
        =E=
    V09CostCapProdSte(allCy,TSTEAM,YTIME) +
    V09CostVarProdSte(allCy,TSTEAM,YTIME);

Q09CostAvgProdSte(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCostAvgProdSte(allCy,YTIME)
        =E=
    sum(TSTEAM, 
      (VmProdSte(allCy,TSTEAM,YTIME) + 1e-6) *
      V09CostProdSte(allCy,TSTEAM,YTIME)
    ) / 
    sum(TSTEAM,VmProdSte(allCy,TSTEAM,YTIME) + 1e-6);

Q09GapShareSte(allCy,TSTEAM,YTIME)$(TIME(YTIME)$runCy(allCy)) ..
    V09GapShareSte(allCy,TSTEAM,YTIME)
        =E=
    !!i04MatFacPlaAvailCap(allCy,TSTEAM,YTIME) *
$ifThen.coalPhaseOut %coalPhaseOut% == on
*' Coal phase-out (coalPhaseOut in main.gms): no new coal CHP or coal heat-only plants from 2026.
*' With leversEndY in main.gms it ends after the region's phase-out year (2030 in EU/USA/JPN/CAZ, 2040 elsewhere) or after leversEndY, whichever is first (endCoal).
    (1 - 1$((sameas(TSTEAM,"TSTE1AL") or sameas(TSTEAM,"TSTE1AH") or sameas(TSTEAM,"TSTE2LGN") or sameas(TSTEAM,"TSTE2OSL")) and ord(YTIME) >= 17 and ord(YTIME) <= %endCoal% and (not %leversEndY% or ord(YTIME) <= 31 - 10$(EU28(allCy) or sameas(allCy,"USA") or sameas(allCy,"JPN") or sameas(allCy,"CAZ"))))) *
$endIf.coalPhaseOut
    V09CostProdSte(allCy,TSTEAM,YTIME-1) ** (-2) /
    SUM(TSTEAM2,
      !!i04MatFacPlaAvailCap(allCy,TSTEAM2,YTIME) *
$ifThen.coalPhaseOut %coalPhaseOut% == on
      (1 - 1$((sameas(TSTEAM2,"TSTE1AL") or sameas(TSTEAM2,"TSTE1AH") or sameas(TSTEAM2,"TSTE2LGN") or sameas(TSTEAM2,"TSTE2OSL")) and ord(YTIME) >= 17 and ord(YTIME) <= %endCoal% and (not %leversEndY% or ord(YTIME) <= 31 - 10$(EU28(allCy) or sameas(allCy,"USA") or sameas(allCy,"JPN") or sameas(allCy,"CAZ"))))) *
$endIf.coalPhaseOut
      V09CostProdSte(allCy,TSTEAM2,YTIME-1) ** (-2)
    );

Q09CaptRateSte(allCy,TSTEAM,YTIME)$(TIME(YTIME) $(runCy(allCy)))..
    V09CaptRateSte(allCy,TSTEAM,YTIME)
        =E=
    i09CaptRateSteProd(TSTEAM) /
    (1 + 
      EXP(20 * (
        ([VmCstCO2SeqCsts(allCy,YTIME) /
        (sum(NAP$NAPtoALLSBS(NAP,"STEAMP"),VmCarVal(allCy,NAP,YTIME)) + %costSteam%$(ord(YTIME) >= 17 and ord(YTIME) <= %endCO2cost%) + 1)] + 2 -
        [SQRT(SQR([VmCstCO2SeqCsts(allCy,YTIME) /
        (sum(NAP$NAPtoALLSBS(NAP,"STEAMP"),VmCarVal(allCy,NAP,YTIME)) + %costSteam%$(ord(YTIME) >= 17 and ord(YTIME) <= %endCO2cost%) + 1)] - 2))])/2
        -1)
      )
    );

Q09ScrapRatePremature(allCy,TSTEAM,YTIME)$(TIME(YTIME)$runCy(allCy))..
    V09ScrapRatePremature(allCy,TSTEAM,YTIME)
        =E=
    V09CostVarProdSte(allCy,TSTEAM,YTIME-1) ** (-2) /
    (
      V09CostVarProdSte(allCy,TSTEAM,YTIME-1) ** (-2) +
      (( 
        i09ScaleEndogScrap *
        sum(TCHP2$(not sameas(TSTEAM,TCHP2)),
          V09CostProdSte(allCy,TCHP2,YTIME-1)
        )
      ) ** (-2)
      )$TCHP(TSTEAM) +
      (( 
        i09ScaleEndogScrap *
        sum(TDHP2$(not sameas(TSTEAM,TDHP2)),
          V09CostProdSte(allCy,TDHP2,YTIME-1)
        )
      ) ** (-2)
      )$TDHP(TSTEAM)
    );


