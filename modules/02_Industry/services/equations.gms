*' @title Equations of OPEN-PROMs INDUSTRY  - DOMESTIC - NON ENERGY USES - BUNKERS VARIABLES
*' @code

*' GENERAL INFORMATION

*' Industrial and domestic energy demand is divided (TO DO)

*' Equation format: "typical useful energy demand equation"
*' The main explanatory variables (drivers) are activity indicators (economic activity) and corresponding energy costs.
*' The type of "demand" is computed based on its past value, the ratio of the current and past activity indicators (with the corresponding elasticity), 
*' and the ratio of lagged energy costs (with the corresponding elasticities). This type of equation captures both short term and long term reactions to energy costs. 

Q02Activity(allCy,INDDOM,IND_SERVS,YTIME)$(TIME(YTIME) and runCy(allCy) and INDDOMtoSERVS(INDDOM,IND_SERVS))..
  V02Activity(allCy,INDDOM,IND_SERVS,YTIME)
    =E=
  (1+i02CalibUsefulEnergy(allCy,INDDOM,YTIME)) *
  V02Activity(allCy,INDDOM,IND_SERVS,YTIME-1) * imActv(YTIME,allCy,INDDOM)$(not sameas("IS",INDDOM)) +
  (
    SUM(STEEL_SECTORS,V02Activity(allCy,INDDOM,STEEL_SECTORS,YTIME-1)) *
    (1 + i02ActIS(allCy,YTIME)) *
    SUM(MATERIALS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS), i02CalibSteelShares(allCy,IND_SERVS) * VmPriceMaterials(allCy,MATERIALS,YTIME-1) ** (-2)) /
    SUM((MATERIALS,IND_SERVS2)$(IND_SERVStoMATERIAL(IND_SERVS2,MATERIALS) and STEEL_SECTORS(IND_SERVS2)), i02CalibSteelShares(allCy,IND_SERVS2) * VmPriceMaterials(allCy,MATERIALS,YTIME-1) ** (-2))
  )$STEEL_SECTORS(IND_SERVS) +
  SUM((IND_SERVS2,MATERIALS,INDITECH)$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS),
    i02ratioMaterialCons(IND_SERVS2,INDITECH,MATERIALS) *
    V02Production(allCy,IND_SERVS2,INDITECH,YTIME)
  )$(sameas("PIGIRON",IND_SERVS) or sameas("SPNGIRN",IND_SERVS));

Q02EnergyService(allCy,INDDOM,IND_SERVS,YTIME)$(TIME(YTIME) and runCy(allCy) and INDDOMtoSERVS(INDDOM,IND_SERVS))..
  V02EnergyService(allCy,INDDOM,IND_SERVS,YTIME)
      =E=
  V02Activity(allCy,INDDOM,IND_SERVS,YTIME) -
  SUM(MATERIALS$IND_SERVStoMATERIAL(IND_SERVS,MATERIALS),
    V14NetTradeMaterials(allCy,MATERIALS,YTIME)
  ) + 1e-4;

Q02Capacity(allCy,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and runCy(allCy) and SERVStoTECH(IND_SERVS,INDITECH))..
  V02Capacity(allCy,IND_SERVS,INDITECH,YTIME)
      =E=
  SUM(INDDOM$INDDOMtoSERVS(INDDOM,IND_SERVS),
    V02Capacity(allCy,IND_SERVS,INDITECH,YTIME-1) * (1 - V02ScrpRate(allCy,IND_SERVS,INDITECH,YTIME)) +
    V02ShareTech(allCy,INDDOM,IND_SERVS,INDITECH,YTIME) * V02GapCapacity(allCy,INDDOM,IND_SERVS,YTIME) +
    SUM(INDITECH2$INDITECHtoCCS(INDITECH2,INDITECH),
      V02ScrpRateRetrofit(allCy,INDDOM,IND_SERVS,INDITECH2,YTIME) * 
      V02Capacity(allCy,IND_SERVS,INDITECH2,YTIME-1)
    )
  );

Q02Utilisation(allCy,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and runCy(allCy) and SERVStoTECH(IND_SERVS,INDITECH))..
  V02Utilisation(allCy,IND_SERVS,INDITECH,YTIME)
    =E=
  SUM(INDDOM$INDDOMtoSERVS(INDDOM,IND_SERVS),
    EXP(-V02CostVariable(allCy,INDDOM,IND_SERVS,INDITECH,YTIME-1) * V02ScaleDisp(allCy,IND_SERVS,YTIME))
  );

Q02ScaleDisp(allCy,IND_SERVS,YTIME)$(TIME(YTIME) and runCy(allCy))..
  SUM(INDDOM$INDDOMtoSERVS(INDDOM,IND_SERVS), V02EnergyService(allCy,INDDOM,IND_SERVS,YTIME)) !!
    =E=
  SUM(INDITECH$SERVStoTECH(IND_SERVS,INDITECH),
    V02Production(allCy,IND_SERVS,INDITECH,YTIME)
  );

