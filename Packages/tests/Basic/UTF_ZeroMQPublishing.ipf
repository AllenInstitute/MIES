#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = ZeroMQPublishingTests

static StrConstant THROTTLE_TEST_FILTER = "ZeroMQPublishingTests:throttled"

static Function TEST_SUITE_BEGIN_OVERRIDE(string testsuite)

	PrepareForPublishTest()
End

static Function CheckPressureState()

	string device, expected, actual
	variable headstage, i, jsonID

	device    = "my_device"
	headstage = 0

	MIES_PUB#PUB_PressureMethodChange(device, headstage, PRESSURE_METHOD_ATM, PRESSURE_METHOD_APPROACH)

	jsonID = FetchAndParseMessage(PRESSURE_STATE_FILTER)

	expected = P_PressureMethodToString(PRESSURE_METHOD_ATM)
	actual   = JSON_GetString(jsonID, "/pressure method/old")
	CHECK_EQUAL_STR(actual, expected)

	expected = P_PressureMethodToString(PRESSURE_METHOD_APPROACH)
	actual   = JSON_GetString(jsonID, "/pressure method/new")
	CHECK_EQUAL_STR(actual, expected)

	JSON_Release(jsonID)
End

static Function CheckPressureSeal()

	string device, expected, actual
	variable headstage, i, jsonID, value

	device    = "my_device"
	headstage = 0

	MIES_PUB#PUB_PressureSealedState(device, headstage)

	jsonID = FetchAndParseMessage(PRESSURE_SEALED_FILTER)

	value = JSON_GetVariable(jsonID, "/sealed")
	CHECK_EQUAL_VAR(value, 1)

	JSON_Release(jsonID)
End

static Function CheckClampMode()

	string device, expected, actual
	variable headstage, i, jsonID, value, saveEveryTPisChecked
	variable expected_var, actual_var, saveEveryTPisDisabled

	device                = "my_device"
	headstage             = 0
	saveEveryTPisChecked  = 1
	saveEveryTPisDisabled = 0

	MIES_PUB#PUB_ClampModeChange(device, headstage, I_CLAMP_MODE, V_CLAMP_MODE, saveEveryTPisChecked, saveEveryTPisDisabled)

	jsonID = FetchAndParseMessage(AMPLIFIER_CLAMP_MODE_FILTER)

	expected = "I_CLAMP_MODE"
	actual   = JSON_GetString(jsonID, "/clamp mode/old")
	CHECK_EQUAL_STR(actual, expected)

	expected = "V_CLAMP_MODE"
	actual   = JSON_GetString(jsonID, "/clamp mode/new")
	CHECK_EQUAL_STR(actual, expected)

	expected_var = 1
	actual_var   = JSON_GetVariable(jsonID, "/save every TP/checked")
	CHECK_EQUAL_VAR(actual_var, expected_var)

	expected_var = 0
	actual_var   = JSON_GetVariable(jsonID, "/save every TP/disabled")
	CHECK_EQUAL_VAR(actual_var, expected_var)

	JSON_Release(jsonID)
End

static Function CheckAutoBridgeBalance()

	string device, expected, actual
	variable headstage, i, jsonID, value

	device    = "my_device"
	headstage = 0

	MIES_PUB#PUB_AutoBridgeBalance(device, headstage, 4711)

	jsonID = FetchAndParseMessage(AMPLIFIER_AUTO_BRIDGE_BALANCE)

	expected = "Ohm"
	actual   = JSON_GetString(jsonID, "/bridge balance resistance/unit")
	CHECK_EQUAL_STR(actual, expected)

	value = JSON_GetVariable(jsonID, "/bridge balance resistance/value")
	CHECK_EQUAL_VAR(value, 4711)

	JSON_Release(jsonID)
End

static Function CheckPressureBreakin()

	string device
	variable headstage, i, jsonID, value

	device    = "my_device"
	headstage = 0

	MIES_PUB#PUB_PressureBreakin(device, headstage)

	jsonID = FetchAndParseMessage(PRESSURE_BREAKIN_FILTER)

	value = JSON_GetVariable(jsonID, "/break in")
	CHECK_EQUAL_VAR(value, 1)

	JSON_Release(jsonID)
End

