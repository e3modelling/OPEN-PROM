*' @title Equations of OPEN-PROMs Prices
*' @code

*' GENERAL INFORMATION

*' Equation format: "typical useful energy demand equation"
*' The main explanatory variables (drivers) are activity indicators (economic activity) and corresponding energy costs.
*' The type of "demand" is computed based on its past value, the ratio of the current and past activity indicators (with the corresponding elasticity), 
*' and the ratio of lagged energy costs (with the corresponding elasticities). This type of equation captures both short term and long term reactions to energy costs. 

*' * Prices

*' The equation computes fuel prices per subsector and fuel with separate carbon values in
*' each sector for a specific scenario, subsector, fuel, and year.The equation considers various scenarios based
*' on the type of fuel and whether it is subject to changes in carbon values. It incorporates factors such as carbon emission factors
*' carbon values for all countries, electricity prices to industrial and residential consumers,
*' efficiency values, and the total hydrogen cost per sector.The result of the equation is the fuel price per 
*' subsector and fuel, adjusted based on changes in carbon values, electricity prices, efficiency, and hydrogen costs.
*'
*' BMSWAS price modes are derived in main.gms:
*'   static: standard recursive fuel-price dynamics.
*'   softlink: absolute backend price read from iPricesMagpie.
*'   curve/globiom: year-over-year P=a+b*Q^c ratio using lagged BMSWAS Q.
*'   curve/magpie: H12 P=pa+pb*Q+pc*Q^2 using effective 2G Q,
*'                 0.4*BMSWAS + 0.6*(BGSL+BKRS+BGAS). Non-EUR regions use
*'                 current regional Q; all EU28 members use the common EUR
*'                 price based on preceding-year EU28 Q.
*'
*' Every land-use mode writes the final BMSWAS price through Q08PriceBmswas.
*' V08BmswasPriceFactor is its common year-over-year change for biofuel
*' price pass-through.
$IFTHEN.magpieQuantityEquation "%bmswasPriceMode%" == "curve"
$IFTHEN.magpieQuantityEquationSource "%landUseEmulator%" == "magpie"
* Non-EUR H12 regions use current regional Q. EUR uses preceding-year EU28 Q
* so its common price is independent of country solve order.
Q08Bioenergy2GEffectiveQH12Magpie(allCy,YTIME)$(TIME(YTIME) $runCy(allCy))..
    V08Bioenergy2GEffectiveQH12Magpie(allCy,YTIME)
        =E=
    sum((MAGPIEH12REG,allCy2,EFS)$(mapMagpieH12Cy(MAGPIEH12REG,allCy) and mapMagpieH12Cy(MAGPIEH12REG,allCy2) and i08Bioenergy2GWeightMagpie(EFS)),
      i08Bioenergy2GWeightMagpie(EFS) * 
      (
        V03ProdPrimary(allCy2,EFS,YTIME)$(not sameas(MAGPIEH12REG,"EUR")) +
        V03ProdPrimary(allCy2,EFS,YTIME-1)$sameas(MAGPIEH12REG,"EUR")
      )
    );
$ENDIF.magpieQuantityEquationSource
$ENDIF.magpieQuantityEquation

Q08BmswasPriceFactor(allCy,YTIME)$(TIME(YTIME) $runCy(allCy))..
    V08BmswasPriceFactor(allCy,YTIME)
        =E=
    (VmPriceFuelSubsecCarVal(allCy,"PG","BMSWAS",YTIME) + 1e-6) /
    (VmPriceFuelSubsecCarVal(allCy,"PG","BMSWAS",YTIME-1) + 1e-6);

Q08SupplyCurves(allCy,EFS,YTIME)$(TIME(YTIME) $runCy(allCy))..
    V08SupplyCurves(allCy,EFS,YTIME)
      =E=
    (
$IFTHEN.bmswasBackend %bmswasPriceMode% == softlink
        iPricesMagpie(allCy,SBS,YTIME)
$ELSEIF.bmswasBackend %bmswasPriceMode% == curve
$IFTHEN.bmswasEmulatorBackend %landUseEmulator% == magpie
          sum((MAGPIEH12REG,activeMagpieScen)$mapMagpieH12Cy(MAGPIEH12REG,allCy),
            i08BmswasPriceH12Magpie(activeMagpieScen,MAGPIEH12REG,"pa",YTIME) +
            i08BmswasPriceH12Magpie(activeMagpieScen,MAGPIEH12REG,"pb",YTIME) * V08Bioenergy2GEffectiveQH12Magpie(allCy,YTIME) + 
            i08BmswasPriceH12Magpie(activeMagpieScen,MAGPIEH12REG,"pc",YTIME) * sqr(V08Bioenergy2GEffectiveQH12Magpie(allCy,YTIME))
          )
$ELSE.bmswasEmulatorBackend
          1e-3 +
          sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"a",YTIME)) + 
          sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"b",YTIME)) * 
          V03ProdPrimary(allCy,"BMSWAS",YTIME) ** sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"c",YTIME)) 
