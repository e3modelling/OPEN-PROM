*' @title Main
*' 
*' @description This is the OPEN-PROM model, the open version of the world energy model PROMETHEUS of E3-Modelling.
*' @code
*' *** preliminaries 
*' 
*'==============================================================================*
*'                            OPEN-PROM NAMING CONVENTION                       *
*'==============================================================================*
*' * Below, you'll find the coding naming convention, a collection of conventions designed to streamline the development process and enhance code readability.
*' * Please uphold these standards as you code! The naming convention for objects in the code is established as follows:
*'--------------------------*
*'     CORE PRINCIPLES
*'--------------------------*
*' * [ prefix ][ object type (e.g. Capacity, Cost, Share, etc.) ][ more specific information, if needed ][ object scope, e.g. Transport, Electricity, etc. ][ more specific information, if needed ]
*' * Example:
*' * [ Q/V/i ][ Cost/Cap/Dem/Cons/Price/etc. ][ Total ][ Elec/Tr/Ind/Dom ][ etc. ]
*' * Q: Equation
*' * q: Equation whose main computed variable does not participate in more than one equation, thus has decreased impact on the model
*' * V: Variable, main variable computed by each equation
*' * v: Variable that does not participate in more than one equation, thus has decreased impact on the model
*' * i: Input, Inputs are datasets or constants that are exogenous to the model
*' ----------------------
*' 1. VARIABLE PREFIXES
*' ----------------------
*' The first two "fields" of an object (object = variable, equation, parameter, etc.) name encode its scope:
*'
*'   Vm : "Model-wide / Interdependent" Variable
*'        -> Used across multiple modules
*'
*'   Vxx : "Module-specific" Variable
*'        -> Used only within module 'xx', where 'xx' is a 2-digit identifier
*'
*'   V   : "Core-only" Variable
*'        -> Used only inside the core 
*'
*' Example:
*'   VmLft(allCy,DSBS,EF,YTIME)
*'     -> Lifetime of technologies, shared across modules
*'
*'   V01ActivGoodsTransp(allCy,TRANSE,YTIME)
*'     -> Activity variable exclusive to Module 01_Transport
*'
*'----------------------
*' 2. EQUATION PREFIXES
*'----------------------
*' All equations **must begin** with the exact 2-digit module code:
*'
*'   QxxEquationName(...)
*'        → Where 'xx' is the module number (e.g., 01, 02, 03, ...)
*'        → This ensures traceability of equations to their origin module
*'
*' Examples:
*'   Q01RateScrPc(allCy,YTIME)
*'     → Passenger car scrapping rate equation from 01_Transport
*'
*'-------------------------------------------------
*' 3. INPUT PREFIXES (PARAMETERS, TABLES, SCALARS)
*'-------------------------------------------------
*' Inputs follow the same logic:
*'
*'   im : "Model-wide / Interdependent" Input
*'        -> Declared in /core and used across modules
*'
*'   ixx : "Module-specific" Input
*'        -> Exclusive to module 'xx'
*'
*' Examples:
*'   imPriceFuelsInt(WEF,YTIME)
*'     -> Fuel import prices, shared across model
*'
*'   imImpExp(allCy,EFS,YTIME)
*'     -> imports of exporting countries, shared
*'
*'   i01PlugHybrFractOfMileage(ELSH_SET,YTIME)
*'     -> PHEV mileage split, only used in Transport module
*'
*'   i01Pop(YTIME,allCy)
*'     -> Population input for Transport module only
*'
*'------------------------------
*' 4. MODULE NAMING CONVENTION
*'------------------------------
*' Each module is numbered and named as follows:
*'
*'   01_Transport
*'   02_Industry
*'   03_RestOfEnergy
*'   04_PowerGeneration
*'   05_Hydrogen
*'   06_CO2
*'   07_Emissions
*'   08_Prices
*'   09_Heat
*'   11_Economy
*'   12_Agriculture
*'
*' Prefixes (V01, i01, etc.) map directly to these numbers.
*'----------------------------------------
*' 5. INTERDEPENDENT VARIABLE/INPUT USAGE
*'----------------------------------------
*' Only use Vm / im prefixes if:
*' - The variable/input is referenced or calculated across more than one module
*' - There is logical dependency between modules (e.g. shared emissions factors,
*'   activity drivers, prices, or capacity assumptions)
*'
*' Otherwise, keep the variable/input confined to its module with a Vxx / ixx prefix.
*' -------------------------------
*' 6. PRACTICAL NAMING EXAMPLES
*' -------------------------------
*' Interdependent Variable:
*'    VmCO2Emissions(allCy,SECT,YTIME)       ! CO2 output, calculated across sectors
*' Transport-specific Variable:
*'    V01NewRegCar(allCy,CARTECH,YTIME)      ! New registrations in transport
*' Core Input shared across modules:
*'    imGDP(allCy,YTIME)                     ! GDP used by multiple modules
*' Power Gen-only Input:
*'    i04PlantLifetime(PGALL)                ! Power plant lifetime for investment

