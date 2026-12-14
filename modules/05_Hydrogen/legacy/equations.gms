*' @title Equations of OPEN-PROMs Hydrogen
*' @code

*' This equation calculates the total hydrogen demand in the system. It takes into account the overall need for hydrogen
*' across sectors like transportation, industry, and power generation, adjusted for any transportation losses or distribution inefficiencies.
Q05DemTotH2(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmDemTotH2(allCy,YTIME)
      =E=
    V03ConsGrssInl(allCy,"H2F",YTIME) - VmImpNetEneBrnch(allCy,"H2F",YTIME);

*' This equation defines the amount of hydrogen production capacity that is scrapped due to the expiration of the useful life of plants.
*' It considers the remaining lifetime of hydrogen production facilities and the impact of past production gaps.
Q05ScrapLftH2Prod(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05ScrapLftH2Prod(allCy,H2TECH,YTIME)
      =E=
    (1/i05ProdLftH2(H2TECH,YTIME))$(ord(YTIME)>14+i05ProdLftH2(H2TECH,YTIME));

*' This equation models the premature replacement of hydrogen production capacity. It adjusts for the need to replace aging
*' or inefficient hydrogen production technologies before their expected end of life based on economic factors such as cost,
*' technological progress, and demand shifts.
Q05PremRepH2Prod(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy))$H2TECHPM(H2TECH))..
    V05PremRepH2Prod(allCy,H2TECH,YTIME)
        =E=
    V05CostVarProdH2Tech(allCy,H2TECH,YTIME-1)**(-i05WBLGammaH2Prod(allCy,YTIME)) /
    (
      0.03 * iWBLPremRepH2Prod(allCy,H2TECH,YTIME) *
      (
        sum(H2TECH2$(not sameas(H2TECH,H2TECH2)),
          V05CostProdH2Tech(allCy,H2TECH2,YTIME-1) ** (-i05WBLGammaH2Prod(allCy,YTIME))
          !!V05GapShareH2Tech1(allCy,H2TECH2,YTIME)*
          !!(1/i05AvailH2Prod(allCy,H2TECH,YTIME)*
          !!V05CostProdH2Tech(allCy,H2TECH2,YTIME) +
          !!(1-1/i05AvailH2Prod(allCy,H2TECH,YTIME)) * V05CostVarProdH2Tech(allCy,H2TECH2,YTIME))
        )
      ) +
      V05CostVarProdH2Tech(allCy,H2TECH,YTIME-1)**(-i05WBLGammaH2Prod(allCy,YTIME))
    );

