#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = UTF_AnalyisFunctionHelpers

static StrConstant device = "ITC18USB_Dev_0"

static Constant NUM_REPEATS = 10

/// @name Durations in ms of the epochs of the test pulse like stimset
///@{
static Constant TPLIKE_BASELINE       = 10
static Constant TPLIKE_PULSE_BASELINE = 5
static Constant TPLIKE_PULSE          = 2
///@}

static Function TEST_CASE_BEGIN_OVERRIDE(string testCase)

	TestCaseBeginCommon(testcase)

	// fake one existing sweep
	DFREF dfr = GetDeviceDataPath(device)
	Make/N=(2, 2) dfr:Sweep_0
	Make/N=(2, 2) dfr:Config_0
End

/// BEGIN ED_AddEntryToLabnotebook
/// @{

static Function SetQCForSweepUsesActiveHeadstage()

	string key

	// only HS2 is active and uses a patch-seq analysis function
	Make/FREE/D/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) values = NaN
	Make/FREE/T/N=(3, 1) keys
	values[0][0][0, NUM_HEADSTAGES - 1] = (r == 2)
	keys[0][0]                          = "Headstage Active"
	keys[1][0]                          = LABNOTEBOOK_BINARY_UNIT
	keys[2][0]                          = LABNOTEBOOK_NO_TOLERANCE
	ED_AddEntriesToLabnotebook(values, keys, 0, device, DATA_ACQUISITION_MODE)

	values          = NaN
	values[0][0][2] = GetUniqueInteger()
	keys[0][0]      = STIMSET_ACQ_CYCLE_ID_KEY
	keys[1][0]      = ""
	keys[2][0]      = "1"
	ED_AddEntriesToLabnotebook(values, keys, 0, device, DATA_ACQUISITION_MODE)

	Make/FREE/T/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) valuesText
	valuesText[0][0][2] = "PSQ_DAScale"
	keys[0][0]          = StringFromList(GENERIC_EVENT, EVENT_NAME_LIST_LBN)
	keys[1][0]          = ""
	keys[2][0]          = LABNOTEBOOK_NO_TOLERANCE
	ED_AddEntriesToLabnotebook(valuesText, keys, 0, device, DATA_ACQUISITION_MODE)

	key = CreateAnaFuncLBNKey(PSQ_DA_SCALE, PSQ_FMT_LBN_SET_PASS)
	ED_AddEntryToLabnotebook(device, key, {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, 1}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = 0)

	CHECK_EQUAL_VAR(IVS_GetSetQCForSweep(device, 0), 1)
End

Function/WAVE AE_GenerateValidNum_IGNORE()

	Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = ((p == 0) ? 0 : NaN)
	return values
End