*' * Cost: Cost
*' * Cap: Capacity
*' * Dem: Demand
*' * Pow: Power
*' * Prod: Production
*' * Cons: Consumption
*' * Gen: Generation
*' * Req: Required
*' * Price: Pri
*' * Fin: Final
*' * Ene: Energy
*' * Elec: Electricity
*' * Ren: Renewable
*' * Sec: Sector
*' * Contr: Contribution
*' * Curr: Current
*' * Pot: Potential
*' * Tr: Transport
*' * Ind: Industry
*' * Indx: Index
*' * Inv: Investment
*' * Dom: Domestic
*' * Dec: Decision
*' * Mat: Maturity
*' * Fac: Factor
*' * Mult: Multiplier
*' * Endog: Endogenous
*' * Exog: Exogenous
*' * Allow: Allowed
*' * Maxm: Maximum
*' * Mnm: Minimum
*' * Pc: Passenger Cars
*' * Cum: Cummulative
*' * Imp: Imports
*' * Exp: Exports
*' * Bsl: Base Load
*' * Tot: Total
*' * Tech: Technology
*' * Var: Variable
*' * Pol: Policy
*' * Chp: Combined Heat and Power plants
*' * Ccs: Carbon capture and storage
*' * Clim: Climate
*' * Est: Estimated
*' * Transf: Transformation
*' * Capt: Captured
*' * Seq: Sequestration
*' * NAP: National Allocation Plan
*' * Carb: Carbon
*' * Val: Value
*' * Subsec: Subsector
*' * Sub: Substitutable
*' * Avg: Average
*' * Consu: Consumers
*'==============================================================================*
*'                          END OF NAMING CONVENTION                            *
*'==============================================================================*
*' @stop The following code will be ignored by goxygen until the next identifier.
*' *** Generating an execution profile
option profile = 0;
*' *** Number of columns that are listed for each variable in the column listing
option limcol = 0;
*' *** Number of rows that are listed for each equation in the equation listing
option limrow = 0;
*' *** Save a GDX file after each solve, containing all computed variables (0 off, 1 on)
option savepoint = 0;
*' *** Print solution in .lst file (on/off)
option solprint = off;

*' *** "dollar" ($) commands section: define GAMS flags & code control & compilation-time options
*  *** onDollar activates printing of the $commands to .lst file
$onDollar
*' *** onEolCom: turn on end-of-line comments (starting with !!, i.e. the GAMS default)
$onEolCom
*' *** onEnd: turn on alternative flow control syntax (more readable loop, for, if etc.)
$onEnd
*' *** onEmpty allows declarations of empty parameters
$onEmpty
*' *** offOrder allows ord operator on dynamic sets
$offOrder

*' *** GAMS "flags" definitions
*'
*' Flags
$setGlobal ICT Lower !!Lower / Mean / Central / Upper
$setGlobal SSP SSP2 !!SSP1-5
*' *** Calibration
$setGlobal Calibration off !! MatCalibration/Calibration/off

*' *** softLinkMAgPIE: on = task 7 iterative soft-link with MAgPIE
$setglobal softLinkMAgPIE off  !! on or off

$setglobal OPENGEM off !! on or off

*' *** Land-use emulator: pre-fitted BMSWAS price and AFOLU-emission responses
*' *** standing in for a land-use model. One of:
*' ***   legacy  = no emulator (exogenous static price + external emission source)
*' ***   globiom = GLOBIOM-specific BMSWAS and AFOLU functions
*' ***   magpie  = MAgPIE-specific H12 price and effective-2G-biomass functions
$setglobal landUseEmulator magpie
*' *** emulatorCarbonPriceScenario: active carbon-price/policy row in the
*' *** selected emulator's coefficient tables
*' *** (used when landUseEmulator != legacy and softLinkMAgPIE == off)
*' *** Valid values are defined once by the selected source's scenario set.
$setglobal emulatorCarbonPriceScenario Npi_Default

*' *** Global annual primary BMSWAS reference quantity (EJ/yr), not a hard cap.
*' *** Module 08 fixes A = 3.2 kUS$2015/toe and computes tau(t) = A*(Q(t-1)/reference)^2.
*' *** The first solved year uses base-year production. Zero disables the tax.
$setglobal biomassReferenceEJ 150