*' This equation calculates the total hydrogen production capacity that is scrapped as part of the premature replacement
*' and normal plant life cycle. It links the scrapped capacity to the overall age distribution and retirement schedule of
*' hydrogen production technologies.
Q05CapScrapH2ProdTech(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05CapScrapH2ProdTech(allCy,H2TECH,YTIME)
      =E=
    1 - (1-V05ScrapLftH2Prod(allCy,H2TECH,YTIME)) *
    V05PremRepH2Prod(allCy,H2TECH,YTIME);

*' The hydrogen demand gap equation defines the difference between the total hydrogen demand (calculated in Q05DemTotH2) and
*' the actual hydrogen production capacity. It ensures that the gap value is non-negative, preventing overproduction or underproduction of hydrogen.
Q05DemGapH2(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05DemGapH2(allCy,YTIME)
      =E=
    ( 
      VmDemTotH2(allCy,YTIME) -
      sum(H2TECH,
        (1-V05CapScrapH2ProdTech(allCy,H2TECH,YTIME)) *
        VmCapH2(allCy,H2TECH,YTIME-1) *
        i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe
      ) +
      SQRT(SQR(
        VmDemTotH2(allCy,YTIME) -
        sum(H2TECH,
          (1-V05CapScrapH2ProdTech(allCy,H2TECH,YTIME)) *
          VmCapH2(allCy,H2TECH,YTIME-1) *
          i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe
        )
      )) 
    ) / 2 + 1e-6;

*' This equation calculates the production costs of hydrogen, including both fixed costs (e.g., capital investment) 
*' and variable costs (e.g., operational expenses). The costs are typically differentiated by hydrogen production 
*' technologies such as electrolysis, steam methane reforming (SMR), or coal gasification.
*' The dedicated solar (wes) and offshore wind (wew) plants pay the full, unsubsidised capex: the power-sector capex
*' subsidies (capexSubSolar, capexSubWindOff in main.gms) lower V04CapexFixCostPG from 2026 to 2030 (ord(YTIME) 17 to 21),
*' so in those years their capex part (V04CapexFixCostPG minus fixed O&M) is scaled back up by 1/(1 - subsidy) here.
Q05CostProdH2Tech(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05CostProdH2Tech(allCy,H2TECH,YTIME)
        =E=
    (
      imDisc(allCy,"H2P",YTIME) * 
      exp(imDisc(allCy,"H2P",YTIME) * i05ProdLftH2(H2TECH,YTIME)) /
      (exp(imDisc(allCy,"H2P",YTIME) * i05ProdLftH2(H2TECH,YTIME))-1) * 
      (
        i05CostCapH2Prod(allCy,H2TECH,YTIME) +
        i05CostFOMH2Prod(allCy,H2TECH,YTIME)
      ) +
      (V04CapexFixCostPG(allCy,"PGSOL",YTIME) + ((V04CapexFixCostPG(allCy,"PGSOL",YTIME) - i04FixOandMCost(allCy,"PGSOL",YTIME)) * %capexSubSolar% / (1 - %capexSubSolar%))$(ord(YTIME) >= 17 and ord(YTIME) <= 21))$sameas(H2TECH,"wes") + 
      (V04CapexFixCostPG(allCy,"PGAWNO",YTIME) + ((V04CapexFixCostPG(allCy,"PGAWNO",YTIME) - i04FixOandMCost(allCy,"PGAWNO",YTIME)) * %capexSubWindOff% / (1 - %capexSubWindOff%))$(ord(YTIME) >= 17 and ord(YTIME) <= 21))$sameas(H2TECH,"wew")
    ) / 
    (i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe) +
    V05CostVarProdH2Tech(allCy,H2TECH,YTIME)
$ifThenE.h2ProdCredit (%h2ProdCredit%>0)or(%h2ProdCreditLowCarbon%>0)
*' Hydrogen production credit from 2026 to 2050, the hydrogen target year (ord(YTIME) 17 to 41; main.gms, US$2015/kg H2; 348.9 kg H2 per toe at 120 MJ/kg LHV):
*' h2ProdCredit for green hydrogen (electrolysis with solar or wind, H2TECHREN: wes, wew) and h2ProdCreditLowCarbon for
*' gas and coal with CCS and biomass gasification with or without CCS (H2CCS: gss, cgs, bgfls; and bgfl). Grid
*' electrolysis (weg) and unabated gas and coal (gsr, cgf) get none. The credit c is capped smoothly at 80% of the
*' production cost: min(c, 0.8*cost) = (c + 0.8*cost - |c - 0.8*cost|) / 2. The cost stays positive, as the cost shares need.
    - (
        (%h2ProdCredit%$H2TECHREN(H2TECH) + %h2ProdCreditLowCarbon%$(H2CCS(H2TECH) or sameas(H2TECH,"bgfl"))) * 348.9 +
        0.8 * (
          (
            imDisc(allCy,"H2P",YTIME) * exp(imDisc(allCy,"H2P",YTIME) * i05ProdLftH2(H2TECH,YTIME)) /
            (exp(imDisc(allCy,"H2P",YTIME) * i05ProdLftH2(H2TECH,YTIME))-1) *
            (i05CostCapH2Prod(allCy,H2TECH,YTIME) + i05CostFOMH2Prod(allCy,H2TECH,YTIME)) +
            (V04CapexFixCostPG(allCy,"PGSOL",YTIME) + ((V04CapexFixCostPG(allCy,"PGSOL",YTIME) - i04FixOandMCost(allCy,"PGSOL",YTIME)) * %capexSubSolar% / (1 - %capexSubSolar%))$(ord(YTIME) >= 17 and ord(YTIME) <= 21))$sameas(H2TECH,"wes") +
            (V04CapexFixCostPG(allCy,"PGAWNO",YTIME) + ((V04CapexFixCostPG(allCy,"PGAWNO",YTIME) - i04FixOandMCost(allCy,"PGAWNO",YTIME)) * %capexSubWindOff% / (1 - %capexSubWindOff%))$(ord(YTIME) >= 17 and ord(YTIME) <= 21))$sameas(H2TECH,"wew")
          ) / (i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe) +
          V05CostVarProdH2Tech(allCy,H2TECH,YTIME)
        ) -
        sqrt(sqr(
          (%h2ProdCredit%$H2TECHREN(H2TECH) + %h2ProdCreditLowCarbon%$(H2CCS(H2TECH) or sameas(H2TECH,"bgfl"))) * 348.9 -
          0.8 * (
            (
              imDisc(allCy,"H2P",YTIME) * exp(imDisc(allCy,"H2P",YTIME) * i05ProdLftH2(H2TECH,YTIME)) /
              (exp(imDisc(allCy,"H2P",YTIME) * i05ProdLftH2(H2TECH,YTIME))-1) *
              (i05CostCapH2Prod(allCy,H2TECH,YTIME) + i05CostFOMH2Prod(allCy,H2TECH,YTIME)) +
              (V04CapexFixCostPG(allCy,"PGSOL",YTIME) + ((V04CapexFixCostPG(allCy,"PGSOL",YTIME) - i04FixOandMCost(allCy,"PGSOL",YTIME)) * %capexSubSolar% / (1 - %capexSubSolar%))$(ord(YTIME) >= 17 and ord(YTIME) <= 21))$sameas(H2TECH,"wes") +
              (V04CapexFixCostPG(allCy,"PGAWNO",YTIME) + ((V04CapexFixCostPG(allCy,"PGAWNO",YTIME) - i04FixOandMCost(allCy,"PGAWNO",YTIME)) * %capexSubWindOff% / (1 - %capexSubWindOff%))$(ord(YTIME) >= 17 and ord(YTIME) <= 21))$sameas(H2TECH,"wew")
            ) / (i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe) +
            V05CostVarProdH2Tech(allCy,H2TECH,YTIME)
          )
        ))
      )$((H2TECHREN(H2TECH) or H2CCS(H2TECH) or sameas(H2TECH,"bgfl")) and ord(YTIME) >= 17 and ord(YTIME) <= 41) / 2
$endIf.h2ProdCredit
    ;

*' This equation models the variable costs associated with hydrogen production, factoring in fuel prices (e.g., electricity or natural gas),
*' CO₂ emission costs, and the efficiency of the production technology. This helps to understand the fluctuating costs based on market conditions.
Q05CostVarProdH2Tech(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05CostVarProdH2Tech(allCy,H2TECH,YTIME)
        =E=
    (
      sum(EF$(H2TECHtoFEEDSTOCK(H2TECH,EF) or H2TECHtoENERGY(H2TECH,EF)),
        (
          VmPriceFuelSubsecCarVal(allCy,"H2P",EF,YTIME) * 1e3 +
          V05CaptRateH2(allCy,H2TECH,YTIME) * (imCo2EmiFac(allCy,"H2P",EF,YTIME) + 4.17$(sameas("BMSWAS", EF))) * VmCstCO2SeqCsts(allCy,YTIME) +
          (1-V05CaptRateH2(allCy,H2TECH,YTIME)) * imCo2EmiFac(allCy,"H2P",EF,YTIME) * sum(NAP$NAPtoALLSBS(NAP,"H2P"),VmCarVal(allCy,NAP,YTIME)) -
          V05CaptRateH2(allCy,H2TECH,YTIME) * (4.17$sameas("BMSWAS", EF)) * sum(NAP$NAPtoALLSBS(NAP,"H2P"), VmCarVal(allCy,NAP,YTIME))
        ) * (i05InputOverOutH2ProdFeed(allCy,H2TECH,EF,YTIME) + i05InputOverOutH2ProdEnergy(allCy,H2TECH,EF,YTIME))
      ) +
      i05CostVOMH2Prod(allCy,H2TECH,YTIME) +
      (i04VarCost("PGSOL",YTIME) / smTWhToMtoe)$sameas(H2TECH,"wes") +
      (i04VarCost("PGAWNO",YTIME) / smTWhToMtoe)$sameas(H2TECH,"wew") +

      SQRT(SQR(
        sum(EF$(H2TECHtoFEEDSTOCK(H2TECH,EF) or H2TECHtoENERGY(H2TECH,EF)),
          (
            VmPriceFuelSubsecCarVal(allCy,"H2P",EF,YTIME) * 1e3 +
            V05CaptRateH2(allCy,H2TECH,YTIME) * (imCo2EmiFac(allCy,"H2P",EF,YTIME) + 4.17$(sameas("BMSWAS", EF))) * VmCstCO2SeqCsts(allCy,YTIME) +
            (1-V05CaptRateH2(allCy,H2TECH,YTIME)) * imCo2EmiFac(allCy,"H2P",EF,YTIME) * sum(NAP$NAPtoALLSBS(NAP,"H2P"),VmCarVal(allCy,NAP,YTIME)) -
            V05CaptRateH2(allCy,H2TECH,YTIME) * (4.17$sameas("BMSWAS", EF)) * sum(NAP$NAPtoALLSBS(NAP,"H2P"), VmCarVal(allCy,NAP,YTIME))
          ) * (i05InputOverOutH2ProdFeed(allCy,H2TECH,EF,YTIME) + i05InputOverOutH2ProdEnergy(allCy,H2TECH,EF,YTIME))
        ) +
        i05CostVOMH2Prod(allCy,H2TECH,YTIME) +
        (i04VarCost("PGSOL",YTIME) / smTWhToMtoe)$sameas(H2TECH,"wes") +
        (i04VarCost("PGAWNO",YTIME) / smTWhToMtoe)$sameas(H2TECH,"wew")
      ))
    ) / 2 + 1e-3;

*' This equation further adjusts the market share of hydrogen technologies, particularly considering 
*' the relative competitiveness between CCS and non-CCS technologies. It helps to model the transition 
*' between different production technologies over time.
Q05GapShareH2Tech(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05GapShareH2Tech(allCy,H2TECH,YTIME)
        =E=
    i05MatFacH2(allCy,H2TECH,YTIME) *
    V05CostProdH2Tech(allCy,H2TECH,YTIME-1) ** (-2) /
    SUM(H2TECH2,
      i05MatFacH2(allCy,H2TECH2,YTIME) *
      V05CostProdH2Tech(allCy,H2TECH2,YTIME-1) ** (-2)
    );

*' This equation defines the actual hydrogen production levels, considering both scrapped capacity and the demand gap.
*' It allocates production from different technologies to meet the overall demand, adjusting for changes in capacity and technology availability.
Q05CapH2(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCapH2(allCy,H2TECH,YTIME)
        =E=
    (1-V05CapScrapH2ProdTech(allCy,H2TECH,YTIME)) * VmCapH2(allCy,H2TECH,YTIME-1) +
    V05GapShareH2Tech(allCy,H2TECH,YTIME) * V05DemGapH2(allCy,YTIME) / (i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe);

Q05UtilRate(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    V05UtilRate(allCy,H2TECH,YTIME)
        =E=
    VmDemTotH2(allCy,YTIME) /
    SUM(H2TECH2,
      VmCapH2(allCy,H2TECH2,YTIME) * 
      i05AvailH2Prod(allCy,H2TECH2,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe
    );

*' This equation defines the actual hydrogen production levels, considering both scrapped capacity and the demand gap.
*' It allocates production from different technologies to meet the overall demand, adjusting for changes in capacity and technology availability.
Q05ProdH2(allCy,H2TECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmProdH2(allCy,H2TECH,YTIME)
        =E=
    V05UtilRate(allCy,H2TECH,YTIME) * 
    VmCapH2(allCy,H2TECH,YTIME) * 
    i05AvailH2Prod(allCy,H2TECH,YTIME) * smGwToTwhPerYear(YTIME) * smTWhToMtoe;

*' This equation calculates the average cost of hydrogen production across all technologies in the system.
*' It accounts for varying costs of different technologies (e.g., electrolysis vs. SMR) to provide an overall assessment of hydrogen production cost.
Q05CostAvgProdH2(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
    VmCostAvgProdH2(allCy,YTIME)
        =E=
    sum(H2TECH, 
      (VmProdH2(allCy,H2TECH,YTIME) + 1e-6) *
      V05CostProdH2Tech(allCy,H2TECH,YTIME)
    ) /
    sum(H2TECH,VmProdH2(allCy,H2TECH,YTIME) + 1e-6);


$ontext
!!
!!                               B. Hydrogen Infrustructure
!!

*' This equation models the expansion of hydrogen infrastructure (e.g., pipelines, storage facilities)
*' needed to support growing demand. It takes into account the projected growth in hydrogen production 
*' and distribution, ensuring that infrastructure expansion aligns with demand forecasts.
Q05H2InfrArea(allCy,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05H2InfrArea(allCy,YTIME)
         =E=
          i05PolH2AreaMax(allCy)/(1 + exp( -i05H2Adopt(allCy,"B",YTIME)*( VmDemTotH2(allCy,YTIME)/(i05HabAreaCountry(allCy)/s05AreaStyle*0.275)- i05H2Adopt(allCy,"MID",YTIME))))

;

*' This equation represents the delivery or throughput capacity of hydrogen infrastructure technologies.
*' It calculates the total amount of hydrogen that can be delivered through the infrastructure, considering
*' factors such as efficiency and technological limits of the infrastructure components (e.g., pipelines, storage, etc.).
Q05DelivH2InfrTech(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
        V05DelivH2InfrTech(allCy,INFRTECH,YTIME)
         =E=
         (
         (    sum(SBS$(H2INFRSBS(INFRTECH,SBS) $SECTtoEF(SBS,"H2F")), VmDemSecH2(allCy,SBS, YTIME))/
            (i05EffH2Transp(allCy,INFRTECH,YTIME)*(1-i05ConsSelfH2Transp(allCy,INFRTECH,YTIME))) )$H2INFRDNODES(INFRTECH)  !! for final demand nodes

         +

         sum(INFRTECH2$H2NETWORK(INFRTECH,INFRTECH2), V05DelivH2InfrTech(allCy,INFRTECH2,YTIME)/(i05EffH2Transp(allCy,INFRTECH,YTIME)*(1-i05ConsSelfH2Transp(allCy,INFRTECH,YTIME))))$(not H2INFRDNODES(INFRTECH))

         )$i05PolH2AreaMax(allCy)
         +1e-7
;

*' This equation determines the required new investment in hydrogen infrastructure to meet the demand or capacity requirements.
*' It calculates the amount of investment needed to develop or upgrade the infrastructure technologies (like production, storage, and transport)
*' to support future hydrogen use or capacity expansion.
Q05InvNewReqH2Infra(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05InvNewReqH2Infra(allCy,INFRTECH,YTIME)
         =E=
         ( V05DelivH2InfrTech(allCy,INFRTECH,YTIME)-V05DelivH2InfrTech(allCy,INFRTECH,YTIME-1)
          + 0 + 
          SQRT( SQR(V05DelivH2InfrTech(allCy,INFRTECH,YTIME)-V05DelivH2InfrTech(allCy,INFRTECH,YTIME-1)+0) + SQR(1e-4) ) )/2
;

*' This equation focuses on the hydrogen transport capacity through pipelines. It calculates the amount of hydrogen that can be
*' transported through the hydrogen pipeline system, considering factors such as pipe size, pressure, flow rate, and distance.
Q05H2Pipe(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05H2Pipe(allCy,INFRTECH,YTIME)
         =E=
         (55*V05InvNewReqH2Infra(allCy,INFRTECH,YTIME)/(1e-3*s05DelivH2Turnpike))$sameas("TPIPA",INFRTECH)  !! turnpike pipeline km
         +
         (i05PipeH2Transp(INFRTECH,YTIME)*1e6*V05InvNewReqH2Infra(allCy,INFRTECH,YTIME))$(sameas("LPIPU",INFRTECH) or sameas("HPIPI",INFRTECH)) !!Low pressure urban pipelines km and industrial pipelines km
         +
         (s05LenH2StationConn*V05CostInvTechH2Infr(allCy,"SSGG",YTIME))$sameas("MPIPS",INFRTECH)   !! Pipelines connecting hydrogen service stations with the ring km
         +
         (sum(INFRTECH2$H2NETWORK(INFRTECH,INFRTECH2),V05CostInvTechH2Infr(allCy,INFRTECH2,YTIME)*i05KmFactH2Transp(allCy,INFRTECH2)))$(sameas("MPIPU",INFRTECH)  or sameas("HPIPU",INFRTECH)) !! Ring pipeline in km and high pressure pipelines km
         +
         (V05InvNewReqH2Infra(allCy,INFRTECH,YTIME)/s05SalesH2Station*1E3)$sameas("SSGG",INFRTECH)   !! Number of new service stations to be built to meet the demand
;

*' This equation calculates the cost of investment in hydrogen infrastructure technologies. It includes the costs associated with 
*' deploying new infrastructure, such as the capital expenses required for construction, material procurement, and installation of
*' technologies related to hydrogen production, storage, and distribution.
Q05CostInvTechH2Infr(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05CostInvTechH2Infr(allCy,INFRTECH,YTIME)
         =E=
         1e-6*(i05CostInvH2Transp(allCy,INFRTECH,YTIME)/V05H2InfrArea(allCy,YTIME)*V05CostInvTechH2Infr(allCy,INFRTECH,YTIME))$(sameas("TPIPA",INFRTECH))
         +
         1e-6*(i05CostInvH2Transp(allCy,INFRTECH,YTIME)/V05H2InfrArea(allCy,YTIME)*V05CostInvTechH2Infr(allCy,INFRTECH,YTIME))$(PIPES(INFRTECH) $(not sameas("TPIPA",INFRTECH)))
         +
         (i05CostInvH2Transp(allCy,INFRTECH,YTIME)*V05InvNewReqH2Infra(allCy,INFRTECH,YTIME))$(sameas("SSGG",INFRTECH)) !!Service stations investment cost
;

*' This equation represents the cost of the hydrogen infrastructure technologies themselves, possibly including both capital and operational costs.
*' It may consider costs for specific technologies used in hydrogen systems (e.g., electrolyzers, compressors, storage tanks, etc.) and their maintenance.
Q05CostTechH2Infr(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05CostTechH2Infr(allCy,INFRTECH,YTIME)
         =E=
         ((imDisc(allCy,"H2INFR",YTIME)*exp(imDisc(allCy,"H2INFR",YTIME)* i05TranspLftH2(INFRTECH,YTIME))/(exp(imDisc(allCy,"H2INFR",YTIME)* i05TranspLftH2(INFRTECH,YTIME))-1))
         *
         V05CostInvCummH2Transp(allCy,INFRTECH,YTIME)*(1+i05CostInvFOMH2(INFRTECH,YTIME)))/i05AvailRateH2Transp(INFRTECH,YTIME) + i05CostInvVOMH2(INFRTECH,YTIME)
         *
         (imDisc(allCy,"H2INFR",YTIME)*exp(imDisc(allCy,"H2INFR",YTIME)* i05TranspLftH2(INFRTECH,YTIME))/(exp(imDisc(allCy,"H2INFR",YTIME)* i05TranspLftH2(INFRTECH,YTIME))-1))*
         V05CostInvCummH2Transp(allCy,INFRTECH,YTIME)
         +
         (
            i05ConsSelfH2Transp(allCy,INFRTECH,YTIME)*V05InvNewReqH2Infra(allCy,INFRTECH,YTIME)*
            (VmCostAvgProdH2(allCy,YTIME-1)$sameas("HPIPU",INFRTECH)+
            VmPriceFuelSubsecCarVal(allCy,"OI","ELC",YTIME-1)*1e3)$sameas("SSGG",INFRTECH)
         )$(sameas("SSGG",INFRTECH) or sameas("HPIPU",INFRTECH))
         /V05InvNewReqH2Infra(allCy,INFRTECH,YTIME)
;

*' This equation calculates the cumulative costs of investments in hydrogen transportation infrastructure over time. 
*' It tracks the total cost accumulated as new transportation infrastructure (such as pipelines, compressors, and distribution networks) is installed to meet demand.
Q05CostInvCummH2Transp(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05CostInvCummH2Transp(allCy,INFRTECH,YTIME) 
         =E=
         sum(YYTIME$(an(YYTIME) $(ord(YYTIME)<=ord(YTIME))),

                 V05CostTechH2Infr(allCy,INFRTECH,YYTIME)*V05InvNewReqH2Infra(allCy,INFRTECH,YYTIME)*exp(0.04*(ord(YTIME)-ord(YYTIME)))
         )
         /
         sum(YYTIME$(an(YYTIME) $(ord(YYTIME)<=ord(YTIME))),V05InvNewReqH2Infra(allCy,INFRTECH,YYTIME))
;

*' This equation defines the tariff or price structure for using the hydrogen infrastructure. It calculates the cost or
*' fee associated with transporting hydrogen through the infrastructure, possibly taking into account the infrastructure’s
*' capacity, usage, or maintenance costs. This fee is typically levied per unit of hydrogen transported.
Q05TariffH2Infr(allCy,INFRTECH,YTIME)$(TIME(YTIME)$(runCy(allCy)))..
         V05TariffH2Infr(allCy,INFRTECH,YTIME)
         =E=
         i05CostAvgWeight(allCy,YTIME)* V05H2Pipe(allCy,INFRTECH,YTIME)
         +
         (1-i05CostAvgWeight(allCy,YTIME))*V05CostTechH2Infr(allCy,INFRTECH,YTIME)
;

*' This equation calculates the price of hydrogen based on infrastructure costs. It determines the price at which hydrogen
*' can be delivered to end-users, including both the production cost and the infrastructure-related costs (transport, storage, etc.).
Q05PriceH2Infr(allCy,SBS,YTIME)$(TIME(YTIME) $SECTTECH(SBS,"H2F") $(runCy(allCy)))..
         V05PriceH2Infr(allCy,SBS,YTIME)
         =E=
         sum(INFRTECH$H2INFRSBS(INFRTECH,SBS) , V05TariffH2Infr(allCy,INFRTECH,YTIME))
;

*' This equation calculates the total cost of hydrogen production, transportation, and distribution, integrating all the costs associated
*' with hydrogen infrastructure and technology. It includes costs for producing hydrogen, investing in infrastructure, maintaining the infrastructure,
*' and any operational costs related to hydrogen transportation and storage.
Q05CostTotH2(allCy,SBS,YTIME)$(TIME(YTIME) $SECTTECH(SBS,"H2F") $(runCy(allCy)))..
         V05CostTotH2(allCy,SBS,YTIME)
         =E=
         V05PriceH2Infr(allCy,SBS,YTIME)+VmCostAvgProdH2(allCy,YTIME)
;
$offtext

Q05CaptRateH2(allCy,H2TECH,YTIME)$(TIME(YTIME) $(runCy(allCy)))..
    V05CaptRateH2(allCy,H2TECH,YTIME)
        =E=
    i05CaptRateH2Prod(H2TECH) /
    (1 + 
      EXP(20 * (
        ([VmCstCO2SeqCsts(allCy,YTIME) /
        (sum(NAP$NAPtoALLSBS(NAP,"H2P"),VmCarVal(allCy,NAP,YTIME)) + 1)] + 2 -
        [SQRT(SQR([VmCstCO2SeqCsts(allCy,YTIME) /
        (sum(NAP$NAPtoALLSBS(NAP,"H2P"),VmCarVal(allCy,NAP,YTIME)) + 1)] - 2))])/2
        -1.1)
      )
    );