$ENDIF.bmswasEmulatorBackend
$ELSE.bmswasBackend
        1
$ENDIF.bmswasBackend
    )$sameas("BMSWAS",EFS) +
    1$(not sameas("BMSWAS",EFS));

Q08PricePrimary(allCy,EFS,YTIME)$(TIME(YTIME) and runCy(allCy) and PRIM_PRICES(EFS) and not sameas("CRO",EFS))..
    V08PricePrimary(allCy,EFS,YTIME)
      =E=
    i08PriceBase(EFS) +
    (V08PricePrimary(allCy,EFS,YTIME-1) - i08PriceBase(EFS) - i08BmswasPriceAdder(YTIME-1)$sameas(EFS,"BMSWAS")) * 
    (V08PricePrimary(allCy,"CRO",YTIME) / V08PricePrimary(allCy,"CRO",YTIME-1)) ** i08ElastPricePrimary(EFS,"CRO") *
    (V08PricePrimary(allCy,"NGS",YTIME) / V08PricePrimary(allCy,"NGS",YTIME-1)) ** i08ElastPricePrimary(EFS,"NGS") *
    (V08SupplyCurves(allCy,"BMSWAS",YTIME) / V08SupplyCurves(allCy,"BMSWAS",YTIME-1)) ** i08ElastPriceSupplyCurve(EFS,"BMSWAS") +
    i08BmswasPriceAdder(YTIME)$sameas(EFS,"BMSWAS");

Q08PriceSecondary(allCy,EFS,YTIME)$(TIME(YTIME) and runCy(allCy))..
    VmPriceSecondary(allCy,EFS,YTIME)
      =E=
    VmPriceSecondary(allCy,EFS,YTIME-1) *
    (VmCostAvgProd(allCy,EFS,YTIME) / VmCostAvgProd(allCy,EFS,YTIME-1)) ** i08ElastPriceSecondary(EFS);

Q08PriceFinal(allCy,DSBS,EFS,YTIME)$(TIME(YTIME) and runCy(allCy) and SECtoEF(DSBS,EFS))..
    VmPriceFinal(allCy,DSBS,EFS,YTIME)
      =E=
*' Liquid biofuel subsidy in transport (bioPriceCut in main.gms): a fixed amount per toe, bioPriceCut times the base-year
*' price, from 2026. The unsubsidised price (lagged price + last year's subsidy) follows its usual path, so consumers pay
*' every later increase in full, including the biomass sustainability tax.
    (VmPriceFinal(allCy,DSBS,EFS,YTIME-1) + %bioPriceCut% * imFuelPrice(allCy,DSBS,EFS,"%fBaseY%")$(TRANSE(DSBS) and BIOFUELS(EFS) and ord(YTIME) >= 18)) *
    (VmCostAvgProd(allCy,EFS,YTIME) / VmCostAvgProd(allCy,EFS,YTIME-1)) ** i08ElastPriceFinal(EFS) *
$ifThenE.h2Subsidy %h2PriceSubsidy%>0
*' H2F subsidy (h2PriceSubsidy in main.gms; same factor as in Q08PriceFuelSubsecCarVal): transport technology costs read this price.
    (1 + ((1 - i08SubsH2Shr(YTIME)) / (1 - i08SubsH2Shr(YTIME-1)) - 1)$sameas("H2F",EFS)) *
$endIf.h2Subsidy
*' End-use price cuts (same factors as in Q08PriceFuelSubsecCarVal): applied once in 2026 (ord(YTIME) = 17) and carried
*' forward by the lagged price. transpPriceCut on electricity and hydrogen in transport.
    (1 - %transpPriceCut%$(TRANSE(DSBS) and (sameas(EFS,"ELC") or sameas(EFS,"H2F")) and ord(YTIME) = 17)) *
    (1 + ((V08PricePrimary(allCy,EFS,YTIME) / V08PricePrimary(allCy,EFS,YTIME-1)) ** i08ElastPriceFinal(EFS) - 1)$PRIM_PRICES(EFS))
    - %bioPriceCut% * imFuelPrice(allCy,DSBS,EFS,"%fBaseY%")$(TRANSE(DSBS) and BIOFUELS(EFS) and ord(YTIME) >= 17);

