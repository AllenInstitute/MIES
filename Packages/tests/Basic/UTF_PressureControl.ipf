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

static Function/WAVE GetManualPressureData(variable userSelectedHeadstage, variable method)

	Make/FREE/D/N=(NUM_HEADSTAGES, 3) data
	SetDimLabel COLS, 0, UserSelectedHeadStage, data
	SetDimLabel COLS, 1, Approach_Seal_BrkIn_Clear, data
	SetDimLabel COLS, 2, ManSSPressure, data

	data[][%UserSelectedHeadStage]     = userSelectedHeadstage
	data[][%Approach_Seal_BrkIn_Clear] = PRESSURE_METHOD_ATM
	data[][%ManSSPressure]             = 0

	data[userSelectedHeadstage][%Approach_Seal_BrkIn_Clear] = method
	data[userSelectedHeadstage][%ManSSPressure]             = 2

	return data
End

static Function ManualPressureIsAppliedToAll()

	WAVE data = GetManualPressureData(1, PRESSURE_METHOD_MANUAL)

	MIES_P#P_ApplyManualPressureToAll(data)
	CHECK_EQUAL_VAR(IsConstant(GetColfromWavewithDimLabel(data, "ManSSPressure"), 2), 1)
End

static Function ManualPressureIsOnlyAppliedInManualMode()

	WAVE data = GetManualPressureData(1, PRESSURE_METHOD_SEAL)
	Duplicate/FREE data, ref

	MIES_P#P_ApplyManualPressureToAll(data)
	CHECK_EQUAL_WAVES(data, ref, mode = WAVE_DATA)
End