*' *** Global cumulative geological-storage reference quantity (GtCO2), not a hard cap.
*' *** Module 06 defines the fixed tax scale A (US$2015/tCO2): tau(t) = A*(S(t-1)/reference)^2.
*' *** Energy CCS and DAC share this charge; TEW is excluded. Zero disables the tax.
$setglobal ccsStorageReferenceGtCO2 1445

*' *** Global Methane Pledge: on = CH4 MAC curves are unlocked step by step, from the cheapest
*' *** in the base year to the full curve in 2030 (the deepest cut the MAC data allow). CH4 abatement is solved from 2027.
*' *** N2O and F-gases keep the exogenous carbon price. off = CH4 sees the carbon price only.
$if not set methanePledge $setglobal methanePledge off

*' *** Coal phase-out (Powering Past Coal Alliance): on = no new unabated coal power plants (ATHCOAL, ATHLGN) from
*' *** 2026, and the existing unabated fleet retires linearly from 2026 to zero by 2030 in the EU and OECD regions
*' *** and by 2040 in all other regions. A region counts as EU/OECD only if all its countries are EU or OECD members
*' *** (EU28, USA, JPN, CAZ). Mixed regions (e.g. NEU, OAS, LAM, MEA) get 2040. Coal plants with CCS, including
*' *** retrofits, stay allowed. Coal CHP and coal heat-only (district heating) plants (module 09) follow the same schedule. off = no phase-out.
$if not set coalPhaseOut $setglobal coalPhaseOut off

*' *** H2 consumer price subsidy: fraction of the unsubsidised H2F price removed (in 2050 with the ramp, see h2SubsidyRamp)
*' *** and held after. Applies to every H2F consumer (module 08). Zero disables the subsidy.
$if not set h2PriceSubsidy $setglobal h2PriceSubsidy 0
*' *** h2SubsidyRamp: on = the H2 consumer price subsidy ramps linearly to its value in 2050; off = full value from 2026;
*' *** steps = five-year steps of one fifth each (2026-2030, 2031-2035, ...), full value from 2046.
$if not set h2SubsidyRamp $setglobal h2SubsidyRamp on
*' *** Clean H2 production credit: h2ProdCredit in US$2015 per kg H2 from 2026 for every production route except unabated gas
*' *** and coal (gsr, cgf), i.e. electrolysis, reforming/gasification with CCS and biomass gasification (module 05). It can
*' *** cover at most 80% of the production cost. Lower production costs pass through to the H2 consumer price. Zero disables it.
$if not set h2ProdCredit $setglobal h2ProdCredit 0

*' *** ACHIEVE policy levers. Every default switches the lever off.
*' *** Each lever can be set per run in config.json (scenario.gams_flags) or per row of a batch CSV
*' *** (column gams_flags.<lever>); the values below apply only when the flag is not given.
*' *** Climate policy costs (US$2015/tCO2, from 2026, on top of the carbon price; 0 = off):
*' *** costLightInd on fossil fuels in light industry (FD, EN, TX, OI; module 08),
*' *** costHeavyInd on uncaptured CO2 in heavy industry (IS, NF, CH, BM, PP, OE; module 02; CCS pays only on its uncaptured part),
*' *** costSteam on uncaptured CO2 from steam/heat production in CHP and heat-only plants (module 09; also in their capture decision).
$if not set costLightInd $setglobal costLightInd 0
$if not set costHeavyInd $setglobal costHeavyInd 0
$if not set costSteam $setglobal costSteam 0
*' *** Heat-pump capital cost subsidy in buildings (HOU, SE) from 2026, as a fraction of the capex (0.5 = 50%; 0 = off).
$if not set hpSubsidy $setglobal hpSubsidy 0
*' *** elecTechCostSubsidy: fraction of capital, fixed O&M and non-fuel variable technology costs subsidised for
*' ***   electric technologies (TELC, THEATPUMP) in industry and buildings from 2026; fuel and electricity prices are unchanged.
$if not set elecTechCostSubsidy $setglobal elecTechCostSubsidy 0