Q08PriceFuelSubsecCarVal(allCy,SBS,EFS,YTIME)$(SECtoEF(SBS,EFS) $(not sameas("CRO",EFS))
   $(not sameas("BMSWAS",EFS)) $TIME(YTIME)
   $(not sameas("NUC",EFS)) $runCy(allCy))..
    VmPriceFuelSubsecCarVal(allCy,SBS,EFS,YTIME)
        =E=
*' Fuel prices follow the preceding value, production-cost or supply indices,
*' crude-oil pass-through, and the change in carbon cost.
*' Liquid biofuel subsidy in transport (bioPriceCut): fixed amount per toe, as in Q08PriceFinal.
    (VmPriceFuelSubsecCarVal(allCy,SBS,EFS,YTIME-1) + %bioPriceCut% * imFuelPrice(allCy,SBS,EFS,"%fBaseY%")$(TRANS1(SBS) and BIOFUELS(EFS) and ord(YTIME) >= 18)) *
    (1 + (VmCostPowGenAvgLng(allCy,YTIME-1) / VmCostPowGenAvgLng(allCy,YTIME-2) - 1)$sameas("ELC",EFS)) *
    (1 + ((VmCostAvgProdH2(allCy,YTIME-1) / VmCostAvgProdH2(allCy,YTIME-2)) ** 0.7 - 1)$sameas("H2F",EFS)) *
$ifThenE.h2Subsidy %h2PriceSubsidy%>0
*' H2F subsidy (h2PriceSubsidy in main.gms): apply only this year's change in the discount, since last year's is already
*' in the lagged price. The price then equals (1 - i08SubsH2Shr) times the unsubsidised price.
    (1 + ((1 - i08SubsH2Shr(YTIME)) / (1 - i08SubsH2Shr(YTIME-1)) - 1)$sameas("H2F",EFS)) *
$endIf.h2Subsidy
*' End-use price cuts (main.gms), applied once in 2026 (ord(YTIME) = 17) and carried forward by the lagged price:
*' transpPriceCut on electricity and hydrogen in transport,
*' elecPriceCutInd on electricity in industry, elecPriceCutBldg on electricity in buildings.
*' (bioPriceCut acts on liquid biofuels in transport only, where their blend share responds to price (Q01ShareBlend). In
*' industry and buildings liquid biofuels only enter fossil technologies at fixed base-year blend shares (i02ShareBlend), so
*' a cut there would only make those fossil technologies cheaper; solid biomass is subsidised in Q08PriceBmswas instead.)
    (1 - %transpPriceCut%$(TRANS1(SBS) and (sameas(EFS,"ELC") or sameas(EFS,"H2F")) and ord(YTIME) = 17)
       - %elecPriceCutInd%$(INDSE1(SBS) and sameas(EFS,"ELC") and ord(YTIME) = 17)
       - %elecPriceCutBldg%$(DOMSE1(SBS) and sameas(EFS,"ELC") and ord(YTIME) = 17)) *
    (1 + (VmCostAvgProdSte(allCy,YTIME-1) / VmCostAvgProdSte(allCy,YTIME-2) - 1)$sameas("STE",EFS)) *
    (1 + (V08BmswasPriceFactor(allCy,YTIME) ** i08PriceTransElast(EFS,"BMSWAS") - 1)$BIOFUELS(EFS)) *
    (1 + ((VmPriceFuelSubsecCarVal(allCy,SBS,"CRO",YTIME) / VmPriceFuelSubsecCarVal(allCy,SBS,"CRO",YTIME-1)) ** i08PriceTransElast(EFS,"CRO") - 1)$sameas("NGS",EFS)) *
    (1 + ((VmPriceFuelSubsecCarVal(allCy,SBS,"CRO",YTIME) / VmPriceFuelSubsecCarVal(allCy,SBS,"CRO",YTIME-1)) ** i08PriceTransElast(EFS,"CRO") - 1)$SECtoEFPROD("LQD",EFS)) *
    (1 + ((VmPriceFuelSubsecCarVal(allCy,SBS,"CRO",YTIME) / VmPriceFuelSubsecCarVal(allCy,SBS,"CRO",YTIME-1)) ** i08PriceTransElast(EFS,"CRO") - 1)$(sameas("HCL",EFS) or sameas("LGN",EFS))) +
    VmPriceCarbon(allCy,SBS,EFS,YTIME) - VmPriceCarbon(allCy,SBS,EFS,YTIME-1)
    - %bioPriceCut% * imFuelPrice(allCy,SBS,EFS,"%fBaseY%")$(TRANS1(SBS) and BIOFUELS(EFS) and ord(YTIME) >= 17);