Q02Production(allCy,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and runCy(allCy) and SERVStoTECH(IND_SERVS,INDITECH))..
  V02Production(allCy,IND_SERVS,INDITECH,YTIME)
      =E=
  V02Utilisation(allCy,IND_SERVS,INDITECH,YTIME) *
  V02Capacity(allCy,IND_SERVS,INDITECH,YTIME);
  
Q02GapCapacity(allCy,INDDOM,IND_SERVS,YTIME)$(TIME(YTIME)$runCy(allCy)$INDDOMtoSERVS(INDDOM,IND_SERVS))..
  V02GapCapacity(allCy,INDDOM,IND_SERVS,YTIME)
    =E=
  (
    V02EnergyService(allCy,INDDOM,IND_SERVS,YTIME) -
    SUM(INDITECH$SERVStoTECH(IND_SERVS,INDITECH),
      V02Utilisation(allCy,IND_SERVS,INDITECH,YTIME) * 
      V02Capacity(allCy,IND_SERVS,INDITECH,YTIME-1) *
      (1-V02ScrpRate(allCy,IND_SERVS,INDITECH,YTIME)) +
      SUM(INDITECH2$INDITECHtoCCS(INDITECH2,INDITECH),
        V02ScrpRateRetrofit(allCy,INDDOM,IND_SERVS,INDITECH2,YTIME) * 
        V02Capacity(allCy,IND_SERVS,INDITECH2,YTIME-1)
      ) *
      V02Utilisation(allCy,IND_SERVS,INDITECH,YTIME)
    ) +
    SQRT(SQR(
      V02EnergyService(allCy,INDDOM,IND_SERVS,YTIME) -
      SUM(INDITECH$SERVStoTECH(IND_SERVS,INDITECH),
        V02Utilisation(allCy,IND_SERVS,INDITECH,YTIME) *
        V02Capacity(allCy,IND_SERVS,INDITECH,YTIME-1) * 
        (1-V02ScrpRate(allCy,IND_SERVS,INDITECH,YTIME)) +
        SUM(INDITECH2$INDITECHtoCCS(INDITECH2,INDITECH),
          V02ScrpRateRetrofit(allCy,INDDOM,IND_SERVS,INDITECH2,YTIME) * 
          V02Capacity(allCy,IND_SERVS,INDITECH2,YTIME-1)
        ) *
        V02Utilisation(allCy,IND_SERVS,INDITECH,YTIME)
      )
    ))
  ) / 2 + 1e-6;

Q02CostCapital(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH) and runCy(allCy))..
  V02CostCapital(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)
      =E=
  ( 
    imCapCostTech(allCy,INDDOM,INDITECH,YTIME) * imCGI(allCy,YTIME) +
    imFixOMCostTech(allCy,INDDOM,INDITECH,YTIME)
  ) / imUsfEneConvSubTech(allCy,INDDOM,INDITECH,YTIME);

Q02CostVariable(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH) and runCy(allCy))..
  V02CostVariable(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)
      =E=
  SUM(EFS$INDITECHTOEF(INDITECH,EFS),
    (i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EFS,YTIME) + i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,"NGS",YTIME)$sameas("BGAS",EFS)) *
    (1$(not (sameas("NGS",EFS) or  sameas("BGAS",EFS))) + V02BlendNgas(allCy,EFS,YTIME)$(sameas("NGS",EFS) or  sameas("BGAS",EFS))) *
    (
      VmPriceFinal(allCy,INDDOM,EFS,YTIME) +
      imCO2CaptRateIndustry(allCy,INDITECH,YTIME) * VmCstCO2SeqCsts(allCy,YTIME) * 1e-3 * imCo2EmiFac(allCy,INDDOM,EFS,YTIME) +
      (1-imCO2CaptRateIndustry(allCy,INDITECH,YTIME)) * VmPriceCarbon(allCy,INDDOM,EFS,YTIME) * imCo2EmiFac(allCy,INDDOM,EFS,YTIME)
    )
  ) / imUsfEneConvSubTech(allCy,INDDOM,INDITECH,YTIME) +
  imVarCostTech(allCy,INDDOM,INDITECH,YTIME) +
  SUM(MATERIALS,
    i02ratioMaterialCons(IND_SERVS,INDITECH,MATERIALS) *
    VmPriceMaterials(allCy,MATERIALS,YTIME)
  ) + 1e-1;

Q02CostTotal(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH) and runCy(allCy))..
  V02CostTotal(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)
      =E=
  V02CostVariable(allCy,INDDOM,IND_SERVS,INDITECH,YTIME) + 
  V02CostCapital(allCy,INDDOM,IND_SERVS,INDITECH,YTIME);

Q02ScrpRate(allCy,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and runCy(allCy) and SERVStoTECH(IND_SERVS,INDITECH))..
    V02ScrpRate(allCy,IND_SERVS,INDITECH,YTIME)
        =E=
    SUM(INDDOM$INDDOMtoSERVS(INDDOM,IND_SERVS),
      1 - (1 - 1 / VmLft(allCy,INDDOM,INDITECH,YTIME)) *
      (1 - V02ScrpRatePrem(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)) *
      (1 - V02ScrpRateRetrofit(allCy,INDDOM,IND_SERVS,INDITECH,YTIME))
    );

