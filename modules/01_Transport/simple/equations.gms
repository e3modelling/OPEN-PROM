*' @title Equations of OPEN-PROMs Transport
*' @code

*' GENERAL INFORMATION

*' Equation format: "typical useful energy demand equation"
*' The main explanatory variables (drivers) are activity indicators (economic activity) and corresponding energy costs.
*' The type of "demand" is computed based on its past value, the ratio of the current and past activity indicators (with the corresponding elasticity), 
*' and the ratio of lagged energy costs (with the corresponding elasticities). This type of equation captures both short term and long term reactions to energy costs. 

*' * Transport

*' This equation calculates the activity for goods transport, considering different types of goods transport such as trucks and other freight transport.
*' The activity is influenced by factors such as GDP, population, fuel prices, and elasticities. The equation includes terms for trucks and other
*' freight transport modes.
Q01ActivGoodsTransp(allCy,TRANSE,YTIME)$(TIME(YTIME) $(TRANG(TRANSE) or BUN1(TRANSE)) $runCy(allCy))..
      V01ActivGoodsTransp(allCy,TRANSE,YTIME)
              =E=
      (
      V01ActivGoodsTransp(allCy,TRANSE,YTIME-1)
        * [i01GDPperCapita(YTIME,allCy)/i01GDPperCapita(YTIME-1,allCy)] ** 0.4 !!imElastA(allCy,TRANSE,"a",YTIME)
        * (i01Pop(YTIME,allCy)/i01Pop(YTIME-1,allCy)) ** 0.8
        * (VmPriceFuelAvgSub(allCy,TRANSE,YTIME)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1))**imElastA(allCy,TRANSE,"c1",YTIME)
        * (VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-2))**imElastA(allCy,TRANSE,"c2",YTIME)
        * prod(kpdl,
              [(VmPriceFuelAvgSub(allCy,TRANSE,YTIME-ord(kpdl))/
                VmPriceFuelAvgSub(allCy,TRANSE,YTIME-(ord(kpdl)+1)))/
                (imCGI(allCy,YTIME)**(1/6))]**(imElastA(allCy,TRANSE,"c3",YTIME)*imFPDL(TRANSE,KPDL))
          )
      )$sameas(TRANSE,"GU") +
      (
        V01ActivGoodsTransp(allCy,TRANSE,YTIME-1) *
        [i01GDPperCapita(YTIME,allCy) / i01GDPperCapita(YTIME-1,allCy)]**imElastA(allCy,TRANSE,"a",YTIME) *
        (VmPriceFuelAvgSub(allCy,TRANSE,YTIME) / VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1))**imElastA(allCy,TRANSE,"c1",YTIME) *
        (VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-2))**imElastA(allCy,TRANSE,"c2",YTIME) *
        prod(kpdl,
          [
            (VmPriceFuelAvgSub(allCy,TRANSE,YTIME-ord(kpdl)) / VmPriceFuelAvgSub(allCy,TRANSE,YTIME-(ord(kpdl)+1))) /
            (imCGI(allCy,YTIME)**(1/6))
          ]**(imElastA(allCy,TRANSE,"c3",YTIME)*imFPDL(TRANSE,KPDL))
        ) *
        (
          (V01ActivGoodsTransp(allCy,"GU",YTIME) + 1e-6) / 
          (V01ActivGoodsTransp(allCy,"GU",YTIME-1) + 1e-6)
        )**imElastA(allCy,TRANSE,"c4",YTIME)
      )$(TRANG(TRANSE) and not sameas(TRANSE,"GU")) +
      (
        V01ActivGoodsTransp(allCy,TRANSE,YTIME-1) *
        imActv(YTIME,allCy,TRANSE)
      )$BUN1(TRANSE);