*' *** ACHIEVE tangible policy levers (subsidies, price support, regulation). Every default switches the lever off.
*' *** All levers start in 2026 (2025 stays identical to the no-policy run) and stay constant to the end of the horizon.
*' *** Transport (module 01 and 08):
*' *** evSubsidyPC: purchase subsidy for battery-electric and fuel-cell cars (TELC, TH2F), kUS$2015 per car. It is annualised
*' ***   with the car discount rate and lifetime (as in Q01CapCostAnnualized) and subtracted from the cost that drives car sales.
*' *** zevOpexSupport: running-cost support for electric and fuel-cell buses and trucks (PB, GU; TELC, TH2F), as a fraction of
*' ***   their fixed O&M + fuel cost (e.g. toll exemptions for zero-emission trucks).
*' *** transpPriceCut: cut in the electricity and hydrogen end-use prices in all transport modes, as a fraction of the price.
*' *** costTransp: climate policy cost on road fuels (PC, PB, GU), US$2015/tCO2, on top of the carbon price.
*' *** retireFossilTransportPC: extra annual retirement fraction for remaining fossil-fuelled passenger-car stock (PC)
*' ***   from 2026; applies to fuel-only combustion technologies, including non-plug-in hybrids, but excludes plug-in hybrids.
*' *** safMandate: SAF blending mandate, minimum biokerosene share of the aviation kerosene blend (PA, BAV) in 2050,
*' ***   rising linearly from 0 in 2025 (e.g. 0.55 = 55% in 2050, 13% in 2031).
$if not set evSubsidyPC $setglobal evSubsidyPC 0
$if not set zevOpexSupport $setglobal zevOpexSupport 0
$if not set transpPriceCut $setglobal transpPriceCut 0
$if not set costTransp $setglobal costTransp 0
$if not set retireFossilTransportPC $setglobal retireFossilTransportPC 0
$if not set safMandate $setglobal safMandate 0
*' *** Buildings (HOU, SE; modules 02 and 08):
*' *** costBldg: climate policy cost on heating fuels, US$2015/tCO2, on top of the carbon price.
*' *** elecPriceCutBldg: cut in the electricity end-use price, as a fraction of the price.
*' *** fossilBanBldg: year from which no new fossil heating equipment is installed (0 = off). Existing equipment retires as usual.
*' *** solGeoBanBldg: year from which no new solar or geothermal equipment is installed in HOU and SE (0 = off).
*' *** retireFossilBldg: phase-out of existing fossil heating equipment, as the extra fraction of the remaining fossil stock
*' ***   retired each year (e.g. 0.1 = 10% per year on top of normal retirement). Use with fossilBanBldg, so it is replaced cleanly.
$if not set costBldg $setglobal costBldg 0
$if not set elecPriceCutBldg $setglobal elecPriceCutBldg 0
$if not set fossilBanBldg $setglobal fossilBanBldg 0
$if not set solGeoBanBldg $setglobal solGeoBanBldg 0
$if not set retireFossilBldg $setglobal retireFossilBldg 0
*' *** Industry (all industrial subsectors unless stated; modules 02 and 08):
*' *** elecPriceCutInd: cut in the electricity end-use price, as a fraction of the price.
*' *** capexSubIndElec, capexSubIndH2, capexSubIndCCS: capital cost subsidy, as a fraction of the capex, for electric
*' ***   technologies (TELC, THEATPUMP), hydrogen (TH2F) and fossil technologies with CCS (TNGSCCS, THCLCCS).
*' *** fossilBanLightInd: year from which no new fossil equipment is installed in light industry (FD, EN, TX, OI; 0 = off).
*' *** retireFossilLightInd: phase-out of existing fossil equipment in light industry, as the extra fraction of the
*' ***   remaining fossil stock retired each year (e.g. 0.1 = 10% per year on top of normal retirement).
*' *** retireFossilHeavyInd: the same phase-out for unabated fossil equipment (not CCS) in heavy industry (IS, NF, CH, BM, PP, OE).
$if not set elecPriceCutInd $setglobal elecPriceCutInd 0
*' *** capexSubLightIndElec: the same electric-technology capex subsidy for light industry only (FD, EN, TX, OI).
$if not set capexSubIndElec $setglobal capexSubIndElec 0
$if not set capexSubLightIndElec $setglobal capexSubLightIndElec 0
$if not set capexSubIndH2 $setglobal capexSubIndH2 0
$if not set capexSubIndCCS $setglobal capexSubIndCCS 0
$if not set fossilBanLightInd $setglobal fossilBanLightInd 0
$if not set retireFossilLightInd $setglobal retireFossilLightInd 0
$if not set retireFossilHeavyInd $setglobal retireFossilHeavyInd 0
*' *** elecMandate: minimum share of electric technologies (TELC, THEATPUMP) in new equipment in every industrial and
*' ***   tertiary subsector (INDDOM), from 2026 through 2035 (e.g. 0.8 = at least 80% of new useful-energy equipment is electric). Where
*' ***   the cost-based share is already higher it is kept. Electric and non-electric technologies keep their relative
*' ***   cost-based shares within each group. With fossilBanBldg or fossilBanLightInd, banned fossil technologies get no
*' ***   share; solGeoBanBldg similarly excludes solar and geothermal in buildings.
$if not set elecMandate $setglobal elecMandate 0
*' *** Power generation (module 04):
*' *** capexSubSolar (PGSOL, PGCSP), capexSubWindOn (PGAWND), capexSubWindOff (PGAWNO), capexSubBECCS (ATHBMSCCS):
*' ***   capital cost subsidy, as a fraction of the capex.
*' *** cdrPayBECCS: carbon-removal payment for biogenic CO2 captured and stored by BECCS power plants (ATHBMSCCS),
*' ***   US$2015/tCO2, on top of the carbon price (e.g. a removal auction or a per-tonne storage credit).
*' *** costSubWindOff: offshore wind generation-cost subsidy, the fraction of its full cost (capital, fixed O&M, variable)
*' ***   paid by the state, like a contract for difference (e.g. 0.9 = 90%). It enters the investment decision only.
*' *** prodSubRES: production subsidy for solar and wind (PGSOL, PGCSP, PGAWND, PGAWNO), US$2015/MWh. It can cover at most
*' ***   80% of the capital cost per MWh.
*' *** scrapFossilPower: extra annual retirement of unabated fossil power plants (ATHCOAL, ATHLGN, ATHGAS, ATHOIL),
*' ***   as a fraction of the fleet per year (e.g. 0.02 = 2% per year on top of the normal retirement).
$if not set capexSubSolar $setglobal capexSubSolar 0
$if not set capexSubWindOn $setglobal capexSubWindOn 0
$if not set capexSubWindOff $setglobal capexSubWindOff 0
$if not set costSubWindOff $setglobal costSubWindOff 0
$if not set capexSubBECCS $setglobal capexSubBECCS 0
$if not set cdrPayBECCS $setglobal cdrPayBECCS 0
$if not set prodSubRES $setglobal prodSubRES 0
$if not set scrapFossilPower $setglobal scrapFossilPower 0
*' *** CO2 storage (module 06): ccsStorageSubsidy = fraction of the CO2 transport and storage cost paid by the state
*' *** (1 = storage free for every CCS user: industry, power, heat, H2, DAC). The storage tax is not subsidised.
$if not set ccsStorageSubsidy $setglobal ccsStorageSubsidy 0
*' *** Bioenergy (module 08): bioPriceCut = consumer subsidy on biofuels from 2026. Solid biomass (BMSWAS) in all demand
*' *** sectors: this fraction of the market price, while the sustainability tax (biomassReferenceEJ) is paid in full.
*' *** Liquid biofuels (BGSL, BGDO, BKRS, BGAS) in transport: a fixed amount per toe, this fraction of the base-year price,
*' *** so later price increases, including the tax, are paid in full. Power, heat and H2 production pay the full biomass
*' *** price (biomass power is supported by capexSubBECCS and cdrPayBECCS).
$if not set bioPriceCut $setglobal bioPriceCut 0