Function AE_ThrowsWithWrongWaveType()

	try
		Make/I/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = ((p == 0) ? 0 : NaN)
		ED_AddEntryToLabnotebook(device, "a", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithEmptyKey()

	try
		WAVE values = AE_GenerateValidNum_IGNORE()
		ED_AddEntryToLabnotebook(device, "", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithInvalidNumRows1()

	try
		Make/D/FREE/N=(1) values
		ED_AddEntryToLabnotebook(device, "a", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithInvalidNumCols()

	try
		Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT, 1) values
		ED_AddEntryToLabnotebook(device, "a", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithTooLongKey()

	try
		WAVE values = AE_GenerateValidNum_IGNORE()
		ED_AddEntryToLabnotebook(device, PadString("", MAX_OBJECT_NAME_LENGTH_IN_BYTES + 1, char2num("a")), values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithDupPrefix()

	try
		WAVE values = AE_GenerateValidNum_IGNORE()
		ED_AddEntryToLabnotebook(device, LABNOTEBOOK_USER_PREFIX + "myKey", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithInvalidInput1()

	try
		Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = 0
		ED_AddEntryToLabnotebook(device, "myKey", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_ThrowsWithInvalidInput2()

	try
		Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
		values[LABNOTEBOOK_LAYER_COUNT - 1] = 0
		values[0]                           = 0
		ED_AddEntryToLabnotebook(device, "myKey", values)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_WorksWithValidInput()

	Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	ED_AddEntryToLabnotebook(device, "myKey", values)
	PASS()
End

Function AE_Works1()

	variable row, col
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[0] = 4711
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	CHECK_EQUAL_VAR(numericalValues[0][col][0], 4711)
	WaveStats/Q/RMD=[0][col] numericalValues
	CHECK_EQUAL_VAR(V_numNaNs, 8)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 0)
End

Function AE_Works2()

	variable row, col
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = "hi there"
	toleranceRef = "123"

	Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[0] = 4711
	ED_AddEntryToLabnotebook(device, key, values, unit = unitRef, tolerance = str2num(toleranceRef))

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	CHECK_EQUAL_VAR(numericalValues[0][col][0], 4711)
	WaveStats/Q/RMD=[0][col] numericalValues
	CHECK_EQUAL_VAR(V_numNaNs, 8)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 0)
End

Function AE_Works3()

	variable row, col
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[0] = 4711
	// internally NaN is translated to -
	ED_AddEntryToLabnotebook(device, key, values, tolerance = NaN)

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	CHECK_EQUAL_VAR(numericalValues[0][col][0], 4711)
	WaveStats/Q/RMD=[0][col] numericalValues
	CHECK_EQUAL_VAR(V_numNaNs, 8)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 0)
End

Function AE_Works4()

	variable row, col
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[0] = 4711
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	CHECK_EQUAL_VAR(numericalValues[0][col][0], 4711)
	WaveStats/Q/RMD=[0][col] numericalValues
	CHECK_EQUAL_VAR(V_numNaNs, 8)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 0)
End

Function AE_WorksMultiValues()

	variable row, col
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[0, NUM_HEADSTAGES - 1] = p^2
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entries can be found
	Duplicate/FREE/RMD=[0][col][] numericalValues, found
	Redimension/N=(LABNOTEBOOK_LAYER_COUNT) found
	CHECK_EQUAL_WAVES(found, values, mode = WAVE_DATA)

	WAVE/Z settings = GetLastSetting(numericalValues, 0, LABNOTEBOOK_USER_PREFIX + key, UNKNOWN_MODE)
	CHECK_WAVE(settings, NUMERIC_WAVE)
	CHECK_EQUAL_WAVES(settings, values, mode = WAVE_DATA)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 0)
End

Function AE_NumericHasCorrectTimeStamps()

	variable row, col, ts, i
	string key = "someKey"

	for(i = 0; i < NUM_REPEATS; i += 1)
		KillOrMoveToTrashPath("root:MIES:LabNoteBook")

		Make/D/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
		values[0, NUM_HEADSTAGES - 1] = p^2
		ED_AddEntryToLabnotebook(device, key, values)

		WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
		WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

		CHECK_WAVE(numericalKeys, TEXT_WAVE)
		CHECK_WAVE(numericalValues, NUMERIC_WAVE, minorType = DOUBLE_WAVE)

		// key is added with prefix, so there is no full match
		FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
		CHECK_EQUAL_VAR(V_Value, -1)

		FindValue/TEXT=key numericalKeys
		col = floor(V_Value / DimSize(numericalKeys, ROWS))
		row = V_Value - col * DimSize(numericalKeys, ROWS)
		CHECK_EQUAL_VAR(row, 0)
		CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

		ts = numericalValues[0][1][0]

		// entry has timestamp with full resolution
		// but by accident this could be an integer
		if(IsInteger(ts))
			continue
		endif

		// and at most 1s old
		CHECK_LT_VAR((DateTimeHighPrec() - ts), 1)

		// same for UTC variant
		ts = numericalValues[0][2][0]

		if(IsInteger(ts))
			continue
		endif

		CHECK_LT_VAR((DateTimeInUTC() - ts), 1)
		break
	endfor

	CHECK_LT_VAR(i, NUM_REPEATS)
End

Function AE_WorksIndepHeadstage()

	variable row, col, i
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[LABNOTEBOOK_LAYER_COUNT - 1] = 4711
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	CHECK_EQUAL_VAR(numericalValues[0][col][8], 4711)
	WaveStats/Q/RMD=[0][col] numericalValues
	CHECK_EQUAL_VAR(V_numNaNs, 8)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 0)
End

Function AE_OverrideSweepNoAborts()

	variable row, col, i
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[LABNOTEBOOK_LAYER_COUNT - 1] = 4711

	try
		ED_AddEntryToLabnotebook(device, key, values, overrideSweepNo = Inf)
		FAIL()
	catch
		PASS()
	endtry

	try
		ED_AddEntryToLabnotebook(device, key, values, overrideSweepNo = -1)
		FAIL()
	catch
		PASS()
	endtry
End