*' This equation calculates the gap in transport activity, which represents the activity that needs to be filled by new technologies.
*' The gap is calculated separately for passenger cars, other passenger transportation modes, and goods transport. The equation involves
*' various terms, including the new registrations of passenger cars, the activity of passenger and goods transport, and considerations for
*' different types of transportation modes.
Q01GapTranspActiv(allCy,TRANSE,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V01GapTranspActiv(allCy,TRANSE,YTIME)
            =E=
    V01NewRegPcYearly(allCy,YTIME)$sameas(TRANSE,"PC") +
    (
      ( 
        V01ActivPassTrnsp(allCy,TRANSE,YTIME) - 
        V01ActivPassTrnsp(allCy,TRANSE,YTIME-1) + 
        SUM(TTECH$SECTTECH(TRANSE,TTECH),V01CapacityTransport(allCy,TRANSE,TTECH,YTIME-1) * V01RateScrPcTot(allCy,TRANSE,TTECH,YTIME)) +
        SQRT(SQR(
          V01ActivPassTrnsp(allCy,TRANSE,YTIME) - 
          V01ActivPassTrnsp(allCy,TRANSE,YTIME-1) + 
          SUM(TTECH$SECTTECH(TRANSE,TTECH),V01CapacityTransport(allCy,TRANSE,TTECH,YTIME-1) * V01RateScrPcTot(allCy,TRANSE,TTECH,YTIME))
        )) 
      )/2
    )$(TRANP(TRANSE) $(not sameas(TRANSE,"PC"))) +
    (
      ( 
        V01ActivGoodsTransp(allCy,TRANSE,YTIME) - 
        V01ActivGoodsTransp(allCy,TRANSE,YTIME-1) + 
        SUM(TTECH$SECTTECH(TRANSE,TTECH),V01CapacityTransport(allCy,TRANSE,TTECH,YTIME-1) * V01RateScrPcTot(allCy,TRANSE,TTECH,YTIME)) + 
        SQRT( SQR(
          V01ActivGoodsTransp(allCy,TRANSE,YTIME) - 
          V01ActivGoodsTransp(allCy,TRANSE,YTIME-1) + 
          SUM(TTECH$SECTTECH(TRANSE,TTECH),V01CapacityTransport(allCy,TRANSE,TTECH,YTIME-1) * V01RateScrPcTot(allCy,TRANSE,TTECH,YTIME))
        )) 
      )/2
    )$(TRANG(TRANSE) or BUN1(TRANSE));

*' This equation computes the annualized capital cost of new transport technologies by converting upfront investment costs 
*' into equivalent annual payments. It applies the annuity factor to spread the capital cost over the technology’s lifetime.
*' It also includes state subsidy, as the amount that is purposed to each technology, except if a low cost bound is reached.
Q01CapCostAnnualized(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME) $SECTTECH(TRANSE,TTECH) $runCy(allCy))..
    V01CapCostAnnualized(allCy,TRANSE,TTECH,YTIME)
          =E=
    (
      (imDisc(allCy,TRANSE,YTIME)*exp(imDisc(allCy,TRANSE,YTIME)*VmLft(allCy,TRANSE,TTECH,YTIME)))
      /
      (exp(imDisc(allCy,TRANSE,YTIME)*VmLft(allCy,TRANSE,TTECH,YTIME)) - 1)
    ) * (imCapCostTech(allCy,TRANSE,TTECH,YTIME) - VmSubsiDemTech(allCy,TRANSE,TTECH,YTIME)) *
    imCGI(allCy,YTIME)
;