$if not "%methanePledge%" == "on" $if not "%methanePledge%" == "off" $abort "methanePledge must be on or off."
$if not "%coalPhaseOut%" == "on" $if not "%coalPhaseOut%" == "off" $abort "coalPhaseOut must be on or off."
$if "%coalPhaseOut%" == "on" $if "%Calibration%" == "MatCalibration" $abort "coalPhaseOut cannot be used during maturity calibration."
$ifE %h2PriceSubsidy%<0 $abort "h2PriceSubsidy must be a fraction in [0, 1); zero disables the subsidy."
$ifE %h2PriceSubsidy%>=1 $abort "h2PriceSubsidy must be a fraction in [0, 1); zero disables the subsidy."
$if not "%h2SubsidyRamp%" == "on" $if not "%h2SubsidyRamp%" == "off" $if not "%h2SubsidyRamp%" == "steps" $abort "h2SubsidyRamp must be on, off or steps."
$ifE %h2ProdCredit%<0 $abort "h2ProdCredit must be non-negative (US$2015/kg H2); zero disables it."
$ifE %costLightInd%<0 $abort "costLightInd must be non-negative (US$2015/tCO2); zero disables it."
$ifE %costHeavyInd%<0 $abort "costHeavyInd must be non-negative (US$2015/tCO2); zero disables it."
$ifE %costSteam%<0 $abort "costSteam must be non-negative (US$2015/tCO2); zero disables it."
$ifE %hpSubsidy%<0 $abort "hpSubsidy must be a fraction in [0, 1); zero disables it."
$ifE %hpSubsidy%>=1 $abort "hpSubsidy must be a fraction in [0, 1); zero disables it."
$ifE %elecTechCostSubsidy%<0 $abort "elecTechCostSubsidy must be a fraction in [0, 1); zero disables it."
$ifE %elecTechCostSubsidy%>=1 $abort "elecTechCostSubsidy must be a fraction in [0, 1); zero disables it."
$ifE %evSubsidyPC%<0 $abort "evSubsidyPC must be non-negative (kUS$2015 per car); zero disables it."
$ifE %evSubsidyPC%>10 $abort "evSubsidyPC above 10 kUS$2015 per car could turn the car cost negative."
$ifE %zevOpexSupport%<0 $abort "zevOpexSupport must be a fraction in [0, 0.8]; zero disables it."
$ifE %zevOpexSupport%>0.8 $abort "zevOpexSupport must be a fraction in [0, 0.8]; zero disables it."
$ifE %transpPriceCut%<0 $abort "transpPriceCut must be a fraction in [0, 1); zero disables it."
$ifE %transpPriceCut%>=1 $abort "transpPriceCut must be a fraction in [0, 1); zero disables it."
$ifE %costTransp%<0 $abort "costTransp must be non-negative (US$2015/tCO2); zero disables it."
$ifE %retireFossilTransportPC%<0 $abort "retireFossilTransportPC must be a fraction in [0, 0.5]; zero disables it."
$ifE %retireFossilTransportPC%>0.5 $abort "retireFossilTransportPC must be a fraction in [0, 0.5]; zero disables it."
$ifE %safMandate%<0 $abort "safMandate must be a fraction in [0, 1]; zero disables it."
$ifE %safMandate%>1 $abort "safMandate must be a fraction in [0, 1]; zero disables it."
$ifE %costBldg%<0 $abort "costBldg must be non-negative (US$2015/tCO2); zero disables it."
$ifE %elecPriceCutBldg%<0 $abort "elecPriceCutBldg must be a fraction in [0, 1); zero disables it."
$ifE %elecPriceCutBldg%>=1 $abort "elecPriceCutBldg must be a fraction in [0, 1); zero disables it."
$ifE (%fossilBanBldg%<>0)and((%fossilBanBldg%<2026)or(%fossilBanBldg%>2100)) $abort "fossilBanBldg must be 0 (off) or a year from 2026."
$ifE (%solGeoBanBldg%<>0)and((%solGeoBanBldg%<2026)or(%solGeoBanBldg%>2100)) $abort "solGeoBanBldg must be 0 (off) or a year from 2026."
$ifE %retireFossilBldg%<0 $abort "retireFossilBldg must be a fraction in [0, 0.5]; zero disables it."
$ifE %retireFossilBldg%>0.5 $abort "retireFossilBldg must be a fraction in [0, 0.5]; zero disables it."
$ifE %elecPriceCutInd%<0 $abort "elecPriceCutInd must be a fraction in [0, 1); zero disables it."
$ifE %elecPriceCutInd%>=1 $abort "elecPriceCutInd must be a fraction in [0, 1); zero disables it."
$ifE %capexSubIndElec%<0 $abort "capexSubIndElec must be a fraction in [0, 1); zero disables it."
$ifE %capexSubIndElec%>=1 $abort "capexSubIndElec must be a fraction in [0, 1); zero disables it."
$ifE %capexSubLightIndElec%<0 $abort "capexSubLightIndElec must be a fraction in [0, 1); zero disables it."
$ifE %capexSubLightIndElec%>=1 $abort "capexSubLightIndElec must be a fraction in [0, 1); zero disables it."
$ifE %capexSubIndH2%<0 $abort "capexSubIndH2 must be a fraction in [0, 1); zero disables it."
$ifE %capexSubIndH2%>=1 $abort "capexSubIndH2 must be a fraction in [0, 1); zero disables it."
$ifE %capexSubIndCCS%<0 $abort "capexSubIndCCS must be a fraction in [0, 1); zero disables it."
$ifE %capexSubIndCCS%>=1 $abort "capexSubIndCCS must be a fraction in [0, 1); zero disables it."
$ifE (%fossilBanLightInd%<>0)and((%fossilBanLightInd%<2026)or(%fossilBanLightInd%>2100)) $abort "fossilBanLightInd must be 0 (off) or a year from 2026."
$ifE %retireFossilLightInd%<0 $abort "retireFossilLightInd must be a fraction in [0, 0.5]; zero disables it."
$ifE %retireFossilLightInd%>0.5 $abort "retireFossilLightInd must be a fraction in [0, 0.5]; zero disables it."
$ifE %retireFossilHeavyInd%<0 $abort "retireFossilHeavyInd must be a fraction in [0, 0.5]; zero disables it."
$ifE %retireFossilHeavyInd%>0.5 $abort "retireFossilHeavyInd must be a fraction in [0, 0.5]; zero disables it."
$ifE %elecMandate%<0 $abort "elecMandate must be a fraction in [0, 0.95]; zero disables it."
$ifE %elecMandate%>0.95 $abort "elecMandate must be a fraction in [0, 0.95]; zero disables it."
$ifE %capexSubSolar%<0 $abort "capexSubSolar must be a fraction in [0, 1); zero disables it."
$ifE %capexSubSolar%>=1 $abort "capexSubSolar must be a fraction in [0, 1); zero disables it."
$ifE %capexSubWindOn%<0 $abort "capexSubWindOn must be a fraction in [0, 1); zero disables it."
$ifE %capexSubWindOn%>=1 $abort "capexSubWindOn must be a fraction in [0, 1); zero disables it."
$ifE %capexSubWindOff%<0 $abort "capexSubWindOff must be a fraction in [0, 1); zero disables it."
$ifE %capexSubWindOff%>=1 $abort "capexSubWindOff must be a fraction in [0, 1); zero disables it."
$ifE %costSubWindOff%<0 $abort "costSubWindOff must be a fraction in [0, 1); zero disables it."
$ifE %costSubWindOff%>=1 $abort "costSubWindOff must be a fraction in [0, 1); zero disables it."
$ifE %capexSubBECCS%<0 $abort "capexSubBECCS must be a fraction in [0, 1); zero disables it."
$ifE %capexSubBECCS%>=1 $abort "capexSubBECCS must be a fraction in [0, 1); zero disables it."
$ifE %cdrPayBECCS%<0 $abort "cdrPayBECCS must be non-negative (US$2015/tCO2); zero disables it."
$ifE %bioPriceCut%<0 $abort "bioPriceCut must be a fraction in [0, 0.8]; zero disables it."
$ifE %bioPriceCut%>0.8 $abort "bioPriceCut must be a fraction in [0, 0.8]; a fixed subsidy above 80% of the base-year price could turn liquid biofuel prices negative."
$ifE %prodSubRES%<0 $abort "prodSubRES must be non-negative (US$2015/MWh); zero disables it."
$ifE %scrapFossilPower%<0 $abort "scrapFossilPower must be a fraction in [0, 0.5]; zero disables it."
$ifE %scrapFossilPower%>0.5 $abort "scrapFossilPower must be a fraction in [0, 0.5]; zero disables it."
$ifE %ccsStorageSubsidy%<0 $abort "ccsStorageSubsidy must be a fraction in [0, 1]; zero disables it."
$ifE %ccsStorageSubsidy%>1 $abort "ccsStorageSubsidy must be a fraction in [0, 1]; zero disables it."
$if set bmswasPriceAdder $abort "Use biomassReferenceEJ (EJ/yr) instead of bmswasPriceAdder."
$if set ccsAvailabilityCostAdder $abort "Use ccsStorageReferenceGtCO2 (cumulative GtCO2) instead of ccsAvailabilityCostAdder."
$ifE %biomassReferenceEJ%<0 $abort "biomassReferenceEJ must be non-negative (EJ/yr); zero disables the tax."
$ifE %ccsStorageReferenceGtCO2%<0 $abort "ccsStorageReferenceGtCO2 must be non-negative (GtCO2); zero disables the tax."

