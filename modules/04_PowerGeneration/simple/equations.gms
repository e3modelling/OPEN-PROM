*' @title Equations of OPEN-PROMs Power Generation
*' @code

*' GENERAL INFORMATION

*' Equation format: "typical useful energy demand equation"
*' The main explanatory variables (drivers) are activity indicators (economic activity) and corresponding energy costs.
*' The type of "demand" is computed based on its past value, the ratio of the current and past activity indicators (with the corresponding elasticity), 
*' and the ratio of lagged energy costs (with the corresponding elasticities). This type of equation captures both short term and long term reactions to energy costs. 

*' Power Generation

*' This equation calculates the estimated electricity generation of Combined Heat and Power plantsin a specific countryand time period.
*' The estimation is based on the fuel consumption of CHP plants, their electricity prices, the maximum share of CHP electricity in total demand, and the overall
*' electricity demand. The equation essentially estimates the electricity generation of CHP plants by considering their fuel consumption, electricity prices, and the maximum
*' share of CHP electricity in total demand. The square root expression ensures that the estimated electricity generation remains non-negative.
Q04ProdElecEstCHP(allCy,TCHP,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04ProdElecEstCHP(allCy,TCHP,YTIME) 
        =E=
    VmProdSte(allCy,TCHP,YTIME) / VmPriceElecInd(allCy,TCHP,YTIME) / smTWhToMtoe;

*' The equation calculates the total electricity demand by summing the components of final energy consumption in electricity, final non-energy consumption in electricity,
*' distribution losses, and final consumption in the energy sector for electricity, and then subtracting net imports. The result is normalized using a conversion factor 
*' which converts terawatt-hours (TWh) to million tonnes of oil equivalent (Mtoe). The formula provides a comprehensive measure of the factors contributing
*' to the total electricity demand.
Q04DemElecTot(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04DemElecTot(allCy,YTIME)
        =E=
    (V03ConsGrssInl(allCy,"ELC",YTIME) - VmImpNetEneBrnch(allCy,"ELC",YTIME)) / smTWhToMtoe;          

*' This equation calculates the CAPEX and the Fixed Costs of each power generation unit, taking into account its discount rate and life expectancy, 
*' for each region (country) and year. Learning curves applied only to CAPEX costs with cost breakdown.
*' Formula: Cost = [LearnableFraction × CostMultiplier + (1-LearnableFraction)] × InitialCost
Q04CapexFixCostPG(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04CapexFixCostPG(allCy,PGALL,YTIME)
        =E=         
    ( 
      imDisc(allCy,"PG",YTIME) * exp(imDisc(allCy,"PG",YTIME) * i04TechLftPlaType(allCy,PGALL))
      / (exp(imDisc(allCy,"PG",YTIME) * i04TechLftPlaType(allCy,PGALL)) -1)
    ) * i04GrossCapCosSubRen(allCy,PGALL,YTIME) * 1000 * imCGI(allCy,YTIME) 
    * 
    (
$ifthen.curves "%Curves%" == "LearningCurves" 
        sum(LCTECH$sameas(LCTECH,PGALL), i10LearnableFraction(LCTECH) * VmCostLC(LCTECH,YTIME) + (1 - i10LearnableFraction(LCTECH)))$LCTECH(PGALL)
        + 1$(not LCTECH(PGALL))
$else.curves
        1 
$endif.curves
    ) +
    i04FixOandMCost(allCy,PGALL,YTIME);

Q04CostCapTech(allCy,PGALL,YTIME)$(time(YTIME) $runCy(allCy))..
    V04CostCapTech(allCy,PGALL,YTIME) 
        =E=
    V04CapexRESRate(allCy,PGALL,YTIME) * V04CapexFixCostPG(allCy,PGALL,YTIME) /
    (i04AvailRate(allCy,PGALL,YTIME) * smGwToTwhPerYear(YTIME) * 1000)
 !!#UPT   * (imCostCapTechDisc(YTIME)$(sameas(PGALL,"ATHBMSCCS")) + 1$(not sameas(PGALL,"ATHBMSCCS")))
$ifThenE.prodSubRES %prodSubRES%>0
*' Production subsidy for solar and wind (prodSubRES in main.gms, US$2015/MWh = 1e-3 kUS$2015/MWh) from 2026 to 2030
*' (ord(YTIME) 17 to 21, the renewables target year),
*' capped smoothly at 80% of the capital cost per MWh: min(s, 0.8*cost) = (s + 0.8*cost - |s - 0.8*cost|) / 2.
    - (
        %prodSubRES% * 1e-3 +
        0.8 * V04CapexRESRate(allCy,PGALL,YTIME) * V04CapexFixCostPG(allCy,PGALL,YTIME) / (i04AvailRate(allCy,PGALL,YTIME) * smGwToTwhPerYear(YTIME) * 1000) -
        sqrt(sqr(
          %prodSubRES% * 1e-3 -
          0.8 * V04CapexRESRate(allCy,PGALL,YTIME) * V04CapexFixCostPG(allCy,PGALL,YTIME) / (i04AvailRate(allCy,PGALL,YTIME) * smGwToTwhPerYear(YTIME) * 1000)
        ))
      )$(PGRENSW(PGALL) and ord(YTIME) >= 17 and ord(YTIME) <= 21) / 2
$endIf.prodSubRES
    ;

*' Compute the variable cost of each power plant technology for every region,
*' By utilizing the gross cost, fuel prices, CO2 emission factors & capture, and plant efficiency.
*' Captured biogenic CO2 (BECCS) earns the carbon price plus the carbon-removal payment cdrPayBECCS (main.gms, US$2015/tCO2)
*' from 2026 to 2050, the bioenergy target year (ord(YTIME) 17 to 41). The cost stays non-negative through the max(.,0) form below; Q04CO2CaptRate sees the same payment for ATHBMSCCS.
Q04CostVarTech(allCy,PGALL,YTIME)$(time(YTIME) $runCy(allCy))..
    V04CostVarTech(allCy,PGALL,YTIME)
        =E=
      (
        i04VarCost(PGALL,YTIME) / 1e3 + 
        sum(PGEF$PGALLtoEF(PGALL,PGEF), 
          i04ShareFuels(allCy,PGALL,PGEF) * 
          (
            VmPriceFuelSubsecCarVal(allCy,"PG",PGEF,YTIME) +
            V04CO2CaptRate(allCy,PGALL,YTIME) * VmCstCO2SeqCsts(allCy,YTIME) * 1e-3 * (imCo2EmiFac(allCy,"PG",PGEF,YTIME) + 4.17$sameas("BMSWAS", PGEF)) +
            (1-V04CO2CaptRate(allCy,PGALL,YTIME)) * 1e-3 * imCo2EmiFac(allCy,"PG",PGEF,YTIME) * sum(NAP$NAPtoALLSBS(NAP,"PG"), VmCarVal(allCy,NAP,YTIME)) -
            V04CO2CaptRate(allCy,PGALL,YTIME) * 1e-3 * (4.17$sameas("BMSWAS", PGEF)) * (sum(NAP$NAPtoALLSBS(NAP,"PG"), VmCarVal(allCy,NAP,YTIME)) + %cdrPayBECCS%$(ord(YTIME) >= 17 and ord(YTIME) <= 41))
          ) * smTWhToMtoe / imPlantEffByType(allCy,PGALL,"effELC",YTIME)
        ) +
        SQRT(SQR(
          i04VarCost(PGALL,YTIME) / 1e3 + 
          sum(PGEF$PGALLtoEF(PGALL,PGEF), 
            i04ShareFuels(allCy,PGALL,PGEF) * 
            (
              VmPriceFuelSubsecCarVal(allCy,"PG",PGEF,YTIME) +
              V04CO2CaptRate(allCy,PGALL,YTIME) * VmCstCO2SeqCsts(allCy,YTIME) * 1e-3 * (imCo2EmiFac(allCy,"PG",PGEF,YTIME) + 4.17$sameas("BMSWAS", PGEF)) +
              (1-V04CO2CaptRate(allCy,PGALL,YTIME)) * 1e-3 * imCo2EmiFac(allCy,"PG",PGEF,YTIME) * sum(NAP$NAPtoALLSBS(NAP,"PG"), VmCarVal(allCy,NAP,YTIME)) -
              V04CO2CaptRate(allCy,PGALL,YTIME) * 1e-3 * (4.17$sameas("BMSWAS", PGEF)) * (sum(NAP$NAPtoALLSBS(NAP,"PG"), VmCarVal(allCy,NAP,YTIME)) + %cdrPayBECCS%$(ord(YTIME) >= 17 and ord(YTIME) <= 41))
            ) * smTWhToMtoe / imPlantEffByType(allCy,PGALL,"effELC",YTIME)
          )
        ))
      ) / 2 + 1e-3;

*' The equation calculates the hourly production cost of a power generation plant used in investment decisions. The cost is determined based on various factors,
*' including the discount rate, gross capital cost, fixed operation and maintenance cost, availability rate, variable cost, renewable value, and fuel prices.
*' The production cost is normalized per unit of electricity generated (kEuro2005/kWh) and is considered for each hour of the day. The equation includes considerations
*' for renewable plants (excluding certain types) and fossil fuel plants. If a feed-in tariff is defined for this technology, it takes precedence over the calculated sum.
Q04CostHourProdInvDec(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04CostHourProdInvDec(allCy,PGALL,YTIME)
        =E=             
    (
      (V04CostCapTech(allCy,PGALL,YTIME) + V04CostVarTech(allCy,PGALL,YTIME)) +
      (2 * (V04CostCapTech(allCy,PGALL,YTIME) + V04CostVarTech(allCy,PGALL,YTIME)) - i04FIT(allCy,PGALL,YTIME))
      -
      sqrt(sqr((V04CostCapTech(allCy,PGALL,YTIME) + V04CostVarTech(allCy,PGALL,YTIME)) -
      (2 * (V04CostCapTech(allCy,PGALL,YTIME) + V04CostVarTech(allCy,PGALL,YTIME)) - i04FIT(allCy,PGALL,YTIME))))
    ) / 2
*' Offshore wind generation-cost subsidy (costSubWindOff in main.gms) from 2026 to 2030, the renewables target year
*' (ord(YTIME) 17 to 21): the state pays this fraction of the full
*' cost (capital, fixed O&M and variable) of offshore wind, like a contract for difference. It lowers the cost that drives
*' investment and the scrapping of other plants, not the electricity price paid by consumers.
    * (1 - %costSubWindOff%$(sameas(PGALL,"PGAWNO") and ord(YTIME) >= 17 and ord(YTIME) <= 21));

*' The equation computes the endogenous scrapping index for power generation plants  during the specified year .
*' The index is calculated as the variable cost of technology excluding power plants flagged as not subject to scrapping 
*' divided by the sum of this variable cost and a scaled value based on the scale parameter for endogenous scrapping . The scale
*' parameter is applied to the sum of full costs and raised to the power of -2. The resulting index is used to determine the endogenous scrapping of power plants.
Q04IndxEndogScrap(allCy,PGALL,YTIME)$(TIME(YTIME) $(not PGSCRN(PGALL)) $runCy(allCy))..
    V04IndxEndogScrap(allCy,PGALL,YTIME)
        =E=
    V04CostVarTech(allCy,PGALL,YTIME-1)**(-2) /
    (
      V04CostVarTech(allCy,PGALL,YTIME-1)**(-2) +
      i04ScaleEndogScrap(allCy,PGALL,YTIME) *
      sum(PGALL2$(not sameas(PGALL,PGALL2)),
        (
          i04AvailRate(allCy,PGALL2,YTIME) / i04AvailRate(allCy,PGALL,YTIME) * 
          V04CostHourProdInvDec(allCy,PGALL2,YTIME-1) 
        ) ** (-2)
        !!+
        !!(1-i04AvailRate(allCy,PGALL2,YTIME) / i04AvailRate(allCy,PGALL,YTIME)) *
        !!V04CostVarTech(allCy,PGALL2,YTIME)
      )
    );

*' The equation calculates the total electricity generation capacity excluding Combined Heat and Power plants for a specified year .
*' It is derived by subtracting the sum of the capacities of CHP plants multiplied by a factor of 0.85 (assuming an efficiency of 85%) from the
*' total electricity generation capacity . This provides the total electricity generation capacity without considering the contribution of CHP plants.
Q04CapElecNonCHP(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04CapElecNonCHP(allCy,YTIME)
        =E=
    (
      !!VmCapElecTotEst(allCy,YTIME) -
      V04DemElecTot(allCy,YTIME) - 
      SUM(TCHP,V04ProdElecEstCHP(allCy,TCHP,YTIME)) 
    ) / smGwToTwhPerYear(YTIME);      

*' In essence, the equation evaluates the difference between the current and expected power generation capacity, accounting for various factors such as planned capacity,
*' decommissioning schedules, and endogenous scrapping. The square root term introduces a degree of tolerance in the calculation.
Q04GapGenCapPowerDiff(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04GapGenCapPowerDiff(allCy,YTIME)
        =E=
    (
      (
        V04CapElecNonCHP(allCy,YTIME) - V04CapElecNonCHP(allCy,YTIME-1) +
        sum(PGALL, 
          VmCapElec(allCy,PGALL,YTIME-1) * V04ScrpRate(allCy,PGALL,YTIME) -
          VmCapElec(allCy,PGALL,YTIME-1) * (1 - V04CCSRetroFit(allCy,PGALL,YTIME)) +
          (i04PlantDecomSched(allCy,PGALL,YTIME) - i04DecInvPlantSched(allCy,PGALL,YTIME)) * i04AvailRate(allCy,PGALL,YTIME)
        ) 
      ) +
      SQRT(SQR(
      (
        V04CapElecNonCHP(allCy,YTIME) - V04CapElecNonCHP(allCy,YTIME-1) +
        sum(PGALL,
          VmCapElec(allCy,PGALL,YTIME-1) * V04ScrpRate(allCy,PGALL,YTIME) -
          VmCapElec(allCy,PGALL,YTIME-1) * (1 - V04CCSRetroFit(allCy,PGALL,YTIME)) +
          (i04PlantDecomSched(allCy,PGALL,YTIME) - i04DecInvPlantSched(allCy,PGALL,YTIME)) * i04AvailRate(allCy,PGALL,YTIME)
        )
      ))
      ) 
    ) / 2 + 1e-6;

*' Calculates the share of all the unflexible RES penetration into the mixture, and specifically how much above a given threshold it is.
Q04ShareMixWndSol(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04ShareMixWndSol(allCy,YTIME)
        =E=
    sum(PGALL$PGRENSW(PGALL), VmCapElec(allCy,PGALL,YTIME)) /
    sum(PGALL, VmCapElec(allCy,PGALL,YTIME));
 
*' The equation calculates a temporary variable which is used to facilitate scaling in the Weibull equation. The scaling is influenced by three main factors:
*' Maturity Factor for Planned Available Capacity : This factor represents the material-specific influence on the planned available capacity for a power
*' plant. It accounts for the capacity planning aspect of the power generation technology.
*' Renewable Technologies Maturity Multiplier: This multiplier reflects the maturity level of renewable technologies. It adjusts the scaling based on how
*' mature and established the renewable technology is, with a higher maturity leading to a larger multiplier.
*' Hourly Production Costs : The summation involves the hourly production costs of the technology raised to the power of -6. This suggests that higher
*' production costs contribute less to the overall scaling, emphasizing the importance of cost efficiency in the scaling process.
*' The result is a combined measure that takes into account material factors, technology maturity, and cost efficiency in the context of the Weibull
*' equation, providing a comprehensive basis for scaling considerations.

*' The equation calculates the variable  representing the power plant share in new equipment for a specific power plant  in a given country 
*' and time period . The calculation depends on whether the power plant has carbon capture and storage technology .
*' For power plants without CCS , the share in new equipment is determined by the ratio of the value for the specific power plant to the
*' overall new investment decision for power plants . This ratio provides a proportionate share of new equipment for each power plant, considering factors such
*' as material-specific scaling and economic considerations.For power plants with CCS , the share is determined by summing the shares of corresponding power plants
*' without CCS. This allows for the allocation of shares in new equipment for CCS and non-CCS versions of the same power plant.
Q04SharePowPlaNewEq(allCy,PGALL,YTIME)$(TIME(YTIME)$runCy(allCy)) ..
    V04SharePowPlaNewEq(allCy,PGALL,YTIME)
        =E=
    i04MatFacPlaAvailCap(allCy,PGALL,YTIME) *
    !!V04ShareSatPG(allCy,PGALL,YTIME-1) *
    V04CostHourProdInvDec(allCy,PGALL,YTIME-1) ** (-2) /
    SUM(PGALL2,
      i04MatFacPlaAvailCap(allCy,PGALL2,YTIME) *
      !!V04ShareSatPG(allCy,PGALL2,YTIME-1) *
      V04CostHourProdInvDec(allCy,PGALL2,YTIME-1) ** (-2)
    );

*' This equation calculates the variable representing the electricity generation capacity for a specific power plant in a given country
*' and time period. The calculation takes into account various factors related to new investments, decommissioning, and technology-specific parameters.
*' The equation aims to model the evolution of electricity generation capacity over time, considering new investments, decommissioning, and technology-specific parameters.
Q04CapElec(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCapElec(allCy,PGALL,YTIME)
          =E=
    VmCapElec(allCy,PGALL,YTIME-1) * (1 - V04ScrpRate(allCy,PGALL,YTIME)) +
    V04NewCapElec(allCy,PGALL,YTIME) -
    i04PlantDecomSched(allCy,PGALL,YTIME) * i04AvailRate(allCy,PGALL,YTIME);

Q04CapElecNominal(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04CapElecNominal(allCy,PGALL,YTIME)
        =E=
    VmCapElec(allCy,PGALL,YTIME) / i04AvailRate(allCy,PGALL,YTIME);
         
Q04NewCapElec(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04NewCapElec(allCy,PGALL,YTIME)
        =E=
    V04SharePowPlaNewEq(allCy,PGALL,YTIME) * V04GapGenCapPowerDiff(allCy,YTIME) +
    i04DecInvPlantSched(allCy,PGALL,YTIME) * i04AvailRate(allCy,PGALL,YTIME) +
    SUM(PGALL2$CCS_NOCCS(PGALL,PGALL2),
      (1 - V04CCSRetroFit(allCy,PGALL2,YTIME)) * VmCapElec(allCy,PGALL2,YTIME-1)
    );

*' This equation calculates the variable representing the newly added electricity generation capacity for a specific renewable power plant 
*' in a given country and time period. The calculation involves subtracting the planned electricity generation capacity in the current time period
*' from the planned capacity in the previous time period. The purpose of this equation is to quantify the increase in electricity generation capacity for renewable
*' power plants on a yearly basis.
Q04NetNewCapElec(allCy,PGALL,YTIME)$(PGREN(PGALL)$TIME(YTIME)$runCy(allCy))..
    V04NetNewCapElec(allCy,PGALL,YTIME) 
        =E=
    VmCapElec(allCy,PGALL,YTIME) - VmCapElec(allCy,PGALL,YTIME-1);                       

*' This equation calculates the electricity production from power generation plants for a specific country ,
*' power generation plant type , and time period . The electricity production is determined based on the overall electricity
*' demand, the required electricity production, and the capacity of the power generation plants.The equation calculates the electricity production
*' from power generation plants based on the proportion of electricity demand that needs to be met by power generation plants, considering their
*' capacity and the scaling factor for dispatching.
Q04ProdElec(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmProdElec(allCy,PGALL,YTIME)
        =E=
    V04CapElecNonCHP(allCy,YTIME) /
    sum(PGALL2, VmCapElec(allCy,PGALL2,YTIME)) * 
    VmCapElec(allCy,PGALL,YTIME) * smGwToTwhPerYear(YTIME);
    !!i04util(allCy,PGALL,YTIME) *
    !!VmCapElec(allCy,PGALL,YTIME) * smGwToTwhPerYear(YTIME);

*' Share of all technologies in the electricity mixture.
Q04ShareTechPG(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04ShareTechPG(allCy,PGALL,YTIME)
        =E=
    VmCapElec(allCy,PGALL,YTIME) /
    sum(PGALL2, VmCapElec(allCy,PGALL2,YTIME));

*'Sigmoid function used as a saturation mechanism for electricity mixture penetration of RES technologies.
Q04ShareSatPG(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy))$(PGREN(PGALL)))..
    V04ShareSatPG(allCy,PGALL,YTIME)
        =E=
    2 / (1+exp(9*V04ShareTechPG(allCy,PGALL,YTIME)));

*' This equation computes the long-term average power generation cost. It involves summing the long-term average power generation costs for different power generation
*' plants and energy forms, considering the specific characteristics and costs associated with each. The result is the average power generation cost per unit of
*' electricity consumed in the given time period.
Q04CostPowGenAvgLng(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCostPowGenAvgLng(allCy,YTIME)
        =E=
    SUM(PGALL,(VmProdElec(allCy,PGALL,YTIME) + 1e-6) *
        (
            (V04CostCapTech(allCy,PGALL,YTIME) + V04CostVarTech(allCy,PGALL,YTIME)) + i04FIT(allCy,PGALL,YTIME)
            +
            sqrt(sqr((V04CostCapTech(allCy,PGALL,YTIME) + V04CostVarTech(allCy,PGALL,YTIME)) - i04FIT(allCy,PGALL,YTIME)))
        ) / 2
    ) / 
    SUM(PGALL,VmProdElec(allCy,PGALL,YTIME) + 1e-6); 

*' This equation estimates the factor increasing the CAPEX of new RES (unflexible) capacity installation due to simultaneous need for grind upgrade and storage, 
*' for each region (country) and year. This factor depends on the existing RES (unflexible) penetration in the electriciy mixture.
Q04CapexRESRate(allCy,PGALL,YTIME)$(TIME(YTIME) and runCy(allCy))..
    V04CapexRESRate(allCy,PGALL,YTIME)
        =E=
    1 + (V04ShareMixWndSol(allCy,YTIME-1)$PGRENSW(PGALL)) ** S04CapexBessRate;

Q04CO2CaptRate(allCy,PGALL,YTIME)$(TIME(YTIME) $(runCy(allCy)))..
    V04CO2CaptRate(allCy,PGALL,YTIME)
        =E=
    imCO2CaptRate(PGALL) /
    (1 + 
      EXP(20 * (
        ([VmCstCO2SeqCsts(allCy,YTIME) /
        (sum(NAP$NAPtoALLSBS(NAP,"PG"),VmCarVal(allCy,NAP,YTIME)) + %cdrPayBECCS%$(sameas(PGALL,"ATHBMSCCS") and ord(YTIME) >= 17 and ord(YTIME) <= 41) + 1)] + 2 -
        [SQRT(SQR([VmCstCO2SeqCsts(allCy,YTIME) /
        (sum(NAP$NAPtoALLSBS(NAP,"PG"),VmCarVal(allCy,NAP,YTIME)) + %cdrPayBECCS%$(sameas(PGALL,"ATHBMSCCS") and ord(YTIME) >= 17 and ord(YTIME) <= 41) + 1)] - 2))])/2
        -1.1)
      )
    );

Q04CCSRetroFit(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy))$(NOCCS(PGALL)))..
    V04CCSRetroFit(allCy,PGALL,YTIME)
        =E=
    V04CostVarTech(allCy,PGALL,YTIME-1)** (-2) /
    (
      V04CostVarTech(allCy,PGALL,YTIME-1)** (-2) +
      0.002 *
      SUM(PGALL2$CCS_NOCCS(PGALL2,PGALL),
        (
          V04CostCapTech(allCy,PGALL2,YTIME-1) +
          !! - i04AvailRate(allCy,PGALL,YTIME) / i04AvailRate(allCy,PGALL2,YTIME) *
          !!V04CostCapTech(allCy,PGALL,YTIME-1) +
          V04CostVarTech(allCy,PGALL2,YTIME-1)
        ) ** (-2)
      )
    );

*' The equation calculates the scrapping rate of each plant type: the share of last year's capacity that is not kept, because it reached
*' the end of its lifetime, was scrapped endogenously for cost reasons, or was retrofitted with CCS.
*' With the coal phase-out switch on (coalPhaseOut in main.gms), unabated coal plants also retire 1/(T - year + 1) of what is left each
*' year, where T is the phase-out year: 2030 (ord(YTIME) = 21 for the 2010 start) in regions made up only of EU or OECD members
*' (EU28, USA, JPN, CAZ) and 2040 (ord(YTIME) = 31) elsewhere, including mixed regions. This takes the remaining fleet down
*' linearly to zero in year T and keeps it there. Retrofits to CCS are still possible until then.
Q04ScrpRate(allCy,PGALL,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V04ScrpRate(allCy,PGALL,YTIME)
        =E=
    1 - (1 - 1 / i04TechLftPlaType(allCy,PGALL)) *
    V04IndxEndogScrap(allCy,PGALL,YTIME) *
    V04CCSRetroFit(allCy,PGALL,YTIME)
$ifThen.coalPhaseOut %coalPhaseOut% == on
    * (1 - (1 / max(1, 31 - 10$(EU28(allCy) or sameas(allCy,"USA") or sameas(allCy,"JPN") or sameas(allCy,"CAZ")) - ord(YTIME) + 1))
           $((sameas(PGALL,"ATHCOAL") or sameas(PGALL,"ATHLGN")) and ord(YTIME) >= 17))
$endIf.coalPhaseOut
*' Extra retirement of unabated fossil plants (scrapFossilPower in main.gms, fraction of the fleet per year) from 2026
    * (1 - %scrapFossilPower%$((sameas(PGALL,"ATHCOAL") or sameas(PGALL,"ATHLGN") or sameas(PGALL,"ATHGAS") or sameas(PGALL,"ATHOIL")) and ord(YTIME) >= 17))
    ;


$ontext
*' The equation computes the electricity production cost per Combined Heat and Power plant for a specific demand sector within a given subsector.
*' The cost is determined based on various factors, including the discount rate, technical lifetime of CHP plants, capital cost (EUR/kW), fixed O&M cost (EUR/kW), availability rate,
*' variable cost(EUR/MWh), and fuel-related costs. The equation provides a comprehensive assessment of the overall expenses associated with electricity production from CHP
*' plants, considering both the fixed and variable components, as well as factors such as carbon prices and CO2 emission factors.
*' The resulting variable represents the electricity production cost per CHP plant and demand sector, expressed in Euro per kilowatt-hour (Euro/KWh).
Q09CostElecProdCHP(allCy,DSBS,TCHP,YTIME)$(TIME(YTIME) $INDDOM(DSBS) $runCy(allCy))..
    V09CostElecProdCHP(allCy,DSBS,TCHP,YTIME)
        =E=
    ( 
      imDisc(allCy,"PG",YTIME) * 
      exp(imDisc(allCy,"PG",YTIME) * i02LifChpPla(allCy,DSBS,TCHP)) /
      (exp(imDisc(allCy,"PG",YTIME) * i02LifChpPla(allCy,DSBS,TCHP)) -1) *
      i02InvCostChp(allCy,DSBS,TCHP,YTIME) * imCGI(allCy,YTIME) + 
      i02FixOMCostPerChp(allCy,DSBS,TCHP,YTIME)
    ) /
    (i02AvailRateChp(allCy,DSBS,TCHP) * (smGwToTwhPerYear(YTIME)) * 1000) +
    i02VarCostChp(allCy,DSBS,TCHP,YTIME) / 1000


!! FIXME
    sum(PGEF$CHPtoEF(TCHP,PGEF),
      (
        VmPriceFuelSubsecCarVal(allCy,"PG",PGEF,YTIME) +
        1e-3 * imCo2EmiFac(allCy,"PG",PGEF,YTIME) *
        sum(NAP$NAPtoALLSBS(NAP,"PG"),VmCarVal(allCy,NAP,YTIME))
      ) * smTWhToMtoe /
      (i02BoiEffChp(allCy,CHP,YTIME) * (VmPriceElecInd(allCy,CHP,YTIME)) + 1e-4)
    )  

;
*' The equation calculates the average electricity production cost per Combined Heat and Power plant .
*' It involves a summation over demand subsectors . The average electricity production cost is determined by considering the electricity
*' production cost per CHP plant for each demand subsector. The result is expressed in Euro per kilowatt-hour (Euro/KWh).
Q09CostElcAvgProdCHP(allCy,TCHP,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCostElcAvgProdCHP(allCy,TCHP,YTIME)
      =E=
    (
      sum(INDDOM, 
        VmConsFuel(allCy,INDDOM,"STE",YTIME-1) /
        SUM(INDDOM2,VmConsFuel(allCy,INDDOM2,"STE",YTIME-1)) *
        V02CostElecProdCHP(allCy,INDDOM,TCHP,YTIME)
      )
    )$SUM(INDDOM2,VmConsFuel.L(allCy,INDDOM2,"STE",YTIME-1))+0$(NOT SUM(INDDOM2,VmConsFuel.L(allCy,INDDOM2,"STE",YTIME-1)));
$offtext