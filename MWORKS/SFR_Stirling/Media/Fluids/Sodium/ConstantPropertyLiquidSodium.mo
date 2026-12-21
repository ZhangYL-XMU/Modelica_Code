within SFR_Stirling.Media.Fluids.Sodium;
  package ConstantPropertyLiquidSodium "钠-常物性"
    /*
  Properties have been calculated based on a weighted average basis between T_min and T_max
  */
    constant Modelica.Media.Interfaces.Types.Basic.FluidConstants[1] 
      simpleSodiumConstants(
      each chemicalFormula="Na",
      each structureFormula="Na",
      each casRegistryNumber="7440-23-5",
      each iupacName="sodium",
      each molarMass=0.02298976928);

    extends Modelica.Media.Interfaces.PartialSimpleMedium(
      mediumName="SimpleLiquidSodium",
      cp_const=1296,
      cv_const=1121,
      d_const=863,
      eta_const=2.9957e-4,
      lambda_const=71.016,
      a_const=2377,
      T_min=273.15,
      T_max=1400,
      T0=298.15,
      MM_const=0.02298976928,
      T_default = 800,
      fluidConstants=simpleSodiumConstants);

    annotation (Documentation(info="<html>

</html>"            ));
  end ConstantPropertyLiquidSodium;