*' *** Validate the public land-use switches before translating them to internal
*' *** modes. A soft-link run still validates landUseEmulator, but its scenario row
*' *** is ignored because softLinkMAgPIE takes precedence.
$ifThen.landUseSource %landUseEmulator% == legacy
$elseIf.landUseSource %landUseEmulator% == globiom
$elseIf.landUseSource %landUseEmulator% == magpie
$else.landUseSource
$abort "Invalid --landUseEmulator. Use legacy, globiom, or magpie."
$endIf.landUseSource

*' *** Translate the two user switches above (softLinkMAgPIE, landUseEmulator) into
*' *** the two internal flags the rest of the model actually reads:
*' ***   bmswasPriceMode = how the BMSWAS biomass price is set:
*' ***       softlink = absolute backend price returned by MAgPIE each round
*' ***       curve  = from the emulator supply curve
*' ***       static = standard recursive price dynamics (no emulator)
*' ***   landEmiMode     = where AFOLU land + agriculture emissions come from:
*' ***       softmif = MAgPIE's iEmissions_magpie.mif
*' ***       curve   = computed in-model from the emulator emission curve
*' ***       exo     = external/legacy emission source
*' *** Precedence: a MAgPIE soft-link run wins; otherwise the land-use emulator
*' *** decides. The public source name remains available downstream so the GLOBIOM
*' *** and MAgPIE curve equations can be compiled as separate branches.
$ifThen.coupling %softLinkMAgPIE% == on
$setglobal bmswasPriceMode softlink
$setglobal landEmiMode softmif
$elseIf.coupling %landUseEmulator% == legacy
$setglobal bmswasPriceMode static
$setglobal landEmiMode exo
$else.coupling
$setglobal bmswasPriceMode curve
$setglobal landEmiMode curve
$endIf.coupling
*' *** bioPriceCut scales the level of the solid biomass price, so it needs a backend that sets that level each year.
$ifE %bioPriceCut%>0 $if not "%bmswasPriceMode%" == "softlink" $if not "%landUseEmulator%" == "magpie" $abort "bioPriceCut needs landUseEmulator magpie or the MAgPIE soft link."