Q02ShareTech(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME) and runCy(allCy) and INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH))..
    V02ShareTech(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)
      =E=
    imMatrFactor(allCy,INDDOM,INDITECH,YTIME) *
    V02CostTotal(allCy,INDDOM,IND_SERVS,INDITECH,YTIME-1) ** (-3) /
    SUM(INDITECH2$(INDDOMtoSERVS(INDDOM,IND_SERVS) and SERVStoTECH(IND_SERVS,INDITECH2)),
      imMatrFactor(allCy,INDDOM,INDITECH2,YTIME) *
      V02CostTotal(allCy,INDDOM,IND_SERVS,INDITECH2,YTIME-1) ** (-3)
    );

Q02ConsFuel(allCy,INDDOM,IND_SERVS,EF,YTIME)$(TIME(YTIME) and runCy(allCy))..
    V02ConsFuel(allCy,INDDOM,IND_SERVS,EF,YTIME)
        =E=
    SUM(INDITECH$SERVStoTECH(IND_SERVS,INDITECH),
      V02Production(allCy,IND_SERVS,INDITECH,YTIME) *
      (i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,EF,YTIME) + i02SFC(allCy,INDDOM,IND_SERVS,INDITECH,"NGS",YTIME)$sameas("BGAS",EF)) *
      (1$(not (sameas("NGS",EF) or  sameas("BGAS",EF))) + V02BlendNgas(allCy,EF,YTIME)$(sameas("NGS",EF) or  sameas("BGAS",EF)))
    );

Q02ScrpRatePrem(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)$(TIME(YTIME)$runCy(allCy)$INDDOMtoSERVS(INDDOM,IND_SERVS)$SERVStoTECH(IND_SERVS,INDITECH))..
    V02ScrpRatePrem(allCy,INDDOM,IND_SERVS,INDITECH,YTIME)
        =E=
    1 - V02CostVariable(allCy,INDDOM,IND_SERVS,INDITECH,YTIME-1) ** (-2) /
    (
      V02CostVariable(allCy,INDDOM,IND_SERVS,INDITECH,YTIME-1) ** (-2) +
      0.05 * i02ScaleEndogScrap(allCy,INDDOM,INDITECH,YTIME) *
      sum(INDITECH2$(not sameas(INDITECH2,INDITECH) and SERVStoTECH(IND_SERVS,INDITECH2) and INDDOMtoSERVS(INDDOM,IND_SERVS)),
        V02CostTotal(allCy,INDDOM,IND_SERVS,INDITECH2,YTIME-1) ** (-2)
      )
    );

Q02ScrpRateRetrofit(allCy,INDDOM,IND_SERVS,NOCCSITECH,YTIME)$(TIME(YTIME)$runCy(allCy)$INDDOMtoSERVS(INDDOM,IND_SERVS)$SERVStoTECH(IND_SERVS,NOCCSITECH))..
    V02ScrpRateRetrofit(allCy,INDDOM,IND_SERVS,NOCCSITECH,YTIME)
      =E=
    1 - V02CostVariable(allCy,INDDOM,IND_SERVS,NOCCSITECH,YTIME-1) ** (-2) /
    (
      V02CostVariable(allCy,INDDOM,IND_SERVS,NOCCSITECH,YTIME-1) ** (-2) +
      0.02 *
      SUM(CCSITECH$(INDITECHtoCCS(NOCCSITECH,CCSITECH) and SERVStoTECH(IND_SERVS,CCSITECH)),
        (V02CostTotal(allCy,INDDOM,IND_SERVS,CCSITECH,YTIME-1) - V02CostCapital(allCy,INDDOM,IND_SERVS,NOCCSITECH,YTIME-1)) ** (-2)
      )
    );
    
Q02ConsFuelNonEnergy(allCy,INDDOM,EF,YTIME)$(TIME(YTIME) and runCy(allCy))..
    V02ConsFuelNonEnergy(allCy,INDDOM,EF,YTIME)
        =E=
    i02NonEnergyFuelCons(allCy,INDDOM,EF,"%fBaseY%");

Q02BlendNgas(allCy,EF,YTIME)$(TIME(YTIME) and runCy(allCy) and (sameas("NGS",EF) or sameas("BGAS",EF)))..
    V02BlendNgas(allCy,EF,YTIME)
      =E=
    i02BlendNgas(allCy,EF,YTIME) * (VmPriceFinal(allCy,"IS",EF,YTIME) + SUM(EFS$sameas(EFS,EF),VmPriceCarbon(allCy,"IS",EFS,YTIME))) ** (-2) /
    (i02BlendNgas(allCy,"NGS",YTIME) * (VmPriceFinal(allCy,"IS","NGS",YTIME) + VmPriceCarbon(allCy,"IS","NGS",YTIME)) ** (-2) + i02BlendNgas(allCy,"BGAS",YTIME) * (VmPriceFinal(allCy,"IS","BGAS",YTIME) + VmPriceCarbon(allCy,"IS","BGAS",YTIME)) ** (-2));