* -----------------------------------------------------------------------------
* Q01CostFuel: Calculates the total fuel cost for transport technologies.
* 
* This equation includes:
* - Specific Fuel consumption multiplied by fuel prices for each fuel type (EF).
* - Special handling for plug-in hybrid technologies:
*     - Non-electric portion weighted by (1 - share of electric mileage).
*     - Electric portion weighted by share of electric mileage.
* - Additional variable costs specific to the technology.
* - Renewable value adjustment for non-renewable technologies.
* 
* The total cost is scaled by:
* - Transport activity (in 1000 vehicle-km) for passenger cars.
* - Annual consumption (Gpkm/Gtkm per transport unit) for other transport modes.
* -----------------------------------------------------------------------------
Q01CostFuel(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME) $SECTTECH(TRANSE,TTECH) $runCy(allCy))..
    V01CostFuel(allCy,TRANSE,TTECH,YTIME)
        =E=
    (
      (
        sum(EFS$TTECHtoEF(TTECH,EFS),
          V01ConsSpecificFuel(allCy,TRANSE,TTECH,EFS,YTIME) * 
          V01ShareBlend(allCy,TRANSE,EFS,YTIME) *
          (VmPriceFinal(allCy,TRANSE,EFS,YTIME) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME))
        ) 
      )$(not PLUGIN(TTECH)) +
      (
        sum(EFS$(TTECHtoEF(TTECH,EFS) $(not sameas("ELC",EFS))),
          (1-i01ShareAnnMilePlugInHybrid(allCy,YTIME)) * 
          V01ShareBlend(allCy,TRANSE,EFS,YTIME) *
          V01ConsSpecificFuel(allCy,TRANSE,TTECH,EFS,YTIME) * !! ktoe / Activity
          (VmPriceFinal(allCy,TRANSE,EFS,YTIME) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME))
        ) +
        i01ShareAnnMilePlugInHybrid(allCy,YTIME) *
        V01ConsSpecificFuel(allCy,TRANSE,TTECH,"ELC",YTIME) *
        VmPriceFinal(allCy,TRANSE,"ELC",YTIME)
      )$PLUGIN(TTECH) +
      imVarCostTech(allCy,TRANSE,TTECH,YTIME)
    ) *
    (
      1$(not sameas(TRANSE,"PC")) +
      1e-3 * V01ActivPassTrnsp(allCy,TRANSE,YTIME)$sameas(TRANSE,"PC")
    )
    ;

* -----------------------------------------------------------------------------
* Q01CostTranspPerMeanConsSize: Calculates the total cost per transport unit.
*
* This equation sums up the following cost components for each transport 
* technology and year:
* - Annualized capital cost (V01CapCostAnnualized)
* - Fixed operation and maintenance cost (imFixOMCostTech)
* - Fuel cost (V01CostFuel)
*
* The result represents the total cost per mean consumption size:
* - In k$US2015 per vehicle for passenger cars
* - In k$US2015 per Gpkm or Gtkm for other transport modes
* -----------------------------------------------------------------------------
Q01CostTranspPerMeanConsSize(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME)$runCy(allCy)$SECTTECH(TRANSE,TTECH))..
    V01CostTranspPerMeanConsSize(allCy,TRANSE,TTECH,YTIME)
        =E=
      0 *V01CapCostAnnualized(allCy,TRANSE,TTECH,YTIME) +
*' Zero-emission bus and truck running-cost support (zevOpexSupport in main.gms) from 2026 to 2030, the vehicles target
*' year (ord(YTIME) 17 to 21; subsidiesToEnd and leversEndY move the end, see endSub30 in main.gms): fraction of O&M + fuel cost.
      (1 - %zevOpexSupport%$((sameas(TRANSE,"PB") or sameas(TRANSE,"GU")) and (sameas(TTECH,"TELC") or sameas(TTECH,"TH2F")) and ord(YTIME) >= 17 and ord(YTIME) <= %endSub30%)) *
      (
        imFixOMCostTech(allCy,TRANSE,TTECH,YTIME) +
        V01CostFuel(allCy,TRANSE,TTECH,YTIME)
      )
$ifThenE.evSubsidy %evSubsidyPC%>0
*' Purchase subsidy for electric and fuel-cell cars (evSubsidyPC in main.gms, kUS$2015 per car) from 2026 to 2030, the
*' vehicles target year (ord(YTIME) 17 to 21; subsidiesToEnd and leversEndY move the end, see endSub30 in main.gms),
*' annualised with the car discount rate and lifetime as in Q01CapCostAnnualized.
      - (
          imDisc(allCy,TRANSE,YTIME) * exp(imDisc(allCy,TRANSE,YTIME) * VmLft(allCy,TRANSE,TTECH,YTIME)) /
          (exp(imDisc(allCy,TRANSE,YTIME) * VmLft(allCy,TRANSE,TTECH,YTIME)) - 1) *
          %evSubsidyPC% * imCGI(allCy,YTIME)
        )$(sameas(TRANSE,"PC") and (sameas(TTECH,"TELC") or sameas(TTECH,"TH2F")) and ord(YTIME) >= 17 and ord(YTIME) <= %endSub30%)