*' *** Maximum number of solver attempts
$evalGlobal SolverTryMax 4
*' *** Country solve mode: serial or parallel
$setGlobal CountrySolveMode serial
*' *** Setting research mode (0) or development mode (1) to modify settings and parameters accordingly
$setGlobal DevMode 0 !! can be overwritten if VS Code Tasks are used
*' *** Write a compressed GDX file with all data at the end of the run
$setGlobal WriteGDX on
$setEnv GDXCOMPRESS 1
*' *** Generate input data?
$setGlobal GenerateInput off !! can be overwritten if VS Code Tasks are used

$setGlobal fCountries 'CHA,DEU,IND,USA,RWO' !! can be overwritten if VS Code Tasks are used

$setGlobal fCountryList %countries%

$evalGlobal fPeriodOfYears 1

$evalGlobal fStartHorizon 2010
$evalGlobal fEndHorizon 2100
$evalGlobal fEndY 2100
$evalGlobal fStartY 2024
$evalGlobal fBaseY %fStartY% - %fPeriodOfYears%
$if "%methanePledge%" == "on" $ifE %fBaseY%>=2030 $abort "methanePledge ramps to 2030 and needs a base year before 2030."
$evalGlobal fScenario 1 !! Setting the model scenario: 0 is No carbon price, 1 is NPi_Default, 2 is 1.5C and 3 is 2C