* Select the land-use backend price, then apply the global sustainability tax once.
Q08PriceBmswas(allCy,SBS,YTIME)$(
  SECtoEF(SBS,"BMSWAS") $TIME(YTIME) $runCy(allCy)
)..
  VmPriceFuelSubsecCarVal(allCy,SBS,"BMSWAS",YTIME)
    =E=
*' Biofuel consumer subsidy (bioPriceCut in main.gms) from 2026: demand sectors pay (1 - bioPriceCut) of the solid biomass
*' market price but the sustainability tax in full, so the 150 EJ reference keeps limiting biomass use. Supply sectors
*' (power, heat, H2) pay the full price, so the liquid-biofuel price index (V08BmswasPriceFactor, from the PG price) is
*' not cut twice.
  (
$IFTHEN.bmswasBackend %bmswasPriceMode% == softlink
    iPricesMagpie(allCy,SBS,YTIME)
$ELSEIF.bmswasBackend %bmswasPriceMode% == curve
$IFTHEN.bmswasEmulatorBackend %landUseEmulator% == magpie
      sum((MAGPIEH12REG,activeMagpieScen)$mapMagpieH12Cy(MAGPIEH12REG,allCy),
        i08BmswasPriceH12Magpie(activeMagpieScen,MAGPIEH12REG,"pa",YTIME) +
        i08BmswasPriceH12Magpie(activeMagpieScen,MAGPIEH12REG,"pb",YTIME) * V08Bioenergy2GEffectiveQH12Magpie(allCy,YTIME) + 
        i08BmswasPriceH12Magpie(activeMagpieScen,MAGPIEH12REG,"pc",YTIME) * sqr(V08Bioenergy2GEffectiveQH12Magpie(allCy,YTIME))
      )
$ELSE.bmswasEmulatorBackend
      (VmPriceFuelSubsecCarVal(allCy,SBS,"BMSWAS",YTIME-1) - i08BmswasPriceAdder(YTIME-1)) *
      (1e-3 + 
        sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"a",YTIME)) + 
        sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"b",YTIME)) * 
        (V03ProdPrimary(allCy,"BMSWAS",YTIME-1) + 1e-6) ** sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"c",YTIME)) 
      ) /
      (1e-3 + 
        sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"a",YTIME)) +
        sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"b",YTIME)) *
          (V03ProdPrimary(allCy,"BMSWAS",YTIME-2) + 1e-6) ** sum(activeGlobiomScen, i08BmswasSupplyCoefGlobiom(activeGlobiomScen,allCy,"c",YTIME))
      )
$ENDIF.bmswasEmulatorBackend
$ELSE.bmswasBackend
    VmPriceFuelSubsecCarVal(allCy,SBS,"BMSWAS",YTIME-1) - i08BmswasPriceAdder(YTIME-1)
$ENDIF.bmswasBackend
  ) * (1 - %bioPriceCut%$(DSBS(SBS) and ord(YTIME) >= 17)) +
  i08BmswasPriceAdder(YTIME);

Q08PriceFuelSepCarbonWght(allCy,DSBS,EF,YTIME)$(SECtoEF(DSBS,EF) $TIME(YTIME) $runCy(allCy))..
V08PriceFuelSepCarbonWght(allCy,DSBS,EF,YTIME)
      =E=
    SUM(EFS$sameas(EF,EFS),
      (VmFinalEnergy(allCy,DSBS,EFS,YTIME) - V02FinalElecNonSubIndTert(allCy,DSBS,YTIME)$ELCEF(EFS) + 1e-6) /
      SUM(EFS2$SECtoEF(DSBS,EFS2), (VmFinalEnergy(allCy,DSBS,EFS2,YTIME) - V02FinalElecNonSubIndTert(allCy,DSBS,YTIME)$ELCEF(EFS2)) + 1e-6)
    );
  