$endIf.evSubsidy
      ;

* -------------------------------------------------------------------------------
* Q01ShareTechTr: Calculates the share of each transport technology in total sectoral use.
*
* Key components:
* - imMatrFactor: Maturity factor of the technology, representing readiness or adoption potential.
* - V01CostTranspPerMeanConsSize: Transportation cost per mean consumer size, reflecting cost efficiency.
*
* Result:
* - V01ShareTechTr: Dimensionless value representing the share of each technology in total sectoral use.
* -------------------------------------------------------------------------------
Q01ShareTechTr(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME) $SECTTECH(TRANSE,TTECH) $runCy(allCy))..
    V01ShareTechTr(allCy,TRANSE,TTECH,YTIME)
      =E=
    imMatrFactor(allCy,TRANSE,TTECH,YTIME) *
    V01CostTranspPerMeanConsSize(allCy,TRANSE,TTECH,YTIME-1) ** (-2) /
    sum(TTECH2$SECTTECH(TRANSE,TTECH2), 
      imMatrFactor(allCy,TRANSE,TTECH2,YTIME) * 
      V01CostTranspPerMeanConsSize(allCy,TRANSE,TTECH2,YTIME-1) ** (-2)
    );

* -----------------------------------------------------------------------------
* Q01StockPcYearly: Computes the total stock of passenger cars (in millions).
*
* This equation estimates the yearly stock of passenger cars for each country 
* and year by applying a per-capita ownership level to the total population.
* -----------------------------------------------------------------------------
Q01StockPcYearly(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
      V01StockPcYearly(allCy,YTIME)
            =E=
      V01PcOwnPcLevl(allCy,YTIME) * 
      (i01Pop(YTIME,allCy) * 1000);

Q01StockPcYearlyTech(allCy,TTECH,YTIME)$(TIME(YTIME)$runCy(allCy)$SECTTECH("PC",TTECH))..
      V01StockPcYearlyTech(allCy,TTECH,YTIME)
            =E=
      V01StockPcYearlyTech(allCy,TTECH,YTIME-1) * 
      (1 - V01RateScrPcTot(allCy,"PC",TTECH,YTIME)) +
      V01NewRegPcTechYearly(allCy,TTECH,YTIME);

* This equation computes the new registrations of passenger cars per technology for each country. 
Q01NewRegPcTechYearly(allCy,TTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V01NewRegPcTechYearly(allCy,TTECH,YTIME)
        =E=
    V01ShareTechTr(allCy,"PC",TTECH,YTIME) *
    V01GapTranspActiv(allCy,"PC",YTIME);

*' This equation calculates the new registrations of passenger cars for a given year. It considers the market extension due to GDP-dependent and independent factors.
*' The new registrations are influenced by the population, GDP, and the number of scrapped vehicles from the previous year.
Q01NewRegPcYearly(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V01NewRegPcYearly(allCy,YTIME)
            =E=
    (
      V01StockPcYearly(allCy,YTIME) - 
      V01StockPcYearly(allCy,YTIME-1) +
      V01NumPcScrap(allCy,YTIME) +
    sqrt(sqr(
      V01StockPcYearly(allCy,YTIME) - 
      V01StockPcYearly(allCy,YTIME-1) +
      V01NumPcScrap(allCy,YTIME)))
    ) / 2;

*' This equation calculates the passenger transport activity for various modes of transportation, including passenger cars, aviation, and other passenger transportation modes.
*' The activity is influenced by factors such as fuel prices, GDP per capita, and elasticities specific to each transportation mode. The equation uses past activity levels and
*' price trends to estimate the current year's activity. The coefficients and exponents in the equation represent the sensitivities of activity to changes in various factors.
Q01ActivPassTrnsp(allCy,TRANSE,YTIME)$(TIME(YTIME) $TRANP(TRANSE) $runCy(allCy))..
      V01ActivPassTrnsp(allCy,TRANSE,YTIME)
              =E=
      (  !! passenger cars
        V01ActivPassTrnsp(allCy,TRANSE,YTIME-1) *
        !!(VmPriceFuelAvgSub(allCy,TRANSE,YTIME)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1))**imElastA(allCy,TRANSE,"b1",YTIME) *
        !!(VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-2))**imElastA(allCy,TRANSE,"b2",YTIME) *
        [(V01StockPcYearly(allCy,YTIME)/(i01Pop(YTIME,allCy)*1000))/(V01PcOwnPcLevl(allCy,YTIME-1))]**imElastA(allCy,TRANSE,"b3",YTIME) *
        [i01GDPperCapita(YTIME,allCy) / i01GDPperCapita(YTIME-1,allCy)] ** 0.2 !!imElastA(allCy,TRANSE,"b4",YTIME)
      )$sameas(TRANSE,"PC") +
      (  !! passenger aviation
        V01ActivPassTrnsp(allCy,TRANSE,YTIME-1) *
        [i01GDPperCapita(YTIME,allCy) / i01GDPperCapita(YTIME-1,allCy)] ** imElastA(allCy,TRANSE,"a",YTIME) *
        [i01Pop(YTIME,allCy) / i01Pop(YTIME-1,allCy)] ** 0.4 *
        (VmPriceFuelAvgSub(allCy,TRANSE,YTIME)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1))**imElastA(allCy,TRANSE,"c1",YTIME) *
        (VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-2))**imElastA(allCy,TRANSE,"c2",YTIME)
      )$sameas(TRANSE,"PA") +
      (   !! other passenger transportation modes
        V01ActivPassTrnsp(allCy,TRANSE,YTIME-1) *
        [(i01GDP(YTIME,allCy)/i01Pop(YTIME,allCy))/(i01GDP(YTIME-1,allCy)/i01Pop(YTIME-1,allCy))]**imElastA(allCy,TRANSE,"a",YTIME) *
        (VmPriceFuelAvgSub(allCy,TRANSE,YTIME)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1))**imElastA(allCy,TRANSE,"c1",YTIME) *
        (VmPriceFuelAvgSub(allCy,TRANSE,YTIME-1)/VmPriceFuelAvgSub(allCy,TRANSE,YTIME-2))**imElastA(allCy,TRANSE,"c2",YTIME) *
        [(V01StockPcYearly(allCy,YTIME)*V01ActivPassTrnsp(allCy,"PC",YTIME))/(V01StockPcYearly(allCy,YTIME-1)*V01ActivPassTrnsp(allCy,"PC",YTIME-1))]**imElastA(allCy,TRANSE,"c4",YTIME) *
        prod(kpdl,
          [(VmPriceFuelAvgSub(allCy,TRANSE,YTIME-ord(kpdl))/
            VmPriceFuelAvgSub(allCy,TRANSE,YTIME-(ord(kpdl)+1)))/
            (imCGI(allCy,YTIME)**(1/6))
          ]**(imElastA(allCy,TRANSE,"c3",YTIME)*imFPDL(TRANSE,KPDL))
        ) *
        [i01Pop(YTIME,allCy) / i01Pop(YTIME-1,allCy)] ** 0.4
      )$(TRANP(TRANSE) and not (sameas(TRANSE,"PC") or sameas(TRANSE,"PA")));