static Function CheckAutoTP()

	string device, expected, actual
	variable headstage, i, jsonID, value

	device    = "my_device"
	headstage = 0

	// BEGIN required entries
	WAVE TPStorage = GetTPstorage(device)

	TPStorage[0][headstage][%AutoTPDeltaV] = 0.5
	SetNumberInWaveNote(TPStorage, NOTE_INDEX, 1)

	// Fake TPSettings to avoid GUI calls
	DFREF dfr        = GetDeviceTestPulse(device)
	WAVE  TPsettings = GetTPSettingsFree()
	MIES_WAVEGETTERS#SetWaveVersion(TPSettings, 2)
	MoveWave TPSettings, dfr:settings

	TPSettings[%baselinePerc][INDEP_HEADSTAGE] = 123
	TPSettings[%amplitudeIC][headstage]        = 456
	TPSettings[%amplitudeVC][headstage]        = 789

	// END required entries

	MIES_PUB#PUB_AutoTPResult(device, headstage, 1)

	jsonID = FetchAndParseMessage(AUTO_TP_FILTER)

	expected = "%"
	actual   = JSON_GetString(jsonID, "/results/baseline/unit")
	CHECK_EQUAL_STR(actual, expected)

	value = JSON_GetVariable(jsonID, "/results/baseline/value")
	CHECK_EQUAL_VAR(value, 123)

	expected = "pA"
	actual   = JSON_GetString(jsonID, "/results/amplitude IC/unit")
	CHECK_EQUAL_STR(actual, expected)

	value = JSON_GetVariable(jsonID, "/results/amplitude IC/value")
	CHECK_EQUAL_VAR(value, 456)

	expected = "mV"
	actual   = JSON_GetString(jsonID, "/results/amplitude VC/unit")
	CHECK_EQUAL_STR(actual, expected)

	value = JSON_GetVariable(jsonID, "/results/amplitude VC/value")
	CHECK_EQUAL_VAR(value, 789)

	expected = "mV"
	actual   = JSON_GetString(jsonID, "/results/delta V/unit")
	CHECK_EQUAL_STR(actual, expected)

	value = JSON_GetVariable(jsonID, "/results/delta V/value")
	CHECK_EQUAL_VAR(value, 0.5)

	JSON_Release(jsonID)
End

static Function CheckPipetteInBath()

	string device, expected, actual
	variable headstage, i, jsonID, value, sweepNo

	device    = "my_device"
	headstage = 0
	sweepNo   = 0

	// BEGIN required entries
	ED_AddEntryToLabnotebook(device, "Pipette in Bath Set QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Pipette in Bath Chk0 Leak Current BL QC", {0, NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Pipette in Bath Chk0 Leak Current BL", {123, NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN}, unit = "Amperes", overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Pipette in Bath pipette resistance", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 456}, unit = "Ω", overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Pipette in Bath pipette resistance QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)

	Make/FREE/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) values = NaN
	Make/T/FREE/N=(3, 1, 1) keys

	values[headstage] = GetUniqueInteger()
	keys[0][0][0]     = STIMSET_ACQ_CYCLE_ID_KEY
	keys[2][0][0]     = "1"

	ED_AddEntriesToLabnotebook(values, keys, sweepNo, device, DATA_ACQUISITION_MODE)
	// END required entries

	MIES_PUB#PUB_PipetteInBath(device, sweepNo, headstage)

	jsonID = FetchAndParseMessage(ANALYSIS_FUNCTION_PB)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Pipette in Bath Set QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Pipette in Bath Set QC/value")
	CHECK_EQUAL_WAVES(entries, {1}, mode = WAVE_DATA)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Pipette in Bath Chk0 Leak Current BL QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Pipette in Bath Chk0 Leak Current BL QC/value")
	CHECK_EQUAL_WAVES(entries, {0}, mode = WAVE_DATA)

	expected = "Amperes"
	actual   = JSON_GetString(jsonID, "/results/USER_Pipette in Bath Chk0 Leak Current BL/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Pipette in Bath Chk0 Leak Current BL/value")
	CHECK_EQUAL_WAVES(entries, {123}, mode = WAVE_DATA)

	expected = "Ω"
	actual   = JSON_GetString(jsonID, "/results/USER_Pipette in Bath pipette resistance/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Pipette in Bath pipette resistance/value")
	CHECK_EQUAL_WAVES(entries, {456}, mode = WAVE_DATA)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Pipette in Bath pipette resistance QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Pipette in Bath pipette resistance QC/value")
	CHECK_EQUAL_WAVES(entries, {1}, mode = WAVE_DATA)

	JSON_Release(jsonID)