Q08PriceCarbon(allCy,SBS,EFS,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmPriceCarbon(allCy,SBS,EFS,YTIME)
     =E=
    1e-3 * (
      VmCarVal(allCy,"TRADE",YTIME)$(INDSE1(SBS) or ((DOMSE1(SBS) or TRANS1(SBS) or BUN(SBS) or sameas("AG",SBS)) and ord(YTIME) > 17))
*' Light-industry climate policy cost (costLightInd in main.gms, US$/tCO2) on FD, EN, TX, OI from 2026
      + %costLightInd%$((sameas(SBS,"FD") or sameas(SBS,"EN") or sameas(SBS,"TX") or sameas(SBS,"OI")) and ord(YTIME) >= 17)
*' Road-transport climate policy cost (costTransp in main.gms, US$/tCO2) on PC, PB, GU from 2026
      + %costTransp%$((sameas(SBS,"PC") or sameas(SBS,"PB") or sameas(SBS,"GU")) and ord(YTIME) >= 17)
*' Buildings climate policy cost (costBldg in main.gms, US$/tCO2) on HOU, SE from 2026
      + %costBldg%$((sameas(SBS,"HOU") or sameas(SBS,"SE")) and ord(YTIME) >= 17)
    ) * imFactorEmissEnergyCO2(allCy,SBS,EFS);

*' The equation calculates the average fuel price per subsector. These average prices are used to further compute electricity prices in industry
*' (using the OI "other industry" avg price), as well as the aggregate fuel demand (of substitutable fuels) per subsector.
*' In the transport sector they feed into the calculation of the activity levels.
Q08PriceFuelAvgSub(allCy,DSBS,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmPriceFuelAvgSub(allCy,DSBS,YTIME)
        =E=
    sum(EF$SECtoEF(DSBS,EF), 
      V08PriceFuelSepCarbonWght(allCy,DSBS,EF,YTIME-1) *
      VmPriceFuelSubsecCarVal(allCy,DSBS,EF,YTIME-1));         

*' This equation determines the electricity industry prices based on an estimated electricity index and a technical maximum of the electricity to steam ratio
*' in Combined Heat and Power plants. The industry prices are calculated as a function of the estimated electricity index and the specified maximum
*' electricity to steam ratio. The equation ensures that the electricity industry prices remain within a realistic range, considering the technical constraints
*' of CHP plants. It involves the estimated electricity index, and a technical maximum of the electricity to steam ratio in CHP plants is incorporated to account
*' for the specific characteristics of these facilities. This equation ensures that the derived electricity industry prices align with the estimated index and
*' technical constraints, providing a realistic representation of the electricity market in the industrial sector.
Q08PriceElecInd(allCy,TCHP,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmPriceElecInd(allCy,TCHP,YTIME) 
        =E=
    (
      V02IndxElecIndPrices(allCy,TCHP,YTIME) + smElecToSteRatioChp - SQRT( SQR(V02IndxElecIndPrices(allCy,TCHP,YTIME)-smElecToSteRatioChp))
    )/2;

Q08CostAvgProd(allCy,EFS,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCostAvgProd(allCy,EFS,YTIME)
      =E=
    VmCostPowGenAvgLng(allCy,YTIME)$sameas("ELC",EFS) +
    VmCostAvgProdH2(allCy,YTIME)$sameas("H2F",EFS) +
    VmCostAvgProdSte(allCy,YTIME)$sameas("STE",EFS) +
    (
      SUM((SSBS,EFS2)$(SECtoEFPROD(SSBS,EFS) and SECtoEF(SSBS,EFS2)),
        (V03InpTotTransf(allCy,SSBS,EFS2,YTIME) + VmConsFiEneSec(allCy,SSBS,EFS2,YTIME)) * V08PricePrimary(allCy,EFS2,YTIME) +
        1e-3 * imFactorEmissProcessesCO2(allCy,SSBS,EFS2,YTIME) * sum(NAP$NAPtoALLSBS(NAP,SSBS), VmCarVal(allCy,NAP,YTIME)) * V03InpTotTransf(allCy,SSBS,EFS2,YTIME) +
        1e-3 * imFactorEmissEnergyCO2(allCy,SSBS,EFS2) * sum(NAP$NAPtoALLSBS(NAP,SSBS), VmCarVal(allCy,NAP,YTIME)) * VmConsFiEneSec(allCy,SSBS,EFS2,YTIME) + 1e-3
      ) / SUM((SSBS,EFS2)$(SECtoEFPROD(SSBS,EFS) and SECtoEF(SSBS,EFS2)), V03OutTotTransf(allCy,SSBS,EFS2,YTIME) + 1e-3)
    )$(sameas("GSL",EFS) or sameas("GDO",EFS)) +
    (
      VmCostAvgProd(allCy,EFS,YTIME-1) *
      (1 + (V08SupplyCurves(allCy,"BMSWAS",YTIME) / V08SupplyCurves(allCy,"BMSWAS",YTIME) - 1)$BIOFUELS(EFS)) *
      (1 - 0.008$BIOFUELS(EFS))
    )$(not (sameas(EFS,"STE") or sameas(EFS,"H2F") or sameas(EFS,"ELC") or sameas("GSL",EFS) or sameas("GDO",EFS)));