*' This equation calculates the number of scrapped passenger cars based on the scrapping rate and the stock of passenger cars from the previous year.
*' The scrapping rate represents the proportion of cars that are retired from the total stock, and it influences the annual number of cars taken out of service.
Q01NumPcScrap(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V01NumPcScrap(allCy,YTIME)
            =E=
    SUM(TTECH,
      V01RateScrPcTot(allCy,"PC",TTECH,YTIME) * 
      V01StockPcYearlyTech(allCy,TTECH,YTIME-1)
    );

*' This equation estimates vehicle ownership per capita for each country and year.
*' It applies the Gompertz function to model how car ownership evolves in relation to GDP per capita.
*' The formulation includes parameters that introduce a saturation effect, ensuring the model reflects
*' an upper limit (asymptote) of car ownership as income levels rise.
Q01PcOwnPcLevl(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V01PcOwnPcLevl(allCy,YTIME)
          =E=
    i01PassCarsMarkSat(allCy) *
    EXP(
      -i01Sigma(allCy,"S1") *
      EXP(-i01Sigma(allCy,"S2") * i01GDPperCapita(YTIME,allCy) / 10000)
    );

Q01RateScrPcTot(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V01RateScrPcTot(allCy,TRANSE,TTECH,YTIME)
        =E=
    1 - (1 - 1 / i01TechLft(allCy,TRANSE,TTECH,YTIME)) *
    (1 - V01PremScrp(allCy,TRANSE,TTECH,YTIME));
    
Q01PremScrp(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME)$SECTTECH(TRANSE,TTECH)$runCy(allCy))..
    V01PremScrp(allCy,TRANSE,TTECH,YTIME)
        =E=
    1 -
    (V01CostFuel(allCy,TRANSE,TTECH,YTIME-1)) ** (-1) /
    (
      V01CostFuel(allCy,TRANSE,TTECH,YTIME-1) ** (-1) +
      0.05*i01PremScrpFac(allCy,TRANSE,TTECH,YTIME) *
      SUM(TTECH2$(not sameas(TTECH2,TTECH) and SECTTECH(TRANSE,TTECH2)),
        V01CostTranspPerMeanConsSize(allCy,TRANSE,TTECH2,YTIME-1) ** (-1)
      )
    );

Q01ShareBlend(allCy,TRANSE,EFS,YTIME)$(TIME(YTIME)$SECtoEF(TRANSE,EFS)$runCy(allCy) and yes$SUM(EFS2,BLENDMAP(EFS2,EFS)))..
    V01ShareBlend(allCy,TRANSE,EFS,YTIME)
      =E=
    i01calibweibul(allCy,TRANSE,EFS,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME-1) + 1e-6) ** (-2) /
    SUM(EFS2$(BLENDMAP(EFS,EFS2) or BLENDMAP2(EFS,EFS2)),
      i01calibweibul(allCy,TRANSE,EFS2,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS2,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS2,YTIME-1) + 1e-6) ** (-2)
    )