End

static Function CheckSealEvaluation()

	string device, expected, actual
	variable headstage, i, jsonID, value, sweepNo

	device    = "my_device"
	headstage = 0
	sweepNo   = 0

	// BEGIN required entries
	ED_AddEntryToLabnotebook(device, "Seal evaluation Set QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Seal evaluation seal resistance max", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 123}, unit = "Ω", overrideSweepNo = sweepNo)

	Make/FREE/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) values = NaN
	Make/T/FREE/N=(3, 1, 1) keys

	values[headstage] = GetUniqueInteger()
	keys[0][0][0]     = STIMSET_ACQ_CYCLE_ID_KEY
	keys[2][0][0]     = "1"

	ED_AddEntriesToLabnotebook(values, keys, sweepNo, device, DATA_ACQUISITION_MODE)
	// END required entries

	MIES_PUB#PUB_SealEvaluation(device, sweepNo, headstage)

	jsonID = FetchAndParseMessage(ANALYSIS_FUNCTION_SE)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Seal evaluation Set QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Seal evaluation Set QC/value")
	CHECK_EQUAL_WAVES(entries, {1}, mode = WAVE_DATA)

	expected = "Ω"
	actual   = JSON_GetString(jsonID, "/results/USER_Seal evaluation seal resistance max/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Seal evaluation seal resistance max/value")
	CHECK_EQUAL_WAVES(entries, {123}, mode = WAVE_DATA)

	JSON_Release(jsonID)
End

static Function CheckTrueRestMembPot()

	string device, expected, actual
	variable headstage, i, jsonID, value, sweepNo

	device    = "my_device"
	headstage = 0
	sweepNo   = 0

	// BEGIN required entries
	ED_AddEntryToLabnotebook(device, "True Rest Memb. Set QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "True Rest Memb. Full Average", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 123}, unit = "Volt", overrideSweepNo = sweepNo)

	Make/FREE/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) values = NaN
	Make/T/FREE/N=(3, 1, 1) keys

	values[headstage] = GetUniqueInteger()
	keys[0][0][0]     = STIMSET_ACQ_CYCLE_ID_KEY
	keys[2][0][0]     = "1"

	ED_AddEntriesToLabnotebook(values, keys, sweepNo, device, DATA_ACQUISITION_MODE)
	// END required entries

	MIES_PUB#PUB_TrueRestingMembranePotential(device, sweepNo, headstage)

	jsonID = FetchAndParseMessage(ANALYSIS_FUNCTION_VM)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_True Rest Memb. Set QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_True Rest Memb. Set QC/value")
	CHECK_EQUAL_WAVES(entries, {1}, mode = WAVE_DATA)

	expected = "Volt"
	actual   = JSON_GetString(jsonID, "/results/USER_True Rest Memb. Full Average/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_True Rest Memb. Full Average/value")
	CHECK_EQUAL_WAVES(entries, {123}, mode = WAVE_DATA)

	JSON_Release(jsonID)
End

static Function CheckDAQStateChange_DAQ()

	string device, actual, expected
	variable headstage, i, jsonID, type

	device    = "my_device"
	headstage = 0

	MIES_PUB#PUB_DAQStateChange(device, DATA_ACQUISITION_MODE, 0, 1)

	jsonID = FetchAndParseMessage(DAQ_TP_STATE_CHANGE_FILTER)

	actual   = JSON_GetString(jsonID, "/daq")
	expected = "starting"
	CHECK_EQUAL_STR(actual, expected)

	type = JSON_GetType(jsonID, "/tp")
	CHECK_EQUAL_VAR(type, JSON_NULL)

	JSON_Release(jsonID)
End

static Function CheckDAQStateChange_TP()

	string device, actual, expected
	variable headstage, i, jsonID, type

	device    = "my_device"
	headstage = 0

	MIES_PUB#PUB_DAQStateChange(device, TEST_PULSE_MODE, 1, 0)

	jsonID = FetchAndParseMessage(DAQ_TP_STATE_CHANGE_FILTER)

	actual   = JSON_GetString(jsonID, "/tp")
	expected = "stopping"
	CHECK_EQUAL_STR(actual, expected)

	type = JSON_GetType(jsonID, "/daq")
	CHECK_EQUAL_VAR(type, JSON_NULL)

	JSON_Release(jsonID)
End

