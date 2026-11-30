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
*' *** in the base year to the full curve in 2030 (the deepest cut the MAC data allow).
*' *** N2O and F-gases keep the exogenous carbon price. off = CH4 sees the carbon price only.
$setglobal methanePledge off

*' *** Coal phase-out (Powering Past Coal Alliance): on = no new unabated coal power plants (ATHCOAL, ATHLGN) from the
*' *** first model year, and the existing unabated fleet retires linearly to zero by 2030 in the EU and OECD regions
*' *** and by 2040 in all other regions. A region counts as EU/OECD only if all its countries are EU or OECD members
*' *** (EU28, USA, JPN, CAZ). Mixed regions (e.g. NEU, OAS, LAM, MEA) get 2040. Coal plants with CCS, including
*' *** retrofits, stay allowed. Coal CHP plants (module 09) follow the same schedule; coal district-heating plants (heat only) are not covered. off = no phase-out.
$setglobal coalPhaseOut off

*' *** H2 consumer price subsidy: fraction of the unsubsidised H2F price removed in 2050, ramped linearly from the base year
*' *** and held after 2050. Applies to every H2F consumer (module 08). Zero disables the subsidy.
$setglobal h2PriceSubsidy 0

*' *** H2 supply sensitivity (ACHIEVE): on = from 2030, capital cost -10% for electrolysis with solar (wes) and wind (wew)
*' *** and -20% for gas reforming with CCS (gss), and their maturity factors doubled (module 05). This changes the
*' *** technology mix of H2 production, not the amount: production follows H2 demand. off = default values.
$setglobal h2SupplySensitivity off

*' *** ACHIEVE policy levers. Every default switches the lever off.
*' *** Climate policy costs (US$2015/tCO2, from 2025, on top of the carbon price; 0 = off):
*' *** costLightInd on fossil fuels in light industry (FD, EN, TX, OI; module 08),
*' *** costHeavyInd on uncaptured CO2 in heavy industry (IS, NF, CH, BM, PP, OE; module 02; CCS pays only on its uncaptured part),
*' *** costSteam on uncaptured CO2 from steam/heat production (module 09).
$setglobal costLightInd 0
$setglobal costHeavyInd 0
$setglobal costSteam 0
*' *** Premature-scrapping multipliers (1 = off): scrapNonElecInd for non-electric equipment in industry and buildings
*' *** (all except TELC and heat pumps), scrapNonElecTransp for non-electric vehicles, and extra scrapping of fossil
*' *** equipment in light industry (scrapFossilLightInd), heavy industry without CCS (scrapFossilHeavyInd) and buildings (scrapFossilBldg).
$setglobal scrapNonElecInd 1
$setglobal scrapNonElecTransp 1
$setglobal scrapFossilLightInd 1
$setglobal scrapFossilHeavyInd 1
$setglobal scrapFossilBldg 1
*' *** Heat-pump capital cost subsidy in buildings (HOU, SE) from 2025, as a fraction of the capex (0.5 = 50%; 0 = off).
$setglobal hpSubsidy 0
*' *** Sustainable aviation fuel: multiplier on the biokerosene blend weight in aviation (PA, BAV) from 2030 (1 = off).
$setglobal safBlend 1

$if not "%methanePledge%" == "on" $if not "%methanePledge%" == "off" $abort "methanePledge must be on or off."
$if not "%coalPhaseOut%" == "on" $if not "%coalPhaseOut%" == "off" $abort "coalPhaseOut must be on or off."
$if "%coalPhaseOut%" == "on" $if "%Calibration%" == "MatCalibration" $abort "coalPhaseOut cannot be used during maturity calibration."
$ifE %h2PriceSubsidy%<0 $abort "h2PriceSubsidy must be a fraction in [0, 1); zero disables the subsidy."
$ifE %h2PriceSubsidy%>=1 $abort "h2PriceSubsidy must be a fraction in [0, 1); zero disables the subsidy."
$if not "%h2SupplySensitivity%" == "on" $if not "%h2SupplySensitivity%" == "off" $abort "h2SupplySensitivity must be on or off."
$ifE %costLightInd%<0 $abort "costLightInd must be non-negative (US$2015/tCO2); zero disables it."
$ifE %costHeavyInd%<0 $abort "costHeavyInd must be non-negative (US$2015/tCO2); zero disables it."
$ifE %costSteam%<0 $abort "costSteam must be non-negative (US$2015/tCO2); zero disables it."
$ifE %scrapNonElecInd%<=0 $abort "scrapNonElecInd must be positive; 1 disables it."
$ifE %scrapNonElecTransp%<=0 $abort "scrapNonElecTransp must be positive; 1 disables it."
$ifE %scrapFossilLightInd%<=0 $abort "scrapFossilLightInd must be positive; 1 disables it."
$ifE %scrapFossilHeavyInd%<=0 $abort "scrapFossilHeavyInd must be positive; 1 disables it."
$ifE %scrapFossilBldg%<=0 $abort "scrapFossilBldg must be positive; 1 disables it."
$ifE %hpSubsidy%<0 $abort "hpSubsidy must be a fraction in [0, 1); zero disables it."
$ifE %hpSubsidy%>=1 $abort "hpSubsidy must be a fraction in [0, 1); zero disables it."
$ifE %safBlend%<=0 $abort "safBlend must be positive; 1 disables it."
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