$ifThenE.blendMandate (%safMandate%>0)or(%roadBioMandate%>0)
*' Biofuel blending mandates (main.gms): minimum bio share M in a fossil/bio blend, rising linearly from 0 in 2025
*' (ord(YTIME) = 16) to the 2050 value (ord(YTIME) = 41) and held after.
*' safMandate: biokerosene in the aviation kerosene blend (PA, BAV).
*' roadBioMandate: biogasoline in the gasoline blend and biodiesel in the diesel blend of road transport (ROAD: PC, PB, GU).
*' Where the price-driven bio share L is below M, the biofuel gets max(0, M - L) more and its fossil pair the same amount
*' less, so the two shares still sum to 1. Each blend has only the fossil fuel and its bio pair, so the fossil L is 1 - L(bio).
*' The blended price enters the vehicle fuel cost (Q01CostFuel), so consumers pay the mandate's extra cost.
*' The end year moves with leversEndY in main.gms (endMandate; no end by default).
    + (
        ((%safMandate%$(sameas(TRANSE,"PA") or sameas(TRANSE,"BAV")) + %roadBioMandate%$ROAD(TRANSE)) *
          min(1, max(0, (ord(YTIME) - 16) / (41 - 16)))$(ord(YTIME) <= %endMandate%) -
         i01calibweibul(allCy,TRANSE,EFS,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME-1) + 1e-6) ** (-2) /
         SUM(EFS2$(BLENDMAP(EFS,EFS2) or BLENDMAP2(EFS,EFS2)),
           i01calibweibul(allCy,TRANSE,EFS2,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS2,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS2,YTIME-1) + 1e-6) ** (-2))
        ) +
        sqrt(sqr(
          (%safMandate%$(sameas(TRANSE,"PA") or sameas(TRANSE,"BAV")) + %roadBioMandate%$ROAD(TRANSE)) *
            min(1, max(0, (ord(YTIME) - 16) / (41 - 16)))$(ord(YTIME) <= %endMandate%) -
          i01calibweibul(allCy,TRANSE,EFS,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME-1) + 1e-6) ** (-2) /
          SUM(EFS2$(BLENDMAP(EFS,EFS2) or BLENDMAP2(EFS,EFS2)),
            i01calibweibul(allCy,TRANSE,EFS2,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS2,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS2,YTIME-1) + 1e-6) ** (-2))
        ))
      )$(((%safMandate% > 0) and (sameas(TRANSE,"PA") or sameas(TRANSE,"BAV")) and sameas(EFS,"BKRS")) or
         ((%roadBioMandate% > 0) and ROAD(TRANSE) and (sameas(EFS,"BGSL") or sameas(EFS,"BGDO")))) / 2
    - (
        (i01calibweibul(allCy,TRANSE,EFS,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME-1) + 1e-6) ** (-2) /
         SUM(EFS2$(BLENDMAP(EFS,EFS2) or BLENDMAP2(EFS,EFS2)),
           i01calibweibul(allCy,TRANSE,EFS2,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS2,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS2,YTIME-1) + 1e-6) ** (-2)) -
         1 + (%safMandate%$(sameas(TRANSE,"PA") or sameas(TRANSE,"BAV")) + %roadBioMandate%$ROAD(TRANSE)) *
          min(1, max(0, (ord(YTIME) - 16) / (41 - 16)))$(ord(YTIME) <= %endMandate%)
        ) +
        sqrt(sqr(
          i01calibweibul(allCy,TRANSE,EFS,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS,YTIME-1) + 1e-6) ** (-2) /
          SUM(EFS2$(BLENDMAP(EFS,EFS2) or BLENDMAP2(EFS,EFS2)),
            i01calibweibul(allCy,TRANSE,EFS2,YTIME) * (VmPriceFinal(allCy,TRANSE,EFS2,YTIME-1) + VmPriceCarbon(allCy,TRANSE,EFS2,YTIME-1) + 1e-6) ** (-2)) -
          1 + (%safMandate%$(sameas(TRANSE,"PA") or sameas(TRANSE,"BAV")) + %roadBioMandate%$ROAD(TRANSE)) *
            min(1, max(0, (ord(YTIME) - 16) / (41 - 16)))$(ord(YTIME) <= %endMandate%)
        ))
      )$(((%safMandate% > 0) and (sameas(TRANSE,"PA") or sameas(TRANSE,"BAV")) and sameas(EFS,"KRS")) or
         ((%roadBioMandate% > 0) and ROAD(TRANSE) and (sameas(EFS,"GSL") or sameas(EFS,"GDO")))) / 2