static Function CheckAccessResSmoke()

	string device, expected, actual
	variable headstage, i, jsonID, value, sweepNo

	device    = "my_device"
	headstage = 0
	sweepNo   = 0

	// BEGIN required entries
	ED_AddEntryToLabnotebook(device, "Access Res. Smoke Set QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Access Res. Smoke access resistance", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 123}, unit = "Ω", overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Access Res. Smoke access resistance QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 0}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Access Res. Smoke access vs steady state ratio", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 0.5}, overrideSweepNo = sweepNo)
	ED_AddEntryToLabnotebook(device, "Access Res. Smoke access vs steady state ratio QC", {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)

	Make/FREE/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) values = NaN
	Make/T/FREE/N=(3, 1, 1) keys

	values[headstage] = GetUniqueInteger()
	keys[0][0][0]     = STIMSET_ACQ_CYCLE_ID_KEY
	keys[2][0][0]     = "1"

	ED_AddEntriesToLabnotebook(values, keys, sweepNo, device, DATA_ACQUISITION_MODE)
	// END required entries

	MIES_PUB#PUB_AccessResistanceSmoke(device, sweepNo, headstage)

	jsonID = FetchAndParseMessage(ANALYSIS_FUNCTION_AR)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Access Res. Smoke Set QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Access Res. Smoke Set QC/value")
	CHECK_EQUAL_WAVES(entries, {1}, mode = WAVE_DATA)

	expected = "Ω"
	actual   = JSON_GetString(jsonID, "/results/USER_Access Res. Smoke access resistance/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Access Res. Smoke access resistance/value")
	CHECK_EQUAL_WAVES(entries, {123}, mode = WAVE_DATA)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Access Res. Smoke access resistance QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Access Res. Smoke access resistance QC/value")
	CHECK_EQUAL_WAVES(entries, {0}, mode = WAVE_DATA)

	actual = JSON_GetString(jsonID, "/results/USER_Access Res. Smoke access vs steady state ratio/unit")
	CHECK_EMPTY_STR(actual)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Access Res. Smoke access vs steady state ratio/value")
	CHECK_EQUAL_WAVES(entries, {0.5}, mode = WAVE_DATA)

	expected = LABNOTEBOOK_BINARY_UNIT
	actual   = JSON_GetString(jsonID, "/results/USER_Access Res. Smoke access vs steady state ratio QC/unit")
	CHECK_EQUAL_STR(actual, expected)

	WAVE/Z entries = JSON_GetWave(jsonID, "/results/USER_Access Res. Smoke access vs steady state ratio QC/value")
	CHECK_EQUAL_WAVES(entries, {1}, mode = WAVE_DATA)

	JSON_Release(jsonID)
End

static Function/WAVE PrepareTPData()

	WAVE tpData = GetTPAnalysisDataWave()
	tpData[%HEADSTAGE]             = 1
	tpData[%MARKER]                = 1234
	tpData[%NUMBER_OF_TP_CHANNELS] = 2
	tpData[%TIMESTAMP]             = 2E6
	tpData[%TIMESTAMPUTC]          = 3E6
	tpData[%CLAMPMODE]             = V_CLAMP_MODE
	tpData[%CLAMPAMP]              = 10
	tpData[%BASELINEFRAC]          = 0.35
	tpData[%CYCLEID]               = 456
	tpData[%TPLENGTHPOINTSADC]     = 1500
	tpData[%PULSELENGTHPOINTSADC]  = 500
	tpData[%PULSESTARTPOINTSADC]   = 500
	tpData[%SAMPLINGINTERVALADC]   = 0.002
	tpData[%TPLENGTHPOINTSDAC]     = 1800
	tpData[%PULSELENGTHPOINTSDAC]  = 600
	tpData[%PULSESTARTPOINTSDAC]   = 600
	tpData[%SAMPLINGINTERVALDAC]   = 0.002

	tpData[%BASELINE]       = 2
	tpData[%ELEVATED_SS]    = 10
	tpData[%ELEVATED_INST]  = 11
	tpData[%STEADYSTATERES] = 1234
	tpData[%INSTANTRES]     = 2345

	return tpData
End