*** end of dollar commands section, no further flag definitions allowed 

*' *** load input data files
$ifthen.genInp %GenerateInput% == on
$ifthen.loadData %DevMode% == 0
$call "Rscript ./scripts/tasks/loadMadratData.R DevMode=0"
$if errorlevel 1 $abort "mrprom input-data generation failed for DevMode=0. See the R output above."
$elseif.loadData %DevMode% == 1
$call "Rscript ./scripts/tasks/loadMadratData.R DevMode=1"
$if errorlevel 1 $abort "mrprom input-data generation failed for DevMode=1. See the R output above."
$elseif.loadData %DevMode% == 2
$call "Rscript ./scripts/tasks/loadMadratData.R DevMode=2"
$if errorlevel 1 $abort "mrprom input-data generation failed for DevMode=2. See the R output above."
$endif.loadData
$endif.genInp
$call "Rscript ./scripts/tasks/writeMaturityFactors.R"
$if errorlevel 1 $abort "Writing the maturity-factor multipliers failed. See the R output above."

* Open file to write txt
file fStat /'modelstat.txt'/; 
fStat.ap = 1; 

**MODULE REALIZATION SWITCHES**
$setGlobal Transport        simple
$setGlobal Industry         technology
$setGlobal RestOfEnergy     legacy
$setGlobal PowerGeneration  simple
$setGlobal Hydrogen         legacy
$setGlobal CO2              legacy
$setGlobal Emissions        legacy
$setGlobal Prices           legacy
$setGlobal Heat             heat
$setGlobal Curves           off
$setGlobal Economy          economy
$setGlobal Agriculture      agriculture
*' To disable learning curves module, use: $setGlobal Curves off

** CORE MODEL FILES **
*' SETS
$include    "./core/sets.gms";
$batinclude "./modules/include.gms"     sets

*' DECLARATIONS
$include    "./core/declarations.gms";
$batinclude "./modules/include.gms"    declarations

*' INPUTS
$include    "./core/input.gms";
$batinclude "./modules/include.gms"    input

*' EQUATIONS
$include    "./core/equations.gms";
$batinclude "./modules/include.gms"    equations

*' PRELOOP
$include    "./core/preloop.gms";
$batinclude "./modules/include.gms"    preloop

*' SOLVE
$include    "./core/solve.gms";

*' POSTSOLVE
$batinclude "./modules/include.gms"    postsolve

*' POSTSOLVE CORE
$include    "./core/postsolve.gms";