$endIf.blendMandate
    ;

$ontext
    (
      i01calibweibul(allCy,TRANSE,TTECH,EF) * VmPriceFuelSubsecCarVal(allCy,TRANSE,EF,YTIME-1) ** (-2) /
      SUM(EF2$TTECHtoEF(TTECH,EF2),i01calibweibul(allCy,TRANSE,TTECH,EF2) * VmPriceFuelSubsecCarVal(allCy,TRANSE,EF2,YTIME-1) ** (-2))
    )$(not PLUGIN(TTECH)) +
    (
      i01calibweibul(allCy,TRANSE,TTECH,EF) * VmPriceFuelSubsecCarVal(allCy,TRANSE,EF,YTIME-1) ** (-2) /
      SUM(EF2$(TTECHtoEF(TTECH,EF2) and not sameas("ELC",EF2)),i01calibweibul(allCy,TRANSE,TTECH,EF2) * VmPriceFuelSubsecCarVal(allCy,TRANSE,EF2,YTIME-1) ** (-2))
    )$(PLUGIN(TTECH) and not sameas("ELC",EF));
$offtext
    

$ontext
Q01ShareBioBlend(allCy,TRANSE,TTECH,EF,YTIME)$(TIME(YTIME) $SECTTECH(TRANSE,TTECH) $TTECHtoEF(TTECH,EF) $runCy(allCy))..
      V01ShareBioBlend(allCy,TRANSE,EF,YTIME)
      =E=
    (
      0.8 / (1 + exp(i01calb(allCy,TRANSE,EF) + 2 * log(VmPriceFuelSubsecCarVal(allCy,TRANSE,EF,YTIME) / SUM(EF2$(BioToFossilFuel(EF,EF2)), VmPriceFuelSubsecCarVal(allCy,TRANSE,EF2,YTIME)))))
    )$BIOFUELS(EF) +
    SUM(EF2$(BioToFossilFuel(EF2,EF)),
      1 - 0.8 / (1 + exp(i01calb(allCy,TRANSE,EF2) + 2 * log(VmPriceFuelSubsecCarVal(allCy,TRANSE,EF2,YTIME) / VmPriceFuelSubsecCarVal(allCy,TRANSE,EF,YTIME))))
    );