static Function CheckTPData(variable jsonId)

	variable var
	string stv, daUnit, adUnit
	variable clampMode = V_CLAMP_MODE

	daUnit = GetDAChannelUnit(clampMode)
	adUnit = GetADChannelUnit(clampMode)

	var = JSON_GetVariable(jsonID, "/properties/tp marker")
	CHECK_EQUAL_VAR(var, 1234)
	var = JSON_GetVariable(jsonID, "/properties/headstage")
	CHECK_EQUAL_VAR(var, 1)
	stv = JSON_GetString(jsonID, "/properties/device")
	CHECK_EQUAL_STR(stv, "TestDevice")
	var = JSON_GetVariable(jsonID, "/properties/clamp mode")
	CHECK_EQUAL_VAR(var, clampMode)
	var = JSON_GetVariable(jsonID, "/properties/clamp amplitude/value")
	CHECK_EQUAL_VAR(var, 10)
	stv = JSON_GetString(jsonID, "/properties/clamp amplitude/unit")
	CHECK_EQUAL_STR(stv, daUnit)
	var = JSON_GetVariable(jsonID, "/properties/tp length ADC/value")
	CHECK_EQUAL_VAR(var, 1500)
	stv = JSON_GetString(jsonID, "/properties/tp length ADC/unit")
	CHECK_EQUAL_STR(stv, "points")
	var = JSON_GetVariable(jsonID, "/properties/pulse duration ADC/value")
	CHECK_EQUAL_VAR(var, 500)
	stv = JSON_GetString(jsonID, "/properties/pulse duration ADC/unit")
	CHECK_EQUAL_STR(stv, "points")
	var = JSON_GetVariable(jsonID, "/properties/pulse start point ADC/value")
	CHECK_EQUAL_VAR(var, 500)
	stv = JSON_GetString(jsonID, "/properties/pulse start point ADC/unit")
	CHECK_EQUAL_STR(stv, "point")
	var = JSON_GetVariable(jsonID, "/properties/sample interval ADC/value")
	CHECK_EQUAL_VAR(var, 0.002)
	stv = JSON_GetString(jsonID, "/properties/sample interval ADC/unit")
	CHECK_EQUAL_STR(stv, "ms")
	var = JSON_GetVariable(jsonID, "/properties/tp length DAC/value")
	CHECK_EQUAL_VAR(var, 1800)
	stv = JSON_GetString(jsonID, "/properties/tp length DAC/unit")
	CHECK_EQUAL_STR(stv, "points")
	var = JSON_GetVariable(jsonID, "/properties/pulse duration DAC/value")
	CHECK_EQUAL_VAR(var, 600)
	stv = JSON_GetString(jsonID, "/properties/pulse duration DAC/unit")
	CHECK_EQUAL_STR(stv, "points")
	var = JSON_GetVariable(jsonID, "/properties/pulse start point DAC/value")
	CHECK_EQUAL_VAR(var, 600)
	stv = JSON_GetString(jsonID, "/properties/pulse start point DAC/unit")
	CHECK_EQUAL_STR(stv, "point")
	var = JSON_GetVariable(jsonID, "/properties/sample interval DAC/value")
	CHECK_EQUAL_VAR(var, 0.002)
	stv = JSON_GetString(jsonID, "/properties/sample interval DAC/unit")
	CHECK_EQUAL_STR(stv, "ms")
	var = JSON_GetVariable(jsonID, "/properties/baseline fraction/value")
	CHECK_EQUAL_VAR(var, 35)
	stv = JSON_GetString(jsonID, "/properties/baseline fraction/unit")
	CHECK_EQUAL_STR(stv, "%")
	var = JSON_GetVariable(jsonID, "/properties/timestamp/value")
	CHECK_EQUAL_VAR(var, 2E6)
	stv = JSON_GetString(jsonID, "/properties/timestamp/unit")
	CHECK_EQUAL_STR(stv, "s")
	var = JSON_GetVariable(jsonID, "/properties/timestampUTC/value")
	CHECK_EQUAL_VAR(var, 3E6)
	stv = JSON_GetString(jsonID, "/properties/timestampUTC/unit")
	CHECK_EQUAL_STR(stv, "s")

	var = JSON_GetVariable(jsonID, "/properties/tp cycle id")
	CHECK_EQUAL_VAR(var, 456)

	var = JSON_GetVariable(jsonID, "/results/average baseline steady state/value")
	CHECK_EQUAL_VAR(var, 2)
	stv = JSON_GetString(jsonID, "/results/average baseline steady state/unit")
	CHECK_EQUAL_STR(stv, adUnit)
	var = JSON_GetVariable(jsonID, "/results/average tp steady state/value")
	CHECK_EQUAL_VAR(var, 10)
	stv = JSON_GetString(jsonID, "/results/average tp steady state/unit")
	CHECK_EQUAL_STR(stv, adUnit)
	var = JSON_GetVariable(jsonID, "/results/instantaneous/value")
	CHECK_EQUAL_VAR(var, 11)
	stv = JSON_GetString(jsonID, "/results/instantaneous/unit")
	CHECK_EQUAL_STR(stv, adUnit)
	var = JSON_GetVariable(jsonID, "/results/steady state resistance/value")
	CHECK_EQUAL_VAR(var, 1234)
	stv = JSON_GetString(jsonID, "/results/steady state resistance/unit")
	CHECK_EQUAL_STR(stv, "MΩ")
	var = JSON_GetVariable(jsonID, "/results/instantaneous resistance/value")
	CHECK_EQUAL_VAR(var, 2345)
	stv = JSON_GetString(jsonID, "/results/instantaneous resistance/unit")
	CHECK_EQUAL_STR(stv, "MΩ")

	var = JSON_GetVariable(jsonID, "/amplifier/HoldingPotential/value")
	CHECK_EQUAL_VAR(var, 123)
	stv = JSON_GetString(jsonID, "/amplifier/HoldingPotential/unit")
	CHECK_EQUAL_STR(stv, "mV")
	var = JSON_GetVariable(jsonID, "/amplifier/HoldingPotentialEnable/value")
	CHECK_EQUAL_VAR(var, 1)
	stv = JSON_GetString(jsonID, "/amplifier/HoldingPotentialEnable/unit")
	CHECK_EQUAL_STR(stv, "On/Off")
