#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = PressureControl

// UTF_TD_GENERATOR DataGenerators#CalibratedPressures
static Function CalibratedPressure([WAVE wv])

	variable calPsi

	calPsi = MIES_P#P_GetCalibratedPressure(wv[%psi], wv[%posCalConst], wv[%negCalConst])
	CHECK_CLOSE_VAR(calPsi, wv[%expected])
End