$offtext


Q01ConsFuelTransport(allCy,TRANSE,EFS,YTIME)$(TIME(YTIME) $SECtoEF(TRANSE,EFS) $runCy(allCy))..
    V01ConsFuelTransport(allCy,TRANSE,EFS,YTIME)
        =E=
    SUM(TTECH$(TTECHtoEF(TTECH,EFS) and SECTTECH(TRANSE,TTECH) and not PLUGIN(TTECH)),
      V01CapacityTransport(allCy,TRANSE,TTECH,YTIME) * !![pkm] mvh
      V01ShareBlend(allCy,TRANSE,EFS,YTIME) *
      V01ConsSpecificFuel(allCy,TRANSE,TTECH,EFS,YTIME) / 1000 *!!Ktoe / pkm   ktoe/km
      (1$(not sameas(TRANSE,"PC")) + V01ActivPassTrnsp(allCy,TRANSE,YTIME)$sameas(TRANSE,"PC")) !!km/vh
    ) +
    SUM(PLUGIN$(TTECHtoEF(PLUGIN,EFS) and SECTTECH(TRANSE,PLUGIN)),
      (
        i01ShareAnnMilePlugInHybrid(allCy,YTIME) *
        V01CapacityTransport(allCy,TRANSE,PLUGIN,YTIME) * !![pkm] mvh
        V01ConsSpecificFuel(allCy,TRANSE,PLUGIN,EFS,YTIME) / 1000
      )$sameas("ELC",EFS) +
      (
        (1-i01ShareAnnMilePlugInHybrid(allCy,YTIME)) *
        V01ShareBlend(allCy,TRANSE,EFS,YTIME) *
        V01CapacityTransport(allCy,TRANSE,PLUGIN,YTIME) * !![pkm] mvh
        V01ConsSpecificFuel(allCy,TRANSE,PLUGIN,EFS,YTIME) / 1000
      )$(not sameas("ELC",EFS))
    );

Q01CapacityTransport(allCy,TRANSE,TTECH,YTIME)$(TIME(YTIME)$SECTTECH(TRANSE,TTECH)$runCy(allCy))..
  V01CapacityTransport(allCy,TRANSE,TTECH,YTIME)
      =E=
  V01CapacityTransport(allCy,TRANSE,TTECH,YTIME-1) * (1 - V01RateScrPcTot(allCy,TRANSE,TTECH,YTIME)) +
  V01ShareTechTr(allCy,TRANSE,TTECH,YTIME) *  V01GapTranspActiv(allCy,TRANSE,YTIME);