End

static Function/WAVE GetFakeAmpStorageSlice()

	Make/N=2/FREE=1 fakeAmpStorage
	SetDimensionLabels(fakeAmpStorage, "HoldingPotential;HoldingPotentialEnable", ROWS)
	fakeAmpStorage[%HoldingPotential]       = 123
	fakeAmpStorage[%HoldingPotentialEnable] = 1

	return fakeAmpStorage
End

static Function ClearTPMessageCounters_IGNORE()

	TUFXOP_Clear/Z/N=(ZMQ_FILTER_TPRESULT_1S)
	TUFXOP_Clear/Z/N=(ZMQ_FILTER_TPRESULT_5S)
	TUFXOP_Clear/Z/N=(ZMQ_FILTER_TPRESULT_10S)
End

static Function CheckTPPublishing()

	variable jsonId
	string   filter

	WAVE tpData               = PrepareTPData()
	WAVE ampParamStorageSlice = GetFakeAmpStorageSlice()

	ClearTPMessageCounters_IGNORE()

	Make/FREE/N=(2, 3) data = (p + q)^2
	Make/FREE/WAVE additionalData = {data}
	PUB_TPResult("TestDevice", tpData, ampParamStorageSlice, additionalData)

	WAVE/T filters = DataGenerators#PUB_TPFilters()
	for(filter : filters)
		Make/FREE/WAVE/N=0 receivedData
		jsonId = FetchAndParseMessage(filter, additionalData = receivedData)
		CheckTPData(jsonId)
		JSON_Release(jsonID)

		if(!cmpstr(filter, ZMQ_FILTER_TPRESULT_NOW_WITH_DATA))
			// first two: filter and message
			WAVE wv = receivedData[2]
			Redimension/N=(2, 3)/E=1/S wv
			CHECK_EQUAL_WAVES(data, wv, mode = WAVE_DATA)
		else
			CHECK_EQUAL_VAR(DimSize(receivedData, ROWS), 2)
		endif
	endfor
End