Function AE_OverrideSweepNoWorks()

	variable row, col, i
	string unit, unitRef, tolerance, toleranceRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values = NaN
	values[LABNOTEBOOK_LAYER_COUNT - 1] = 4711
	ED_AddEntryToLabnotebook(device, key, values, overrideSweepNo = 1234)

	WAVE/T numericalKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:numericalKeys
	WAVE   numericalValues = root:MIES:LabNoteBook:ITC18USB:Device0:numericalValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key numericalKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key numericalKeys
	col = floor(V_Value / DimSize(numericalKeys, ROWS))
	row = V_Value - col * DimSize(numericalKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = numericalKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = numericalKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	CHECK_EQUAL_VAR(numericalValues[0][col][8], 4711)
	WaveStats/Q/RMD=[0][col] numericalValues
	CHECK_EQUAL_VAR(V_numNaNs, 8)

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(numericalValues[0][0][0], 1234)
End

Function ATE_TextWorks1()

	variable row, col, i
	string unit, unitRef, tolerance, toleranceRef, str, strRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/T/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values
	strRef    = "4711"
	values[0] = strRef
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T textualKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:textualKeys
	WAVE/T textualValues = root:MIES:LabNoteBook:ITC18USB:Device0:textualValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key textualKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key textualKeys
	col = floor(V_Value / DimSize(textualKeys, ROWS))
	row = V_Value - col * DimSize(textualKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = textualKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = textualKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	str = textualValues[0][col][0]
	CHECK_EQUAL_STR(str, strRef)
	CHECK_EQUAL_STR(str, strRef)
	for(i = 1; i < 9; i += 1)
		str = textualValues[0][col][i]
		CHECK_EMPTY_STR(str)
	endfor

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(str2num(textualValues[0][0][0]), 0)
End

Function AE_TextWorksIndepHeadstage()

	variable row, col, i
	string unit, unitRef, tolerance, toleranceRef, str, strRef
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/T/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values
	strRef                              = "4711"
	values[LABNOTEBOOK_LAYER_COUNT - 1] = strRef
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T textualKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:textualKeys
	WAVE/T textualValues = root:MIES:LabNoteBook:ITC18USB:Device0:textualValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key textualKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key textualKeys
	col = floor(V_Value / DimSize(textualKeys, ROWS))
	row = V_Value - col * DimSize(textualKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = textualKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = textualKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	str = textualValues[0][col][8]
	CHECK_EQUAL_STR(str, strRef)
	for(i = 0; i < 8; i += 1)
		str = textualValues[0][col][i]
		CHECK_EMPTY_STR(str)
	endfor

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(str2num(textualValues[0][0][0]), 0)
End

Function AE_TextHasCorrectTimeStamps()

	variable row, col, ts, i
	string key = "someKey"

	for(i = 0; i < NUM_REPEATS; i += 1)
		KillOrMoveToTrashPath("root:MIES:LabNoteBook")

		Make/T/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values
		values[LABNOTEBOOK_LAYER_COUNT - 1] = "4711"
		ED_AddEntryToLabnotebook(device, key, values)

		WAVE/T textualKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:textualKeys
		WAVE/T textualValues = root:MIES:LabNoteBook:ITC18USB:Device0:textualValues

		// key is added with prefix, so there is no full match
		FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key textualKeys
		CHECK_EQUAL_VAR(V_Value, -1)

		FindValue/TEXT=key textualKeys
		col = floor(V_Value / DimSize(textualKeys, ROWS))
		row = V_Value - col * DimSize(textualKeys, ROWS)
		CHECK_EQUAL_VAR(row, 0)
		CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

		ts = str2num(textualValues[0][1][0])

		// entry has timestamp with full resolution
		// but by accident this could be an integer
		if(IsInteger(ts))
			continue
		endif

		// and at most 1s old
		CHECK_LT_VAR((DateTimeHighPrec() - ts), 1)

		// same for UTC variant
		ts = str2num(textualValues[0][2][0])

		if(IsInteger(ts))
			continue
		endif

		CHECK_LT_VAR((DateTimeInUTC() - ts), 1)
		break
	endfor

	CHECK_LT_VAR(i, NUM_REPEATS)
End

Function AE_NormalizesEOLs()

	variable row, col, i
	string unit, unitRef, tolerance, toleranceRef, str, strRef, normalizedStr
	string key = "someKey"

	unitRef      = ""
	toleranceRef = LABNOTEBOOK_NO_TOLERANCE

	Make/T/FREE/N=(LABNOTEBOOK_LAYER_COUNT) values
	strRef                              = "123\r456\r\n"
	values[LABNOTEBOOK_LAYER_COUNT - 1] = strRef
	ED_AddEntryToLabnotebook(device, key, values)

	WAVE/T textualKeys   = root:MIES:LabNoteBook:ITC18USB:Device0:textualKeys
	WAVE/T textualValues = root:MIES:LabNoteBook:ITC18USB:Device0:textualValues

	// key is added with prefix, so there is no full match
	FindValue/TXOP=(TXOP_WHOLE_ELEM)/TEXT=key textualKeys
	CHECK_EQUAL_VAR(V_Value, -1)

	FindValue/TEXT=key textualKeys
	col = floor(V_Value / DimSize(textualKeys, ROWS))
	row = V_Value - col * DimSize(textualKeys, ROWS)
	CHECK_EQUAL_VAR(row, 0)
	CHECK_EQUAL_VAR(col, INITIAL_KEY_WAVE_COL_COUNT)

	unit = textualKeys[1][col]
	CHECK_EQUAL_STR(unit, unitRef)

	tolerance = textualKeys[2][col]
	CHECK_EQUAL_STR(tolerance, toleranceRef)

	// entry can be found
	str           = textualValues[0][col][8]
	normalizedStr = "123\n456\n"
	CHECK_EQUAL_STR(str, normalizedStr)
	for(i = 0; i < 8; i += 1)
		str = textualValues[0][col][i]
		CHECK_EMPTY_STR(str)
	endfor

	// inserted under correct sweep number
	CHECK_EQUAL_VAR(str2num(textualValues[0][0][0]), 0)
End

/// END ED_AddEntryToLabnotebook
/// @}

/// BEGIN AFH_GetListOfAnalysisParams
/// @{

Function/S AnaFunc_WrongSep_GetParams()

	return "param1;param2"
End

Function/S AnaFunc_1_GetParams()

	return "param1"
End

Function/S AnaFunc_WithType_GetParams()

	return "param1:variable"
End

Function/S AnaFunc_WithOptionals_GetParams()

	return "param1,[optParam1],param2,[optParam2]"
End

Function AGLAP_MissingFunc()

	string expected = ""
	string actual   = AFH_GetListOfAnalysisParams("I_DONT_EXIST", REQUIRED_PARAMS)

	CHECK_EQUAL_STR(expected, actual)
End

Function AGLAP_WrongSeparator()

	try
		AFH_GetListOfAnalysisParams("AnaFunc_WrongSep", REQUIRED_PARAMS)
		FAIL()
	catch
		PASS()
	endtry

	try
		AFH_GetListOfAnalysisParams("AnaFunc_WrongSep", OPTIONAL_PARAMS)
		FAIL()
	catch
		PASS()
	endtry
End

Function AGLAP_InvalidMode()

	try
		AFH_GetListOfAnalysisParams("AnaFunc_1", 4)
		FAIL()
	catch
		PASS()
	endtry
End

Function AGLAP_Works1()

	string expected, actual

	expected = "param1,"
	actual   = AFH_GetListOfAnalysisParams("AnaFunc_1", REQUIRED_PARAMS)

	CHECK_EQUAL_STR(expected, actual)

	expected = ""
	actual   = AFH_GetListOfAnalysisParams("AnaFunc_1", OPTIONAL_PARAMS)

	CHECK_EQUAL_STR(expected, actual)
End

Function AGLAP_WorksWithType()

	string expected, actual

	expected = "param1,param2,"
	actual   = AFH_GetListOfAnalysisParams("AnaFunc_WithOptionals", REQUIRED_PARAMS)

	CHECK_EQUAL_STR(expected, actual)

	expected = "optParam1,optParam2,"
	actual   = AFH_GetListOfAnalysisParams("AnaFunc_WithOptionals", OPTIONAL_PARAMS)

	expected = "param1,optParam1,param2,optParam2"
	actual   = AFH_GetListOfAnalysisParams("AnaFunc_WithOptionals", REQUIRED_PARAMS | OPTIONAL_PARAMS)

	CHECK_EQUAL_STR(expected, actual)
End

Function AIPP_Works()

	string params = "param1,param2:string"

	CHECK(AFH_IsParameterPresent("param1", params))
	CHECK(AFH_IsParameterPresent("param2", params))
	CHECK(AFH_IsParameterPresent("Param2", params))
	CHECK(!AFH_IsParameterPresent("param3", params))
End

/// END AFH_GetListOfAnalysisParams
/// @}

/// BEGIN PSQ_SearchForSpikesIncrementally
/// @{

// UTF_TD_GENERATOR DataGenerators#SpikeSearchNumbersOfSpikes
static Function SpikeSearchIncrementally([variable var])

	variable numberOfSpikesReq, acquiredEnd, numFoundRef, numFound, spikeStart, last, index
	variable headstage = 1
	variable first     = 20
	variable step      = 7.5

	numberOfSpikesReq = var

	// AD baseline with a spike of two points, whose first point is the end of a step, so that the box smoothing of
	// its rising edge differs as long as the next point is not acquired, and with spikes of 1 ms, where a step ends
	// shortly after the rising edge of the spike at 49.94 ms, so that the next step searches it again, and another
	// step ends at the rising edge of the spike at 80 ms
	Make/FREE/D/N=10000 ad = -60
	SetScale/P x, 0, 0.02, "ms", ad
	index                = ScaleToIndex(ad, first + 3 * step, ROWS)
	ad[index, index + 1] = 100
	Make/FREE/D spikeStarts = {49.94, 80, 120, 160}
	for(spikeStart : spikeStarts)
		ad[ScaleToIndex(ad, spikeStart, ROWS), ScaleToIndex(ad, spikeStart + 1, ROWS)] = 20
	endfor
	last = IndexToScale(ad, DimSize(ad, ROWS) - 1, ROWS)

	// state of a new sweep, see DC_Configure()
	KillOrMoveToTrash(wv = GetAnalysisFuncSpikeSearchState(device))
	KillOrMoveToTrash(wv = GetAnalysisFuncSpikeSearchPositions(device))

	// one search over all data after the sweep
	[WAVE state, WAVE positions] = MIES_PSQ#PSQ_PrepareSpikeSearchState(device, headstage, PSQ_RAMP, first, PSQ_SPIKE_LEVEL, numberOfSpikesReq)
	numFoundRef                  = MIES_PSQ#PSQ_SearchForSpikesIncrementally(ad, state, positions, headstage, first, last, PSQ_SPIKE_LEVEL, numberOfSpikesReq)
	CHECK_EQUAL_VAR(numFoundRef, min(numberOfSpikesReq, DimSize(spikeStarts, ROWS) + 1))
	Duplicate/FREE/R=[0, numFoundRef - 1][headstage] positions, positionsRef

	// the same data acquired step by step in the next sweep, before which DC_Configure() clears the state
	KillOrMoveToTrash(wv = state)
	KillOrMoveToTrash(wv = positions)
	[WAVE state, WAVE positions] = MIES_PSQ#PSQ_PrepareSpikeSearchState(device, headstage, PSQ_RAMP, first, PSQ_SPIKE_LEVEL, numberOfSpikesReq)

	// nothing acquired at fifo position zero, nothing to search up to the start and too few points after the start
	Make/FREE/D acquiredEnds = {-DimDelta(ad, ROWS), 0, first, first + DimDelta(ad, ROWS), first + 2 * DimDelta(ad, ROWS), first + 4 * DimDelta(ad, ROWS)}
	for(acquiredEnd : acquiredEnds)
		Duplicate/FREE ad, acquired
		if(acquiredEnd < 0)
			acquired[] = NaN
		else
			acquired[ScaleToIndex(acquired, acquiredEnd, ROWS) + 1, Inf] = NaN
		endif

		numFound = MIES_PSQ#PSQ_SearchForSpikesIncrementally(acquired, state, positions, headstage, first, min(last, acquiredEnd - DimDelta(acquired, ROWS)), PSQ_SPIKE_LEVEL, numberOfSpikesReq)
		CHECK_NO_RTE()
		CHECK_EQUAL_VAR(numFound, 0)
		CHECK_EQUAL_VAR(state[headstage][%SearchedUntil], NaN)
	endfor

	for(acquiredEnd = first + step; acquiredEnd < last; acquiredEnd += step)
		Duplicate/FREE ad, acquired
		acquired[ScaleToIndex(acquired, acquiredEnd, ROWS) + 1, Inf] = NaN

		numFound = MIES_PSQ#PSQ_SearchForSpikesIncrementally(acquired, state, positions, headstage, first, min(last, acquiredEnd - DimDelta(acquired, ROWS)), PSQ_SPIKE_LEVEL, numberOfSpikesReq)
		if(numFound >= numberOfSpikesReq)
			break
		endif
	endfor

	CHECK_EQUAL_VAR(numFound, numFoundRef)
	Duplicate/FREE/R=[0, numFound - 1][headstage] positions, positionsIncremental
	CHECK_EQUAL_WAVES(positionsIncremental, positionsRef, mode = WAVE_DATA)
End

static Function SpikeSearchIncrementallyNonVC()

	variable acquiredEnd, numFound, spikeStart, last
	variable headstage = 1
	variable first     = 20
	variable step      = 7.5
	variable level     = 0

	// AD baseline with spikes of 1 ms, a step ends shortly after the rising edge of the spike at 49.94 ms, so that the
	// next step searches it again, and another step ends at the rising edge of the spike at 80 ms
	Make/FREE/D/N=10000 ad = -60
	SetScale/P x, 0, 0.02, "ms", ad
	Make/FREE/D spikeStarts = {49.94, 80, 120, 160}
	for(spikeStart : spikeStarts)
		ad[ScaleToIndex(ad, spikeStart, ROWS), ScaleToIndex(ad, spikeStart + 1, ROWS)] = 20
	endfor
	last = IndexToScale(ad, DimSize(ad, ROWS) - 1, ROWS)

	// one search over all data
	Duplicate/FREE/R=(first, last) ad, chunk
	WAVE positionsRef = PA_SpikePositionsForNonVC(chunk, level)
	CHECK_EQUAL_VAR(DimSize(positionsRef, ROWS), DimSize(spikeStarts, ROWS))

	// the same data acquired step by step during the sweep, before which DC_Configure() clears the state
	KillOrMoveToTrash(wv = GetAnalysisFuncSpikeSearchState(device))
	KillOrMoveToTrash(wv = GetAnalysisFuncSpikeSearchPositions(device))
	[WAVE state, WAVE positions] = MIES_PSQ#PSQ_PrepareSpikeSearchState(device, headstage, PSQ_CHIRP, first, level, Inf)

	for(acquiredEnd = first + step; acquiredEnd < last; acquiredEnd += step)
		Duplicate/FREE ad, acquired
		acquired[ScaleToIndex(acquired, acquiredEnd, ROWS) + 1, Inf] = NaN

		numFound = MIES_PSQ#PSQ_SearchForSpikesIncrementallyNonVC(acquired, state, positions, headstage, first, acquiredEnd - DimDelta(acquired, ROWS), level)
		CHECK_NO_RTE()
	endfor

	// all data acquired
	numFound = MIES_PSQ#PSQ_SearchForSpikesIncrementallyNonVC(ad, state, positions, headstage, first, last, level)

	CHECK_EQUAL_VAR(numFound, DimSize(positionsRef, ROWS))
	Duplicate/FREE/R=[0, numFound - 1][headstage] positions, positionsIncremental
	Redimension/N=(-1, 0) positionsIncremental
	CHECK_EQUAL_WAVES(positionsIncremental, positionsRef, mode = WAVE_DATA)
End

// UTF_TD_GENERATOR DataGenerators#SpikeSearchShortChunks
static Function SpikeSearchIncrementallyNonVCShortChunk([WAVE wv])

	variable last, i, numFound
	variable headstage   = 1
	variable first       = 20
	variable acquiredEnd = 50
	variable level       = 0

	// AD baseline with the parts above the level in the chunk after acquiredEnd
	Make/FREE/D/N=10000 ad = -60
	SetScale/P x, 0, 0.02, "ms", ad
	for(i = 1; i < DimSize(wv, ROWS); i += 2)
		ad[ScaleToIndex(ad, acquiredEnd + wv[i], ROWS), ScaleToIndex(ad, acquiredEnd + wv[i + 1], ROWS)] = 20
	endfor
	last = acquiredEnd + wv[0]

	// one search over all data
	Duplicate/FREE/R=(first, last) ad, chunk
	WAVE positionsRef = PA_SpikePositionsForNonVC(chunk, level)
	CHECK_EQUAL_VAR(DimSize(positionsRef, ROWS), 1)

	// the data up to acquiredEnd acquired during the sweep, before which DC_Configure() clears the state
	KillOrMoveToTrash(wv = GetAnalysisFuncSpikeSearchState(device))
	KillOrMoveToTrash(wv = GetAnalysisFuncSpikeSearchPositions(device))
	[WAVE state, WAVE positions] = MIES_PSQ#PSQ_PrepareSpikeSearchState(device, headstage, PSQ_CHIRP, first, level, Inf)

	Duplicate/FREE ad, acquired
	acquired[ScaleToIndex(acquired, acquiredEnd, ROWS) + 1, Inf] = NaN
	numFound                                                     = MIES_PSQ#PSQ_SearchForSpikesIncrementallyNonVC(acquired, state, positions, headstage, first, acquiredEnd, level)
	CHECK_EQUAL_VAR(numFound, 0)

	// the short last chunk, the position differs by rounding as the chunk starts elsewhere
	numFound = MIES_PSQ#PSQ_SearchForSpikesIncrementallyNonVC(ad, state, positions, headstage, first, last, level)

	CHECK_EQUAL_VAR(numFound, 1)
	CHECK_CLOSE_VAR(positions[0][headstage], positionsRef[0])
End

/// END PSQ_SearchForSpikesIncrementally
/// @}

/// BEGIN AFH_GetHeadstageFromActiveADC
/// @{

Function HFAA_ChecksArgs()

	try
		AFH_GetHeadstageFromActiveADC({1}, 0)
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) statusADC = NaN

	try
		AFH_GetHeadstageFromActiveADC(statusADC, -1)
		FAIL()
	catch
		PASS()
	endtry

	try
		AFH_GetHeadstageFromActiveADC(statusADC, NUM_AD_CHANNELS)
		FAIL()
	catch
		PASS()
	endtry

	try
		AFH_GetHeadstageFromActiveADC(statusADC, 1.5)
		FAIL()
	catch
		PASS()
	endtry
End

Function HFAA_Works()

	Make/FREE/N=(LABNOTEBOOK_LAYER_COUNT) statusADC = NaN

	statusADC[2] = 3
	statusADC[7] = 0

	CHECK_EQUAL_VAR(AFH_GetHeadstageFromActiveADC(statusADC, 0), 2)
	CHECK_EQUAL_VAR(AFH_GetHeadstageFromActiveADC(statusADC, 1), 7)
	CHECK_EQUAL_VAR(AFH_GetHeadstageFromActiveADC(statusADC, 2), NaN)
End

/// END AFH_GetHeadstageFromActiveADC
/// @}

/// BEGIN PSQ_DeterminePulseDurationFinder
/// @{

// UTF_TD_GENERATOR DataGenerators#PulseDurationCases
static Function PulseDurationFinder([WAVE wv])

	variable type, expected, headstage

	type      = GetNumberFromWaveNote(wv, "type")
	expected  = GetNumberFromWaveNote(wv, "expected")
	headstage = 1

	Make/FREE/D/N=(NUM_HEADSTAGES) statusHS
	statusHS[headstage] = 1
	Make/FREE/WAVE/N=(NUM_HEADSTAGES) allSingleDA
	allSingleDA[headstage] = wv

	WAVE durations = PSQ_DeterminePulseDurationFinder(statusHS, allSingleDA, type, 20)

	if(expected == PSQ_PULSE_DURATION_NOT_FOUND)
		CHECK_EQUAL_VAR(durations[headstage], PSQ_PULSE_DURATION_NOT_FOUND)
	else
		CHECK_CLOSE_VAR(durations[headstage], expected, tol = 0.1)
	endif

	// inactive headstages
	durations[headstage] = NaN
	CHECK_EQUAL_VAR(HasOneValidEntry(durations), 0)
End

/// END PSQ_DeterminePulseDurationFinder
/// @}

/// BEGIN PSQ_CreateTestpulseEpochsImpl
/// @{

/// @brief Create a stimset with a baseline, `numTestPulses` test pulse like shapes of three epochs each and a baseline
///
/// The pulse of the test pulse `i` has the amplitude `10 * (i + 1)`.
static Function/S CreateTestpulseLikeStimset(variable numTestPulses)

	variable i, numEpochs, epochOfTP, tpIndex, duration, amplitude
	string setName

	numEpochs = numTestPulses * 3 + 2
	setName   = ST_CreateStimSet("TestpulseLike", CHANNEL_TYPE_DAC)
	ST_SetStimsetParameter(setName, "Total number of epochs", var = numEpochs)
	ST_SetStimsetParameter(setName, "Total number of steps", var = 1)

	for(i = 0; i < numEpochs; i += 1)
		if(i == 0 || i == (numEpochs - 1))
			duration  = TPLIKE_BASELINE
			amplitude = 0
		else
			tpIndex   = trunc((i - 1) / 3)
			epochOfTP = mod(i - 1, 3)
			duration  = (epochOfTP == 1) ? TPLIKE_PULSE : TPLIKE_PULSE_BASELINE
			amplitude = (epochOfTP == 1) ? (10 * (tpIndex + 1)) : 0
		endif

		ST_SetStimsetParameter(setName, "Type of Epoch " + num2str(i), var = EPOCH_TYPE_SQUARE_PULSE)
		ST_SetStimsetParameter(setName, "Duration", epochIndex = i, var = duration)
		ST_SetStimsetParameter(setName, "Amplitude", epochIndex = i, var = amplitude)
	endfor

	return setName
End

// UTF_TD_GENERATOR DataGenerators#NumbersOfTestpulses
static Function TestpulseLikeEpochs([variable var])

	variable numTestPulses, i, ret, pulseStart
	string setName, shortName

	numTestPulses = var
	setName       = CreateTestpulseLikeStimset(numTestPulses)

	WAVE/T epochWave = GetEpochsWaveAsFree()
	ret = PSQ_CreateTestpulseEpochsImpl(epochWave, 0, setName, 0, 1, numTestPulses)
	CHECK_EQUAL_VAR(ret, 0)

	Make/FREE/D/N=0 numericalValues
	Make/FREE/T/N=0 textualValues

	for(i = 0; i < numTestPulses; i += 1)
		sprintf shortName, "%sTP%d_P", EPOCH_SHORTNAME_USER_PREFIX, i
		WAVE/Z/T epoch = EP_GetEpochs(numericalValues, textualValues, NaN, XOP_CHANNEL_TYPE_DAC, 0, shortName, epochsWave = epochWave)
		REQUIRE_WAVE(epoch, TEXT_WAVE)

		pulseStart = TPLIKE_BASELINE + i * (2 * TPLIKE_PULSE_BASELINE + TPLIKE_PULSE) + TPLIKE_PULSE_BASELINE
		CHECK_CLOSE_VAR(str2num(epoch[0][EPOCH_COL_STARTTIME]) * ONE_TO_MILLI, pulseStart)
		CHECK_CLOSE_VAR(str2num(epoch[0][EPOCH_COL_ENDTIME]) * ONE_TO_MILLI, pulseStart + TPLIKE_PULSE)
		CHECK_EQUAL_VAR(NumberByKey("Amplitude", epoch[0][EPOCH_COL_TAGS], "=", ";"), 10 * (i + 1))
	endfor
End

/// END PSQ_CreateTestpulseEpochsImpl
/// @}

static Function AddRheobaseSweep(variable sweepNo, variable setQC, variable pulseDuration, variable spikeDetected)

	string key

	key = CreateAnaFuncLBNKey(PSQ_RHEOBASE, PSQ_FMT_LBN_SET_PASS)
	ED_AddEntryToLabnotebook(device, key, {NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN, setQC}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)

	key = CreateAnaFuncLBNKey(PSQ_RHEOBASE, PSQ_FMT_LBN_PULSE_DUR)
	ED_AddEntryToLabnotebook(device, key, {pulseDuration, NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN}, unit = "ms", overrideSweepNo = sweepNo)

	key = CreateAnaFuncLBNKey(PSQ_RHEOBASE, PSQ_FMT_LBN_SPIKE_DETECT)
	ED_AddEntryToLabnotebook(device, key, {spikeDetected, NaN, NaN, NaN, NaN, NaN, NaN, NaN, NaN}, unit = LABNOTEBOOK_BINARY_UNIT, overrideSweepNo = sweepNo)

	// every sweep is its own SCI
	Make/FREE/D/N=(1, 1, LABNOTEBOOK_LAYER_COUNT) values = NaN
	Make/T/FREE/N=(3, 1, 1) keys

	values[0][0][0] = GetUniqueInteger()
	keys[0][0][0]   = STIMSET_ACQ_CYCLE_ID_KEY
	keys[2][0][0]   = "1"

	ED_AddEntriesToLabnotebook(values, keys, sweepNo, device, DATA_ACQUISITION_MODE)
End

static Function LastPassingLongRheobaseSweepAfterShortPulse()

	variable sweepNo

	AddRheobaseSweep(0, 1, 1000, 1)
	AddRheobaseSweep(1, 0, 1000, 1)
	// newer passing SCI with too short pulses
	AddRheobaseSweep(2, 1, 3, 1)

	sweepNo = MIES_PSQ#PSQ_GetLastPassingLongRHSweep(device, 0, 500)
	CHECK_EQUAL_VAR(sweepNo, 0)
End