static Function CheckPublishingTimeAllowsPublishingAfterPeriod()

	TUFXOP_Clear/Z/N=(THROTTLE_TEST_FILTER)

	CHECK_EQUAL_VAR(MIES_PUB#PUB_CheckPublishingTime(THROTTLE_TEST_FILTER, 0.1), 1)
	CHECK_EQUAL_VAR(MIES_PUB#PUB_CheckPublishingTime(THROTTLE_TEST_FILTER, 0.1), 0)
	Sleep/S 0.15
	CHECK_EQUAL_VAR(MIES_PUB#PUB_CheckPublishingTime(THROTTLE_TEST_FILTER, 0.1), 1)

	TUFXOP_Clear/Z/N=(THROTTLE_TEST_FILTER)
End

static Function CheckConfigurationFinished()

	string windowName, file, rigFile, panelType, actual, expected
	variable jsonID

	windowName = "Databrowser"
	file       = "fileA"
	rigFile    = "fileB"
	panelType  = PANELTAG_DATABROWSER

	PUB_ConfigurationFinished(windowName, panelType, file, rigFile)

	jsonID = FetchAndParseMessage(CONFIG_FINISHED_FILTER)

	actual   = JSON_GetString(jsonID, "/window")
	expected = windowName
	CHECK_EQUAL_STR(actual, expected)

	actual   = JSON_GetString(jsonID, "/panelType")
	expected = panelType
	CHECK_EQUAL_STR(actual, expected)

	actual   = JSON_GetString(jsonID, "/fileName")
	expected = file
	CHECK_EQUAL_STR(actual, expected)

	actual   = JSON_GetString(jsonID, "/rigFileName")
	expected = rigFile
	CHECK_EQUAL_STR(actual, expected)

	JSON_Release(jsonID)
End

static Function CheckAmplifierSettingChange()

	string device, actual, expected, name, unit, path
	variable jsonID, valActual, valExpected, headstage, mode, value, func

	device    = "my_device"
	headstage = 1
	mode      = V_CLAMP_MODE
	func      = MCC_HOLDINGENABLE_FUNC
	name      = "HoldingPotentialEnable"
	unit      = "On/Off"
	value     = 1

	PUB_AmplifierSettingChange(device, headstage, mode, func, value)

	jsonID = FetchAndParseMessage(AMPLIFIER_SET_VALUE)

	actual   = JSON_GetString(jsonID, "/device")
	expected = device
	CHECK_EQUAL_STR(actual, expected)

	valActual   = JSON_GetVariable(jsonID, "/headstage")
	valExpected = headstage
	CHECK_EQUAL_VAR(valActual, valExpected)

	actual   = JSON_GetString(jsonID, "/clamp mode")
	expected = ConvertAmplifierModeToString(mode)
	CHECK_EQUAL_STR(actual, expected)

	path        = "/amplifier action/" + name
	valActual   = JSON_GetType(jsonID, path)
	valExpected = JSON_OBJECT
	CHECK_EQUAL_VAR(valActual, valExpected)

	CHECK_EQUAL_STR(actual, expected)

	valActual   = JSON_GetVariable(jsonID, path + "/value")
	valExpected = value
	CHECK_EQUAL_VAR(valActual, valExpected)

	actual   = JSON_GetString(jsonID, path + "/unit")
	expected = unit
	CHECK_EQUAL_STR(actual, expected)

	JSON_Release(jsonID)
End

/// Filter: #TESTPULSE_SET_VALUE_FILTER
///
/// Example:
///
/// \rst
/// .. code-block:: json
///
///    {
///      "device": "my_device",
///      "headstage": 1,
///      "sweep number": "NaN",
///      "testpulse setting": {
///        "my name": {
///          "unit": "On/Off",
///          "value": 1
///        }
///      },
///      "timestamp": "2025-04-25T20:26:44Z"
///    }
///
/// \endrst
static Function CheckTestpulseSettingChange()

	string device, name, unit, actual, expected, path
	variable value, headstage, jsonID, valActual, valExpected

	device    = "my_device"
	headstage = 1
	name      = "my name"
	unit      = "On/Off"
	value     = 1

	PUB_TPSettingChange(device, headstage, name, value, unit)

	jsonID = FetchAndParseMessage(TESTPULSE_SET_VALUE_FILTER)

	actual   = JSON_GetString(jsonID, "/device")
	expected = device
	CHECK_EQUAL_STR(actual, expected)

	valActual   = JSON_GetVariable(jsonID, "/headstage")
	valExpected = headstage
	CHECK_EQUAL_VAR(valActual, valExpected)

	path        = "/testpulse setting/" + name
	valActual   = JSON_GetType(jsonID, path)
	valExpected = JSON_OBJECT
	CHECK_EQUAL_VAR(valActual, valExpected)

	CHECK_EQUAL_STR(actual, expected)

	valActual   = JSON_GetVariable(jsonID, path + "/value")
	valExpected = value
	CHECK_EQUAL_VAR(valActual, valExpected)

	actual   = JSON_GetString(jsonID, path + "/unit")
	expected = unit
	CHECK_EQUAL_STR(actual, expected)

	JSON_Release(jsonID)
End
