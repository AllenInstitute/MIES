#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = UTILSTEST_WAVEHANDLING

/// Count entry of the stimset `a`, e.g. `a (1)` or `a (C1)`
static StrConstant RTWE1D_COUNT_REGEXP = "^\\Qa\\E \\(C?[[:digit:]]+\\)$"

/// EnsureLargeEnoughWave
/// @{

Function ELE_AbortsWOWave()

	try
		EnsureLargeEnoughWave($"")
		FAIL()
	catch
		PASS()
	endtry
End

Function ELE_AbortsInvalidDim()

	try
		Make/FREE wv
		EnsureLargeEnoughWave(wv, dimension = -1)
		FAIL()
	catch
		PASS()
	endtry
End

Function ELE_HasMinimumSize()

	Make/FREE/N=0 wv
	EnsureLargeEnoughWave(wv)
	CHECK_GT_VAR(DimSize(wv, ROWS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 0)
End

Function ELE_InitsToZero()

	Make/FREE/N=0 wv
	EnsureLargeEnoughWave(wv)
	CHECK_EQUAL_VAR(WaveMax(wv), 0)
	CHECK_EQUAL_VAR(WaveMin(wv), 0)
End

Function ELE_KeepsExistingData()

	Make/FREE/N=(1, 2) wv
	wv[0][0] = 4711
	EnsureLargeEnoughWave(wv)
	CHECK_EQUAL_VAR(wv[0], 4711)
	CHECK_EQUAL_VAR(Sum(wv), 4711) // others default to zero
End

Function ELE_HandlesCustomInitVal()

	Make/FREE/N=0 wv
	EnsureLargeEnoughWave(wv, initialValue = NaN)
	WaveStats/M=2/Q wv
	CHECK_EQUAL_VAR(V_npnts, 0)
End

Function ELE_HandlesCustomInitValCol()

	Make/FREE/N=(1, 2, 3) wv = NaN
	EnsureLargeEnoughWave(wv, dimension = COLS, initialValue = NaN)
	WaveStats/M=2/Q wv
	CHECK_EQUAL_VAR(V_npnts, 0)
End

Function ELE_WorksForColsAsWell()

	Make/FREE/N=1 wv
	EnsureLargeEnoughWave(wv, dimension = COLS)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 1)
	CHECK_GT_VAR(DimSize(wv, COLS), 0)
End

Function ELE_MinimumSize1()

	Make/FREE/N=100 wv
	EnsureLargeEnoughWave(wv, indexShouldExist = 1)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 100)
End

Function ELE_MinimumSize2()

	Make/FREE/N=100 wv
	EnsureLargeEnoughWave(wv, indexShouldExist = 100)
	CHECK_GT_VAR(DimSize(wv, ROWS), 100)
End

Function ELE_KeepsMinimumWaveSize1()

	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv
	Duplicate/FREE wv, refWave
	EnsureLargeEnoughWave(wv)
	CHECK_EQUAL_WAVES(wv, refWave)
End

Function ELE_KeepsMinimumWaveSize2()

	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv
	Duplicate/FREE wv, refWave
	EnsureLargeEnoughWave(wv, indexShouldExist = 1)
	CHECK_EQUAL_WAVES(wv, refWave)
End

Function ELE_KeepsMinimumWaveSize3()

	// need to check that the index MINIMUM_WAVE_SIZE is now accessible
	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv
	EnsureLargeEnoughWave(wv, indexShouldExist = MINIMUM_WAVE_SIZE)
	CHECK_GT_VAR(DimSize(wv, ROWS), MINIMUM_WAVE_SIZE)
End

Function ELE_Returns1WithCheckMem()

	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv
	CHECK_EQUAL_VAR(EnsureLargeEnoughWave(wv, indexShouldExist = 2^50, checkFreeMemory = 1), 1)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), MINIMUM_WAVE_SIZE)
End

Function ELE_WorksWithPowerOfTwoValue()

	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv
	CHECK_EQUAL_VAR(MINIMUM_WAVE_SIZE, 64)
	EnsureLargeEnoughWave(wv, indexShouldExist = 128)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 256)
End

Function ELE_AbortsWithTooLargeValue()

	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv

	try
		EnsureLargeEnoughWave(wv, indexShouldExist = 2^50); AbortOnRTE
		FAIL()
	catch
		CHECK_RTE(10)
	endtry
End

Function ELE_DoesNothingIfIndexIsGood()

	Make/FREE/N=(1) wv
	EnsurelargeEnoughWave(wv, indexShouldExist = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 1)
End

Function ELE_ResizesGeometrically()

	Make/FREE/N=(MINIMUM_WAVE_SIZE) wv
	EnsurelargeEnoughWave(wv, indexShouldExist = MINIMUM_WAVE_SIZE + 1)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 2 * MINIMUM_WAVE_SIZE)

	EnsurelargeEnoughWave(wv, indexShouldExist = 2 * MINIMUM_WAVE_SIZE + 1)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 4 * MINIMUM_WAVE_SIZE)

	EnsurelargeEnoughWave(wv, indexShouldExist = 9 * MINIMUM_WAVE_SIZE)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 16 * MINIMUM_WAVE_SIZE)
End

Function ELE_WorksWithEmtpyInitialSize()

	Make/FREE/N=(0) wv
	EnsurelargeEnoughWave(wv, indexShouldExist = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), MINIMUM_WAVE_SIZE)
End

/// @}

// GetWaveSize
/// @{

// UTF_TD_GENERATOR DataGenerators#GenerateAllPossibleWaveTypes
Function GWS_Works([WAVE wv])

	CHECK_WAVE(wv, FREE_WAVE)
	CHECK_GT_VAR(GetWaveSize(wv), 0)

	Make/N=1/FREE junkWave
	MultiThread junkWave = GetWaveSize(wv)
	CHECK_GT_VAR(junkWave[0], 0)
End

/// @}

// GetLockState
/// @{

Function GLS_Works()

	Make/FREE data

	CHECK_EQUAL_VAR(GetLockState(data), 0)

	SetWaveLock 1, data
	CHECK_EQUAL_VAR(GetLockState(data), 1)
End

Function GLS_Checks()

	try
		GetLockState($"")
		FAIL()
	catch
		PASS()
	endtry
End

/// @}

/// SetNumberInWaveNote
/// @{

Function SNWN_AbortsOnInvalidWave()

	WAVE/Z wv = $""

	try
		SetNumberInWaveNote(wv, "key", 123)
		FAIL()
	catch
		PASS()
	endtry
End

Function SNWN_AbortsOnInvalidKey()

	Make/FREE wv

	try
		SetNumberInWaveNote(wv, "", 123)
		FAIL()
	catch
		PASS()
	endtry
End

Function SNWN_ComplainsOnEmptyFormat()

	Make/FREE wv

	try
		SetNumberInWaveNote(wv, "key", 123, format = "")
		FAIL()
	catch
		PASS()
	endtry
End

Function SNWN_Works()

	string expected, actual

	Make/FREE wv
	SetNumberInWaveNote(wv, "key", 123)
	expected = "key:123;"
	actual   = note(wv)
	CHECK_EQUAL_STR(expected, actual)
End

Function SNWN_WorksWithNaN()

	string expected, actual

	Make/FREE wv
	SetNumberInWaveNote(wv, "key", NaN)
	expected = "key:NaN;"
	actual   = note(wv)
	CHECK_EQUAL_STR(expected, actual)
End

Function SNWN_LeavesOldEntries()

	string expected, actual, oldEntry

	Make/FREE wv
	// existing entry
	SetNumberInWaveNote(wv, "otherkey", 456)
	oldEntry = note(wv)

	SetNumberInWaveNote(wv, "key", 123)
	expected = oldEntry + "key:123;"
	actual   = note(wv)
	CHECK_EQUAL_STR(expected, actual)
End

Function SNWN_IntegerFormat()

	string expected, actual

	Make/FREE wv
	SetNumberInWaveNote(wv, "key", 123.456, format = "%d")
	expected = "key:123;"
	actual   = note(wv)
	CHECK_EQUAL_STR(expected, actual)
End

Function SNWN_FloatFormat()

	string expected, actual

	Make/FREE wv
	SetNumberInWaveNote(wv, "key", 123.456, format = "%.1f")
	// %f rounds
	expected = "key:123.5;"
	actual   = note(wv)
	CHECK_EQUAL_STR(expected, actual)
End

Function SNWN_FloatFormatWithZeros()

	string expected, actual

	Make/FREE wv
	SetNumberInWaveNote(wv, "key", 123.1, format = "%.06f")
	// %f rounds
	expected = "key:123.100000;"
	actual   = note(wv)
	CHECK_EQUAL_STR(expected, actual)
End

/// @}

/// GetStringFromWaveNote
/// @{

Function GSFWNR_Works()

	string ref, str

	// non-wave ref
	Make/FREE plain
	Note/K plain, "abcd:123"

	ref = "123"
	str = GetStringFromWaveNote(plain, "abcd", recursive = 1)
	CHECK_EQUAL_STR(ref, str)

	// empty wave ref
	Make/WAVE/FREE/N=0 wref
	Note/K wref, "abcd:123"

	ref = "123"
	str = GetStringFromWaveNote(wref, "abcd", recursive = 1)
	CHECK_EQUAL_STR(ref, str)

	// wave ref, matching
	Make/WAVE/FREE/N=2 wref
	wref[] = NewFreeWave(IGOR_TYPE_32BIT_FLOAT, 0)
	Note/K wref, "abcd:123"
	Note/K wref[0], "abcd:123"
	Note/K wref[1], "abcd:123"

	ref = "123"
	str = GetStringFromWaveNote(wref, "abcd", recursive = 1)
	CHECK_EQUAL_STR(ref, str)

	// wave ref 2D, matching
	Make/WAVE/FREE/N=(2, 2) wref
	wref[] = NewFreeWave(IGOR_TYPE_32BIT_FLOAT, 0)
	Note/K wref, "abcd:123"
	Note/K wref[0], "abcd:123"
	Note/K wref[1], "abcd:123"
	Note/K wref[2], "abcd:123"
	Note/K wref[3], "abcd:123"

	ref = "123"
	str = GetStringFromWaveNote(wref, "abcd", recursive = 1)
	CHECK_EQUAL_STR(ref, str)

	// wave ref, not-matching (wref has a different one)
	Make/WAVE/FREE/N=2 wref
	wref[] = NewFreeWave(IGOR_TYPE_32BIT_FLOAT, 0)
	Note/K wref, "abcde:123"
	Note/K wref[0], "abcd:123"
	Note/K wref[1], "abcd:123"

	str = GetStringFromWaveNote(wref, "abcd", recursive = 1)
	CHECK_EMPTY_STR(str)

	// wave ref, not-matching (first contained has a different one)
	Make/WAVE/FREE/N=2 wref
	wref[] = NewFreeWave(IGOR_TYPE_32BIT_FLOAT, 0)
	Note/K wref, "abcd:123"
	Note/K wref[0], "abcde:123"
	Note/K wref[1], "abcd:123"

	str = GetStringFromWaveNote(wref, "abcd", recursive = 1)
	CHECK_EMPTY_STR(str)
End

/// @}

/// SetStringInWaveNote
/// @{

Function SeSt_CheckParams()

	try
		SetStringInWaveNote($"", "abcd", "123")
		FAIL()
	catch
		PASS()
	endtry

	try
		Make/FREE wv
		SetStringInWaveNote(wv, "", "123")
		FAIL()
	catch
		PASS()
	endtry
End

static Function SeSt_CheckParams2()

	string str, ref

	Make/FREE wv
	try
		SetStringInWaveNote(wv, "abcd", "123", keySep = "")
		FAIL()
	catch
		PASS()
	endtry

	try
		Make/FREE wv
		SetStringInWaveNote(wv, "abcd", "123", listSep = "")
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE wv
	SetStringInWaveNote(wv, "abcd", "123", keySep = "?", listSep = "_")
	str = note(wv)
	ref = "abcd?123_"
	CHECK_EQUAL_STR(str, ref)
End

Function SeSt_Works()

	string str, ref

	// adds entry
	Make/FREE plain

	SetStringInWaveNote(plain, "abcd", "123")
	str = note(plain)
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	// overwrites existing entry
	Make/FREE plain
	Note/K plain, "abcd:456;"

	SetStringInWaveNote(plain, "abcd", "123")
	str = note(plain)
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	// wave wref, non-recursive by default
	Make/WAVE/FREE/N=2 wref
	wref[] = NewFreeWave(IGOR_TYPE_32BIT_FLOAT, 0)

	SetStringInWaveNote(wref, "abcd", "123")
	str = note(wref)
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	str = note(wref[0])
	CHECK_EMPTY_STR(str)

	str = note(wref[1])
	CHECK_EMPTY_STR(str)

	// wave wref, recursive but empty
	Make/WAVE/FREE/N=0 wref

	SetStringInWaveNote(wref, "abcd", "123")
	str = note(wref)
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	// wave wref 2D, recursive
	Make/WAVE/FREE/N=(2, 2) wref
	wref[] = NewFreeWave(IGOR_TYPE_32BIT_FLOAT, 0)

	SetStringInWaveNote(wref, "abcd", "123", recursive = 1)

	str = note(wref)
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	str = note(wref[0])
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	str = note(wref[1])
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	str = note(wref[2])
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)

	str = note(wref[3])
	ref = "abcd:123;"
	CHECK_EQUAL_STR(str, ref)
End

/// @}

/// MakeWaveFree
/// @{

static Function MWF_Works()

	WAVE/Z result = MakeWaveFree($"")
	CHECK_WAVE(result, NULL_WAVE)

	Make data
	CHECK_WAVE(data, NORMAL_WAVE)
	WAVE/Z result = MakeWaveFree(data)
	CHECK_WAVE(result, FREE_WAVE)
	CHECK(WaveRefsEqual(data, result))

	Make/FREE data
	CHECK_WAVE(result, FREE_WAVE)
	WAVE/Z result = MakeWaveFree(data)
	CHECK_WAVE(result, FREE_WAVE)
	CHECK(WaveRefsEqual(data, result))

	// check that WM issue #7673 is worked around with wave reference waves

	Make/WAVE dataWave
	dataWave[0] = data
	WAVE/Z/WAVE resultWave = MakeWaveFree(dataWave)
	CHECK_WAVE(resultWave, FREE_WAVE | WAVE_WAVE)

#if IgorVersion() < 10 || (IgorVersion() == 10 && (NumberByKey("BUILD", IgorInfo(0)) < 29915))
	CHECK_EQUAL_WAVES(data, resultWave[0])
#else
	CHECK(WaveRefsEqual(data, resultWave[0]))
#endif
End

/// @}

/// MakeDataFolderFree
/// @{

#if IgorVersion() >= 10

static Function MDF_Works()

	DFREF result = MakeDataFolderFree($"")
	CHECK(!DataFolderExistsDFR(result))

	NewDataFolder folder
	DFREF dfr = folder
	variable/G dfr:var
	CHECK(DataFolderExistsDFR(dfr))
	DFREF result = MakeDataFolderFree(dfr)
	CHECK(IsFreeDataFolder(result))
	CHECK(DataFolderRefsEqual(dfr, result))
	CHECK_EQUAL_STR("var;", VariableList("*", ";", 4, result))

	DFREF dfr = NewFreeDataFolder()
	variable/G dfr:var
	CHECK(DataFolderExistsDFR(dfr))
	CHECK(IsFreeDataFolder(result))
	DFREF result = MakeDataFolderFree(dfr)
	CHECK(IsFreeDataFolder(result))
	CHECK(DataFolderRefsEqual(dfr, result))
	CHECK_EQUAL_STR("var;", VariableList("*", ";", 4, result))
End

#endif

/// @}

/// DeepCopyWaveRefWave
/// @{

static Function TestDeepCopyWaveRefWave()

	variable i
	variable refSize  = 3
	variable dataSize = 2

	Make/FREE/WAVE/N=(refSize) src

	Make/FREE/N=(dataSize, dataSize, dataSize, dataSize) data
	src[] = data

	WAVE/WAVE cpy = DeepCopyWaveRefWave(src)
	CHECK_EQUAL_VAR(DimSize(src, ROWS), refSize)
	for(i = 0; i < dataSize; i += 1)
		CHECK_EQUAL_WAVES(src[i], cpy[i])
		CHECK_EQUAL_VAR(WaveRefsEqual(src[i], cpy[i]), 0)
	endfor

	WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = CHUNKS, index = dataSize - 1)
	CHECK_EQUAL_VAR(DimSize(src, ROWS), refSize)
	Make/FREE/N=(dataSize, dataSize, dataSize) dataRef
	for(i = 0; i < dataSize; i += 1)
		CHECK_EQUAL_WAVES(dataRef, cpy[i])
	endfor

	WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = LAYERS, index = dataSize - 1)
	CHECK_EQUAL_VAR(DimSize(src, ROWS), refSize)
	Make/FREE/N=(dataSize, dataSize, dataSize, dataSize) wv
	Duplicate/FREE/R=[][][dataSize - 1][] wv, dataRef
	for(i = 0; i < dataSize; i += 1)
		CHECK_EQUAL_WAVES(dataRef, cpy[i])
	endfor

	Make/FREE/N=(refSize) indexWave = p
	WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = LAYERS, indexWave = indexWave)
	CHECK_EQUAL_VAR(DimSize(src, ROWS), refSize)
	Make/FREE/N=(dataSize, dataSize, dataSize, dataSize) wv
	Duplicate/FREE/R=[][][0][] wv, dataRef0
	Duplicate/FREE/R=[][][1][] wv, dataRef1
	Duplicate/FREE/R=[][][2][] wv, dataRef2
	CHECK_EQUAL_WAVES(dataRef0, cpy[0])
	CHECK_EQUAL_WAVES(dataRef1, cpy[1])
	CHECK_EQUAL_WAVES(dataRef2, cpy[2])

	Make/FREE/N=(dataSize) data
	src[] = data
	WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = ROWS, index = dataSize - 1)
	CHECK_EQUAL_VAR(DimSize(src, ROWS), refSize)
	Make/FREE/N=(dataSize) wv
	Duplicate/FREE/R=[dataSize - 1][][][] wv, dataRef
	for(i = 0; i < dataSize; i += 1)
		CHECK_EQUAL_WAVES(dataRef, cpy[i])
	endfor

	Make/FREE/N=(0)/WAVE src
	WAVE/WAVE cpy = DeepCopyWaveRefWave(src)
	CHECK_EQUAL_WAVES(src, cpy)

	Make/FREE/N=(1, 2, 3, 4)/WAVE src
	WAVE/WAVE cpy = DeepCopyWaveRefWave(src)
	CHECK_EQUAL_WAVES(src, cpy)

	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = ROWS, index = 0, indexWave = indexWave)
		FAIL()
	catch
		PASS()
	endtry

	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = NaN)
		FAIL()
	catch
		PASS()
	endtry

	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(src, index = 0)
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/N=(refSize + 1) indexWave = p
	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = ROWS, indexWave = indexWave)
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/N=(refSize + 1)/T indexWaveT
	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(src, dimension = ROWS, indexWave = indexWaveT)
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/N=0 invalidSrc0
	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(invalidSrc0)
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/WAVE/N=(1, 1) invalidSrc1
	WAVE/WAVE cpy = DeepCopyWaveRefWave(invalidSrc1)
	CHECK_EQUAL_WAVES(GetWaveDimensions(cpy), {1, 1, 0, 0}, mode = WAVE_DATA)
	CHECK_WAVE(cpy[0], NULL_WAVE)

	Make/FREE/WAVE/N=(1) invalidSrc2
	WAVE/WAVE cpy = DeepCopyWaveRefWave(invalidSrc2)
	CHECK_EQUAL_WAVES(GetWaveDimensions(cpy), {1, 0, 0, 0}, mode = WAVE_DATA)
	CHECK_WAVE(cpy[0], NULL_WAVE)

	WAVE src = $""
	try
		WAVE/WAVE cpy = DeepCopyWaveRefWave(src)
		FAIL()
	catch
		PASS()
	endtry

	// recursive wave ref waves 0 (outside) to 3 (very inside)
	Make/FREE/WAVE/N=1 wvLevel0, wvLevel1, wvLevel2, wvLevel3
	Make/FREE data = p

	wvLevel0[0] = wvLevel1
	wvLevel1[0] = wvLevel2
	wvLevel2[0] = wvLevel3
	wvLevel3[0] = data

	WAVE/WAVE   wvLevel0Cpy = DeepCopyWaveRefWave(wvLevel0)
	WAVE/WAVE   wvLevel1Cpy = wvLevel0Cpy[0]
	WAVE/WAVE   wvLevel2Cpy = wvLevel1Cpy[0]
	WAVE/WAVE   wvLevel3Cpy = wvLevel2Cpy[0]
	WAVE/Z/WAVE dataCpy     = wvLevel3Cpy[0]

	CHECK(!WaveRefsEqual(wvLevel0, wvLevel0Cpy))
	CHECK(!WaveRefsEqual(wvLevel1, wvLevel1Cpy))
	CHECK(!WaveRefsEqual(wvLevel2, wvLevel2Cpy))
	CHECK(!WaveRefsEqual(wvLevel3, wvLevel3Cpy))
	CHECK(!WaveRefsEqual(data, dataCpy))
	CHECK_EQUAL_WAVES(data, dataCpy)
End

/// @}

/// ReduceWaveDimensionality
/// @{

static Function TestReduceWaveDimensionality()

	Make/FREE/N=0 data
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(numpnts(data), 0)

	Make/FREE/N=(1, 1, 1, 1) data
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 0)

	Make/FREE/N=(1, 1, 1, 2) data
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 1)
	CHECK_EQUAL_VAR(DimSize(data, LAYERS), 1)
	CHECK_EQUAL_VAR(DimSize(data, CHUNKS), 2)

	Make/FREE/N=(1, 1, 2, 1) data
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 1)
	CHECK_EQUAL_VAR(DimSize(data, LAYERS), 2)
	CHECK_EQUAL_VAR(DimSize(data, CHUNKS), 0)

	Make/FREE/N=(1, 2, 1, 1) data
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 2)
	CHECK_EQUAL_VAR(DimSize(data, LAYERS), 0)

	Make/FREE/N=(2, 1, 1, 1) data
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 2)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 0)

	Make/FREE/N=(1, 1, 1, 1) data
	ReduceWaveDimensionality(data, minDimension = CHUNKS)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 1)
	CHECK_EQUAL_VAR(DimSize(data, LAYERS), 1)
	CHECK_EQUAL_VAR(DimSize(data, CHUNKS), 0)

	Make/FREE/N=(1, 1, 1, 1) data
	ReduceWaveDimensionality(data, minDimension = LAYERS)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 1)
	CHECK_EQUAL_VAR(DimSize(data, LAYERS), 0)

	Make/FREE/N=(1, 1, 1, 1) data
	ReduceWaveDimensionality(data, minDimension = COLS)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 0)

	Make/FREE/N=(1, 1, 1, 1) data
	ReduceWaveDimensionality(data, minDimension = ROWS)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(data, COLS), 0)

	try
		ReduceWaveDimensionality(data, minDimension = NaN)
		FAIL()
	catch
		PASS()
	endtry

	try
		ReduceWaveDimensionality(data, minDimension = -1)
		FAIL()
	catch
		PASS()
	endtry

	try
		ReduceWaveDimensionality(data, minDimension = 1.5)
		FAIL()
	catch
		PASS()
	endtry

	try
		ReduceWaveDimensionality(data, minDimension = Inf)
		FAIL()
	catch
		PASS()
	endtry

	WAVE data = $""
	ReduceWaveDimensionality(data)
	CHECK_EQUAL_VAR(WaveExists(data), 0)
End

/// @}

// WaveModCountWrapper
/// @{

Function WMCW_ChecksMainThread()

	variable val

	Make/FREE data

	try
		WaveModCountWrapper(data)
		FAIL()
	catch
		PASS()
	endtry
End

#ifndef THREADING_DISABLED

threadsafe Function WMCW_ChecksPreemptiveThreadHelper(WAVE wv)

	try
		WaveModCountWrapper(wv)
		return Inf
	catch
		return 0
	endtry
End

Function WMCW_ChecksPreemptiveThread()

	Make/O data
	Make/FREE junkWave
	MultiThread junkWave = WMCW_ChecksPreemptiveThreadHelper(data)

	WaveStats/Q/M=2 junkWave
	CHECK_EQUAL_VAR(V_numNaNs, 0)
	CHECK_EQUAL_VAR(V_numInfs, 0)
	CHECK_EQUAL_VAR(V_Sum, 0)

	KillWaves/Z data
End

Function WMCW_Works1()

	variable val

	Make/O data
	val   = WaveModCountWrapper(data)
	data += 1
	CHECK_EQUAL_VAR(val + 1, WaveModCountWrapper(data))

	KillWaves/Z data
End

Function WMCW_Works2()

	variable val

	Make/FREE data
	Make/FREE junkWave
	MultiThread junkWave = WaveModCountWrapper(data)

	WaveStats/Q/M=2 junkWave
	CHECK_EQUAL_VAR(V_numNans, DimSize(junkWave, ROWS))
End

#endif // !THREADING_DISABLED

/// @}

/// DeleteWavePoint
/// @{

Function DWP_InvalidWave()

	WAVE/Z wv = $""
	try
		DeleteWavePoint(wv, ROWS, index = 0)
		FAIL()
	catch
		PASS()
	endtry
End

Function DWP_InvalidDim()

	variable i

	Make/FREE/N=1 wv
	Make/FREE/N=4 fDims = {-1, 1, 2, 3, 5, NaN, Inf}

	for(i = 0; i < numpnts(fDims); i += 1)
		try
			DeleteWavePoint(wv, fDims[i], index = 0)
			FAIL()
		catch
			PASS()
		endtry
	endfor
End

Function DWP_InvalidIndex()

	variable i

	Make/FREE/N=1 wv
	Make/FREE/N=4 fInd = {-1, 2, NaN, Inf}

	for(i = 0; i < numpnts(fInd); i += 1)
		try
			DeleteWavePoint(wv, ROWS, index = fInd[i])
			FAIL()
		catch
			PASS()
		endtry
	endfor
End

static Function DWP_NoArg()

	Make/FREE/N=1 wv
	try
		DeleteWavePoint(wv, ROWS)
		FAIL()
	catch
		PASS()
	endtry
End

static Function DWP_BothArgs()

	Make/FREE/N=1 wv
	try
		DeleteWavePoint(wv, ROWS, index = 0, indices = {0})
		FAIL()
	catch
		PASS()
	endtry
End

static Function DWP_IndicesDontExist()

	Make/FREE/N=1 wv
	try
		DeleteWavePoint(wv, ROWS, indices = $"")
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/N=0 indices
	try
		DeleteWavePoint(wv, ROWS, indices = indices)
		FAIL()
	catch
		PASS()
	endtry
End

static Function DWP_InvalidIndices()

	variable i

	Make/FREE/N=1 wv
	Make/FREE/N=4 fInd = {-1, 2, NaN, Inf}

	try
		DeleteWavePoint(wv, ROWS, index = fInd[i])
		FAIL()
	catch
		PASS()
	endtry
End

Function DWP_DeleteFromEmpty()

	variable i

	Make/FREE/N=0 wv

	try
		DeleteWavePoint(wv, ROWS, index = 0)
		FAIL()
	catch
		PASS()
	endtry
End

Function DWP_Check1D()

	Make/FREE/N=3 wv = {0, 1, 2}
	DeleteWavePoint(wv, ROWS, index = 1)
	CHECK_EQUAL_WAVES(wv, {0, 2})
	DeleteWavePoint(wv, ROWS, index = 1)
	CHECK_EQUAL_WAVES(wv, {0})
	DeleteWavePoint(wv, ROWS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 0)
End

static Function DWP_Check1DIndices()

	Make/FREE/N=3 wv = {0, 1, 2}
	DeleteWavePoint(wv, ROWS, indices = {1})
	CHECK_EQUAL_WAVES(wv, {0, 2})
	DeleteWavePoint(wv, ROWS, indices = {1})
	CHECK_EQUAL_WAVES(wv, {0})
	DeleteWavePoint(wv, ROWS, indices = {0})
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 0)

	Make/FREE/N=3 wv = {0, 1, 2}
	DeleteWavePoint(wv, ROWS, indices = {0, 1})
	CHECK_EQUAL_WAVES(wv, {2})
End

Function DWP_Check2D()

	Make/FREE/N=(3, 3) wv
	wv = p + DimSize(wv, COLS) * q
	DeleteWavePoint(wv, ROWS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{0, 2}, {3, 5}, {6, 8}})
	DeleteWavePoint(wv, ROWS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{0}, {3}, {6}})
	DeleteWavePoint(wv, ROWS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 3)

	Make/FREE/N=(3, 3) wv
	wv = p + DimSize(wv, COLS) * q
	DeleteWavePoint(wv, COLS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{0, 1, 2}, {6, 7, 8}})
	DeleteWavePoint(wv, COLS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{0, 1, 2}})
	DeleteWavePoint(wv, COLS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 0)
End

Function DWP_Check3D()

	Make/FREE/N=(3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r
	DeleteWavePoint(wv, ROWS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{{0, 2}, {3, 5}, {6, 8}}, {{9, 11}, {12, 14}, {15, 17}}, {{18, 20}, {21, 23}, {24, 26}}})
	DeleteWavePoint(wv, ROWS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{{0}, {3}, {6}}, {{9}, {12}, {15}}, {{18}, {21}, {24}}})
	DeleteWavePoint(wv, ROWS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 3)

	Make/FREE/N=(3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r
	DeleteWavePoint(wv, COLS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{{0, 1, 2}, {6, 7, 8}}, {{9, 10, 11}, {15, 16, 17}}, {{18, 19, 20}, {24, 25, 26}}})
	DeleteWavePoint(wv, COLS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{{0, 1, 2}}, {{9, 10, 11}}, {{18, 19, 20}}})
	DeleteWavePoint(wv, COLS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 3)

	Make/FREE/N=(3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r
	DeleteWavePoint(wv, LAYERS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{{0, 1, 2}, {3, 4, 5}, {6, 7, 8}}, {{18, 19, 20}, {21, 22, 23}, {24, 25, 26}}})
	DeleteWavePoint(wv, LAYERS, index = 1)
	CHECK_EQUAL_WAVES(wv, {{{0, 1, 2}, {3, 4, 5}, {6, 7, 8}}})
	DeleteWavePoint(wv, LAYERS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 0)
End

Function DWP_Check4D()

	Make/FREE/N=(3, 3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r + +DimSize(wv, COLS) * DimSize(wv, LAYERS) * DimSize(wv, CHUNKS) * s

	DeleteWavePoint(wv, ROWS, index = 1)
	Make/FREE/N=(2, 3, 3, 3) comp
	comp[][][][0] = {{{0, 2}, {3, 5}, {6, 8}}, {{9, 11}, {12, 14}, {15, 17}}, {{18, 20}, {21, 23}, {24, 26}}}
	comp[][][][1] = {{{27, 29}, {30, 32}, {33, 35}}, {{36, 38}, {39, 41}, {42, 44}}, {{45, 47}, {48, 50}, {51, 53}}}
	comp[][][][2] = {{{54, 56}, {57, 59}, {60, 62}}, {{63, 65}, {66, 68}, {69, 71}}, {{72, 74}, {75, 77}, {78, 80}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, ROWS, index = 1)
	Make/FREE/N=(1, 3, 3, 3) comp
	comp[][][][0] = {{{0}, {3}, {6}}, {{9}, {12}, {15}}, {{18}, {21}, {24}}}
	comp[][][][1] = {{{27}, {30}, {33}}, {{36}, {39}, {42}}, {{45}, {48}, {51}}}
	comp[][][][2] = {{{54}, {57}, {60}}, {{63}, {66}, {69}}, {{72}, {75}, {78}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, ROWS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, CHUNKS), 3)

	Make/FREE/N=(3, 3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r + +DimSize(wv, COLS) * DimSize(wv, LAYERS) * DimSize(wv, CHUNKS) * s

	DeleteWavePoint(wv, COLS, index = 1)
	Make/FREE/N=(3, 2, 3, 3) comp
	comp[][][][0] = {{{0, 1, 2}, {6, 7, 8}}, {{9, 10, 11}, {15, 16, 17}}, {{18, 19, 20}, {24, 25, 26}}}
	comp[][][][1] = {{{27, 28, 29}, {33, 34, 35}}, {{36, 37, 38}, {42, 43, 44}}, {{45, 46, 47}, {51, 52, 53}}}
	comp[][][][2] = {{{54, 55, 56}, {60, 61, 62}}, {{63, 64, 65}, {69, 70, 71}}, {{72, 73, 74}, {78, 79, 80}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, COLS, index = 1)
	Make/FREE/N=(3, 1, 3, 3) comp
	comp[][][][0] = {{{0, 1, 2}}, {{9, 10, 11}}, {{18, 19, 20}}}
	comp[][][][1] = {{{27, 28, 29}}, {{36, 37, 38}}, {{45, 46, 47}}}
	comp[][][][2] = {{{54, 55, 56}}, {{63, 64, 65}}, {{72, 73, 74}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, COLS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, CHUNKS), 3)

	Make/FREE/N=(3, 3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r + +DimSize(wv, COLS) * DimSize(wv, LAYERS) * DimSize(wv, CHUNKS) * s

	DeleteWavePoint(wv, LAYERS, index = 1)
	Make/FREE/N=(3, 3, 2, 3) comp
	comp[][][][0] = {{{0, 1, 2}, {3, 4, 5}, {6, 7, 8}}, {{18, 19, 20}, {21, 22, 23}, {24, 25, 26}}}
	comp[][][][1] = {{{27, 28, 29}, {30, 31, 32}, {33, 34, 35}}, {{45, 46, 47}, {48, 49, 50}, {51, 52, 53}}}
	comp[][][][2] = {{{54, 55, 56}, {57, 58, 59}, {60, 61, 62}}, {{72, 73, 74}, {75, 76, 77}, {78, 79, 80}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, LAYERS, index = 1)
	Make/FREE/N=(3, 3, 1, 3) comp
	comp[][][][0] = {{{0, 1, 2}, {3, 4, 5}, {6, 7, 8}}}
	comp[][][][1] = {{{27, 28, 29}, {30, 31, 32}, {33, 34, 35}}}
	comp[][][][2] = {{{54, 55, 56}, {57, 58, 59}, {60, 61, 62}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, LAYERS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 0)
	CHECK_EQUAL_VAR(DimSize(wv, CHUNKS), 3)

	Make/FREE/N=(3, 3, 3, 3) wv
	wv = p + DimSize(wv, COLS) * q + DimSize(wv, COLS) * DimSize(wv, LAYERS) * r + +DimSize(wv, COLS) * DimSize(wv, LAYERS) * DimSize(wv, CHUNKS) * s

	DeleteWavePoint(wv, CHUNKS, index = 1)
	Make/FREE/N=(3, 3, 3, 2) comp
	comp[][][][0] = {{{0, 1, 2}, {3, 4, 5}, {6, 7, 8}}, {{9, 10, 11}, {12, 13, 14}, {15, 16, 17}}, {{18, 19, 20}, {21, 22, 23}, {24, 25, 26}}}
	comp[][][][1] = {{{54, 55, 56}, {57, 58, 59}, {60, 61, 62}}, {{63, 64, 65}, {66, 67, 68}, {69, 70, 71}}, {{72, 73, 74}, {75, 76, 77}, {78, 79, 80}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, CHUNKS, index = 1)
	Make/FREE/N=(3, 3, 3, 1) comp
	comp[][][][0] = {{{0, 1, 2}, {3, 4, 5}, {6, 7, 8}}, {{9, 10, 11}, {12, 13, 14}, {15, 16, 17}}, {{18, 19, 20}, {21, 22, 23}, {24, 25, 26}}}
	CHECK_EQUAL_WAVES(wv, comp)

	DeleteWavePoint(wv, CHUNKS, index = 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 3)
	CHECK_EQUAL_VAR(DimSize(wv, CHUNKS), 0)
End

/// @}

/// SelectWave
/// @{

// UTF_TD_GENERATOR DataGenerators#SW_TrueValues
Function SW_WorksWithTrue([variable var])

	Make/FREE a, b
	WAVE/Z trueWave = SelectWave(var, a, b)
	CHECK_WAVE(trueWave, FREE_WAVE)
	CHECK(WaveRefsEqual(trueWave, b))
End

// UTF_TD_GENERATOR DataGenerators#SW_FalseValues
Function SW_WorksWithFalse([variable var])

	Make/FREE a, b
	WAVE/Z falseWave = SelectWave(var, a, b)
	CHECK_WAVE(falseWave, FREE_WAVE)
	CHECK(WaveRefsEqual(falseWave, a))
End

/// @}

/// RemoveUnusedRows
/// @{

Function RUR_WorksWithRandomWave()

	Make/FREE wv

	WAVE ret = RemoveUnusedRows(wv)
	CHECK(WaveRefsEqual(ret, wv))
End

Function RUR_ChecksNote1()

	Make/FREE wv
	SetNumberInWaveNote(wv, NOTE_INDEX, -1)

	try
		RemoveUnusedRows(wv)
		FAIL()
	catch
		PASS()
	endtry
End

Function RUR_ChecksNote2()

	Make/FREE wv
	SetNumberInWaveNote(wv, NOTE_INDEX, Inf)

	try
		RemoveUnusedRows(wv)
		FAIL()
	catch
		PASS()
	endtry
End

Function RUR_ReturnsAlwaysAWave()

	Make/FREE wv
	SetNumberInWaveNote(wv, NOTE_INDEX, 0)

	WAVE dup = RemoveUnusedRows(wv)
	CHECK_EQUAL_WAVES(dup, {0}, mode = WAVE_DATA | WAVE_DATA_TYPE | DIMENSION_SIZES)
End

Function RUR_Works()

	Make/FREE/N=(10, 3, 2) wv
	SetNumberInWaveNote(wv, NOTE_INDEX, 4)

	WAVE dup = RemoveUnusedRows(wv)

	WAVE dims = GetWaveDimensions(dup)
	CHECK_EQUAL_WAVES(dims, {4, 3, 2, 0}, mode = WAVE_DATA)
	CHECK(!WaveRefsEqual(wv, dup))
End

/// @}

// ZapNaNs
/// @{

Function ZN_AbortsWithInvalidWaveInput()

	try
		Make/FREE/T wv
		ZapNaNs(wv)
		FAIL()
	catch
		PASS()
	endtry
End

Function ZN_EmptyToNull()

	Make/FREE/N=0 wv
	WAVE/Z reduced = ZapNaNs(wv)
	CHECK_WAVE(reduced, NULL_WAVE)
End

Function ZN_AllNaNToNull()

	Make/FREE/N=2 wv = {NaN, NaN}
	WAVE/Z reduced = ZapNaNs(wv)
	CHECK_WAVE(reduced, NULL_WAVE)
End

Function ZN_RemovesNaNs()

	Make/FREE wv = {NaN, Inf, 1}
	WAVE/Z reduced = ZapNaNs(wv)
	CHECK_EQUAL_WAVES(reduced, {Inf, 1})
End

// UTF_TD_GENERATOR DataGenerators#OnOff
static Function ZN_AbortsWith2D([variable var])

	Make/FREE wv = {{NaN, 2}, {Inf, 1}}

	try
		ZapNaNs(wv, dontDuplicate = var)
		FAIL()
	catch
		PASS()
	endtry
End

static Function ZN_KeepsInputByDefault()

	Make/FREE wv = {NaN, Inf, 1}
	WAVE/Z reduced = ZapNaNs(wv)
	CHECK_EQUAL_VAR(WaveRefsEqual(reduced, wv), 0)
	CHECK_EQUAL_WAVES(wv, {NaN, Inf, 1})
End

static Function ZN_DontDuplicateRemovesNaNsInPlace()

	Make/FREE wv = {NaN, Inf, 1}
	WAVE/Z reduced = ZapNaNs(wv, dontDuplicate = 1)
	CHECK_EQUAL_VAR(WaveRefsEqual(reduced, wv), 1)
	CHECK_EQUAL_WAVES(reduced, {Inf, 1})
End

// UTF_TD_GENERATOR DataGenerators#OnOff
static Function ZN_AllNaNOrEmptyToNull([variable var])

	Make/FREE/N=2 wv = {NaN, NaN}
	WAVE/Z reduced = ZapNaNs(wv, dontDuplicate = var)
	CHECK_WAVE(reduced, NULL_WAVE)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), var ? 0 : 2)

	Make/FREE/N=0 wv
	WAVE/Z reduced = ZapNaNs(wv, dontDuplicate = var)
	CHECK_WAVE(reduced, NULL_WAVE)
End

/// @}

/// ChangeFreeWaveName
/// @{

Function CFW_ChecksParameters()

	Make perm

	try
		ChangeFreeWaveName(perm, "abcd")
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE free

	try
		ChangeFreeWaveName(free, "")
		FAIL()
	catch
		PASS()
	endtry

	try
		ChangeFreeWaveName(free, "123")
		FAIL()
	catch
		PASS()
	endtry

	Make/FREE/WAVE wref
	try
		ChangeFreeWaveName(wref, "123")
		FAIL()
	catch
		PASS()
	endtry

	KillWaves/Z perm
End

Function CFW_Works1()

	string str, expected

	Make/FREE=1 wv
	CHECK_WAVE(wv, FREE_WAVE)

	expected = "wv"
	str      = NameOfWave(wv)
	CHECK_EQUAL_STR(str, expected)

	ChangeFreeWaveName(wv, "abcd")

	expected = "abcd"
	str      = NameOfWave(wv)
	CHECK_EQUAL_STR(str, expected)
End

/// @}

/// ZapNullRefs
/// @{

static Function TestZapNullRefs()

	try
		Make/FREE/T wvText
		ZapNullRefs(wvText)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// empty
	Make/FREE/WAVE/N=0 wv
	WAVE/WAVE result = ZapNullRefs(wv)
	CHECK_WAVE(result, NULL_WAVE)

	// only nulls
	Make/FREE/WAVE wv
	WAVE/WAVE result = ZapNullRefs(wv)
	CHECK_WAVE(result, NULL_WAVE)

	// removes nulls and keeps order
	Make/FREE a, b
	Make/FREE/WAVE/N=3 wv
	wv[0] = a
	wv[2] = b

	WAVE/WAVE result = ZapNullRefs(wv)
	CHECK_WAVE(result, WAVE_WAVE)
	CHECK(WaveRefsEqual(result[0], a))
	CHECK(WaveRefsEqual(result[1], b))
End

/// @}

/// SplitWavesToDimension
/// @{

static Function TestSplitWavesToDimension()

	// bails on invalid wave
	try
		Make/FREE wv
		SplitWavesToDimension(wv)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// bails on invalid sdim parameter
	try
		Make/FREE wvData = {{1, 2}, {3, 4}}
		Make/FREE/WAVE wvRef = {wvData}
		SplitWavesToDimension(wvRef, sdim = MAX_DIMENSION_COUNT + 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// bails on invalid contained wv
	try
		Make/FREE/WAVE wvRef
		SplitWavesToDimension(wvRef)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE wvData1 = {{1, 2}, {3, 4}}
	Make/FREE wvData2 = {5, 6}
	Make/FREE/WAVE wvRef = {wvData1, wvData2}

	WAVE/Z/WAVE result = SplitWavesToDimension(wvRef)
	CHECK_WAVE(result, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(result, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(result, COLS), 0)
	CHECK_EQUAL_WAVES(result[0], {1, 2}, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(result[1], {3, 4}, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(result[2], {5, 6}, mode = WAVE_DATA)

	Make/FREE wvData1 = {{1, 2}, {3, 4}}
	Make/FREE/T wvDataTxt1 = {{"a", "b"}, {"c", "d"}}
	Make/FREE/WAVE wvRef = {wvData1, wvDataTxt1}

	WAVE/Z/WAVE result = SplitWavesToDimension(wvRef)
	CHECK_WAVE(result, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(result, ROWS), 4)
	CHECK_EQUAL_VAR(DimSize(result, COLS), 0)
	CHECK_EQUAL_WAVES(result[0], {1, 2}, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(result[1], {3, 4}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(result[2], {"a", "b"}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(result[3], {"c", "d"}, mode = WAVE_DATA)
End

/// @}

/// FindFirstNaNIndex
/// @{

Function TestFindFirstNaNIndex()

	variable idx

	Make/FREE/I wi
	try
		FindFirstNaNIndex(wi)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE wv
	idx = FindFirstNaNIndex(wv)
	CHECK_EQUAL_VAR(idx, NaN)

	Make/FREE wv
	wv[10,] = NaN
	idx     = FindFirstNaNIndex(wv)
	CHECK_EQUAL_VAR(idx, 10)

	Make/FREE wv
	wv[] = NaN
	idx  = FindFirstNaNIndex(wv)
	CHECK_EQUAL_VAR(idx, 0)
End

/// @}

/// SetDimensionLabelsFromWaveContents
/// @{

static Function TestSetDimensionLabelsFromWaveContents()

	WAVE/ZZ input
	try
		SetDimensionLabelsFromWaveContents(input)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE/N=0 input
	SetDimensionLabelsFromWaveContents(input)
	CHECK_NO_RTE()

	Make/FREE/N=3 input = p
	SetDimensionLabelsFromWaveContents(input)
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 0), "NUM_0")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 1), "NUM_1")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 2), "NUM_2")

	Make/FREE/N=3 input = p
	SetDimensionLabelsFromWaveContents(input, prefix = "N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 0), "N0")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 1), "N1")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 2), "N2")

	Make/FREE/N=3 input = p
	SetDimensionLabelsFromWaveContents(input, suffix = "N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 0), "NUM_0N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 1), "NUM_1N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 2), "NUM_2N")

	Make/FREE/N=3 input = p
	try
		SetDimensionLabelsFromWaveContents(input, prefix = ".")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE/T inputt = {"A", "B", "C"}
	SetDimensionLabelsFromWaveContents(inputt)
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 0), "A")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 1), "B")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 2), "C")

	Make/FREE/T inputt = {"A", "B", "C"}
	SetDimensionLabelsFromWaveContents(inputt, prefix = "H")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 0), "HA")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 1), "HB")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 2), "HC")

	Make/FREE/T inputt = {"A", "B", "C"}
	SetDimensionLabelsFromWaveContents(inputt, suffix = "H")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 0), "AH")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 1), "BH")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 2), "CH")

	Make/FREE/N=3 input = p / 2
	SetDimensionLabelsFromWaveContents(input, prefix = "B", suffix = "N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 0), "B0N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 1), "B1N")
	CHECK_EQUAL_STR(GetDimLabel(input, ROWS, 2), "B1N")

	Make/FREE/N=3 input = p
	try
		SetDimensionLabelsFromWaveContents(input, suffix = ".")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE/T inputt = {"A", "A", "C"}
	try
		SetDimensionLabelsFromWaveContents(inputt, strict = 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE/T inputt = {"A", "A", "."}
	try
		SetDimensionLabelsFromWaveContents(inputt, strict = 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE input = {0, 0, 1}
	try
		SetDimensionLabelsFromWaveContents(input, strict = 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	try
		SetDimensionLabelsFromWaveContents(input, strict = 1, cleanup = 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	Make/FREE/T inputt = {"A", "B", " "}
	SetDimensionLabelsFromWaveContents(inputt, prefix = ".", suffix = ":", cleanup = 1)
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 0), "X_A_")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 1), "X_B_")
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 2), "X___")

	Make/FREE/T inputt = {""}
	SetDimensionLabelsFromWaveContents(inputt, cleanup = 1)
	CHECK_EQUAL_STR(GetDimLabel(inputt, ROWS, 0), "X")
End

/// @}

/// DuplicateWaveAndKeepTargetRef
/// @{

static Function TestDuplicateWaveAndKeepTargetRef()

	Make/FREE wv
	Make/FREE/WAVE wvRef
	try
		DuplicateWaveAndKeepTargetRef(wv, $"")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	try
		DuplicateWaveAndKeepTargetRef($"", wv)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	try
		DuplicateWaveAndKeepTargetRef(wvRef, wv)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	DFREF dfr = GetDataFolderDFR()

	Make/N=0 dfr:tgt/WAVE=tgt
	Make/FREE/N=10 src
	src[] = p + q + r + s
	SetScale/P x, 0, 2, "unit", src
	SetDimLabel ROWS, 0, DIMLABEL, src
	note src, "wavenote"
	DuplicateWaveAndKeepTargetRef(src, tgt)
	CHECK_EQUAL_WAVES(src, tgt)
	WAVE afterTgt = dfr:tgt
	CHECK(WaveRefsEqual(tgt, afterTgt))

	Make/O/N=0 dfr:tgt/WAVE=tgt
	WAVE origTgt = tgt
	Redimension/N=(10, 10) src
	src[] = p + q + r + s
	DuplicateWaveAndKeepTargetRef(src, tgt)
	CHECK_EQUAL_WAVES(src, tgt)
	CHECK(WaveRefsEqual(tgt, origtgt))

	Make/O/N=0 dfr:tgt/WAVE=tgt
	Redimension/N=(10, 10, 10) src
	src[] = p + q + r + s
	DuplicateWaveAndKeepTargetRef(src, tgt)
	CHECK_EQUAL_WAVES(src, tgt)
	WAVE afterTgt = dfr:tgt
	CHECK(WaveRefsEqual(tgt, afterTgt))

	Make/O/N=0 dfr:tgt/WAVE=tgt
	Redimension/N=(10, 10, 10, 10) src
	src[] = p + q + r + s
	DuplicateWaveAndKeepTargetRef(src, tgt)
	CHECK_EQUAL_WAVES(src, tgt)
	WAVE afterTgt = dfr:tgt
	CHECK(WaveRefsEqual(tgt, afterTgt))

	Make/O/N=0 dfr:tgt/WAVE=tgt
	Redimension/N=0 src
	DuplicateWaveAndKeepTargetRef(src, tgt)
	CHECK_EQUAL_WAVES(src, tgt)
	WAVE afterTgt = dfr:tgt
	CHECK(WaveRefsEqual(tgt, afterTgt))

	Make/T/N=0 dfr:tgtT/WAVE=tgtT
	Make/FREE/T/N=(10) srcT
	srcT[] = num2istr(p)
	SetScale/P x, 0, 2, "unit", srcT
	SetDimLabel ROWS, 0, DIMLABEL, srcT
	note srcT, "wavenote"
	Redimension/N=10 srcT
	DuplicateWaveAndKeepTargetRef(srcT, tgtT)
	CHECK_EQUAL_WAVES(srcT, tgtT)
	WAVE/T afterTgtT = dfr:tgtT
	CHECK(WaveRefsEqual(tgtT, afterTgtT))

	Make/DF/N=0 dfr:tgtDF/WAVE=tgtDF
	Make/FREE/DF/N=(10) srcDF
	srcDF[] = GetDataFolderDFR()
	SetScale/P x, 0, 2, "unit", srcDF
	SetDimLabel ROWS, 0, DIMLABEL, srcDF
	note srcDF, "wavenote"
	Redimension/N=10 srcDF
	DuplicateWaveAndKeepTargetRef(srcDF, tgtDF)
	CHECK_EQUAL_WAVES(srcDF, tgtDF)
	WAVE/DF afterTgtDF = dfr:tgtDF
	CHECK(WaveRefsEqual(tgtDF, afterTgtDF))

	Make/WAVE/N=0 dfr:tgtWR/WAVE=tgtWR
	WAVE/WAVE origTgtWR = tgtWR
	Make/FREE/WAVE/N=(10) srcWR
	srcWR[] = tgtWR
	SetScale/P x, 0, 2, "unit", srcWR
	SetDimLabel ROWS, 0, DIMLABEL, srcWR
	note srcWR, "wavenote"
	Redimension/N=10 srcWR
	DuplicateWaveAndKeepTargetRef(srcWR, tgtWR)
	CHECK_EQUAL_WAVES(srcWR, tgtWR)
	WAVE/WAVE afterTgtWR = dfr:tgtWR
	CHECK(WaveRefsEqual(tgtWR, afterTgtWR))

	KillWaves/Z tgt, tgtT, tgtDF, tgtWR
End

/// @}

/// SearchForDuplicates
/// @{

Function SFD_AbortsWithNull()

	try
		SearchForDuplicates($"")
		FAIL()
	catch
		PASS()
	endtry
End

Function SFD_WorksWithEmptyWave()

	Make/FREE/N=0 data
	CHECK(!SearchForDuplicates(data))
End

Function SFD_WorksWithSingleEntryWave()

	Make/FREE/N=1 data = 0
	CHECK(!SearchForDuplicates(data))
End

Function SFD_Works()

	Make/FREE data = {0, 1, 2, 4, 5, 0}
	CHECK(SearchForDuplicates(data))
End

/// @}

/// FindNeighbourWithPredicate
/// @{

static Function FND_Works()

	FUNCREF FindNeighbourPrototype pred   = EqualValuesOrBothNaN
	WAVE/Z                         result = FindNeighbourWithPredicate({1}, pred)
	CHECK_WAVE(result, NULL_WAVE)

	Make/FREE/N=0 emptyWave
	WAVE/Z result = FindNeighbourWithPredicate(emptyWave, pred)
	CHECK_WAVE(result, NULL_WAVE)

	// no duplicates
	WAVE/Z result = FindNeighbourWithPredicate({1, 2}, pred)
	CHECK_WAVE(result, NULL_WAVE)

	// duplicates but not neighbouring
	WAVE/Z result = FindNeighbourWithPredicate({1, 2, 1}, pred)
	CHECK_WAVE(result, NULL_WAVE)

	// easy neighbouring
	WAVE/Z result = FindNeighbourWithPredicate({1, 1}, pred)
	CHECK_EQUAL_WAVES(result, {1}, mode = WAVE_DATA)

	// different predicate
	WAVE/Z result = FindNeighbourWithPredicate({1, -1}, LargerEqualValuesOrBothNaN)
	CHECK_EQUAL_WAVES(result, {1}, mode = WAVE_DATA)

	// neighbouring chains
	WAVE/Z result = FindNeighbourWithPredicate({1, 1, 1, 1, 1, 2, 2, 2, 2, 2}, pred)
	CHECK_EQUAL_WAVES(result, {1, 2, 3, 4, 6, 7, 8, 9}, mode = WAVE_DATA)

	// complex neighbouring
	WAVE/Z result = FindNeighbourWithPredicate({1, 1, 2, 3, 4, 5, 5, 5, 6, 7, 7, 7}, pred)
	CHECK_EQUAL_WAVES(result, {1, 6, 7, 10, 11}, mode = WAVE_DATA)

	// non-finite values
	WAVE/Z result = FindNeighbourWithPredicate({1, NaN, NaN, Inf, -Inf, Inf, Inf, 2}, pred)
	CHECK_EQUAL_WAVES(result, {2, 6}, mode = WAVE_DATA)
End

/// @}

/// MoveWaveWithOverwrite
/// @{

Function MWWO_RequiresPermanentDestWave()

	Make/FREE dest, src

	try
		MoveWaveWithOverwrite(dest, src)
		FAIL()
	catch
		PASS()
	endtry
End

Function MWWO_RequiresDistinctWaves()

	Make wv

	try
		MoveWaveWithOverwrite(wv, wv)
		FAIL()
	catch
		PASS()
	endtry

	KillWaves/Z wv
End

Function MWWO_Works()

	Make dest = p
	Make src = 0

	MoveWaveWithOverwrite(dest, src)

	WAVE dest
	CHECK_EQUAL_VAR(Sum(dest), 0)
	WAVE/Z src
	CHECK_WAVE(src, NULL_WAVE)

	KillWaves/Z dest, src
End

Function MWWO_WorksWithFreeSource()

	Make dest = p
	Make/FREE src = 0

	MoveWaveWithOverwrite(dest, src)

	WAVE dest
	CHECK_EQUAL_VAR(Sum(dest), 0)
	WAVE/Z src
	CHECK_WAVE(src, NULL_WAVE)

	KillWaves/Z dest
End

Function MWWO_HandlesLockedDest()

	Make dest = p
	Make src = 0

	Display dest

	MoveWaveWithOverwrite(dest, src)

	WAVE dest
	CHECK_EQUAL_VAR(Sum(dest), 0)
	WAVE/Z src
	CHECK_WAVE(src, NULL_WAVE)

	KillWindow/Z $S_name
	KillWaves/Z dest, src
End

Function MWWO_ReturnsNewRef()

	string path

	Make dest = p
	Make src = 0

	path = GetWavesDataFolder(dest, 2)
	WAVE newDest = MoveWaveWithOverwrite(dest, src)

	CHECK_WAVE(newDest, NORMAL_WAVE)
	CHECK_EQUAL_STR(path, GetWavesDataFolder(newDest, 2))

	WAVE dest
	CHECK_EQUAL_VAR(Sum(dest), 0)
	WAVE src
	CHECK_WAVE(src, NULL_WAVE)

	KillWaves/Z dest, src
End

Function MWWO_RecursiveWorks()

	Make/WAVE/N=2 dest
	Make/D dest0 = p
	Make/D dest1 = 2 * p

	dest[0] = dest0
	dest[1] = dest1

	Make/WAVE/N=2 src
	Make src0 = -1
	Make src1 = -2

	src[0] = src0
	src[1] = src1

	MoveWaveWithOverwrite(dest, src, recursive = 1)

	// now we have the waves referenced in src
	// at the same locations as they were in dest
	WAVE/Z src, src0, src1
	CHECK_WAVE(src, NULL_WAVE)
	CHECK_WAVE(src0, NULL_WAVE)
	CHECK_WAVE(src1, NULL_WAVE)

	WAVE/Z dest, dest0, dest1
	CHECK_WAVE(dest, WAVE_WAVE | NORMAL_WAVE)
	CHECK_WAVE(dest0, NORMAL_WAVE, minorType = FLOAT_WAVE)
	CHECK_WAVE(dest1, NORMAL_WAVE, minorType = FLOAT_WAVE)

	CHECK_EQUAL_VAR(Sum(dest0), -128)
	CHECK_EQUAL_VAR(Sum(dest1), -256)

	KillWaves/Z dest, dest0, dest1, src, src0, src1
End

/// @}

/// ZeroWaveImpl
/// @{

Function ZWI_Works1()

	variable numRows = 0

	Make/N=(numRows)/FREE wv
	ZeroWaveImpl(wv)
	CHECK_WAVE(wv, NUMERIC_WAVE, minorType = FLOAT_WAVE)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), numRows)
End

Function ZWI_Works2()

	variable numRows = 5

	Make/N=(numRows)/FREE wv = {1, 2, 3, 4, -5}
	ZeroWaveImpl(wv)
	CHECK_WAVE(wv, NUMERIC_WAVE, minorType = FLOAT_WAVE)
	CHECK_EQUAL_WAVES(wv, {0, 1, 2, 3, -6})
End

Function ZWI_Works3()

	variable numRows = 5

	Make/N=(numRows)/FREE wv = {-1, 2, 3, 4, -5}
	ZeroWaveImpl(wv)
	CHECK_WAVE(wv, NUMERIC_WAVE, minorType = FLOAT_WAVE)
	CHECK_EQUAL_WAVES(wv, {0, 3, 4, 5, -4})
End

/// @}

/// GetWaveDimensions
/// @{

Function GWD_ChecksParam()

	try
		GetWaveDimensions($"")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry
End

Function GWD_Works()

	Make/FREE/N=0 wv
	WAVE sizes = GetWaveDimensions(wv)
	CHECK_EQUAL_WAVES(sizes, {0, 0, 0, 0}, mode = WAVE_DATA)

	Make/FREE/N=(1, 2, 3, 4) wv
	WAVE sizes = GetWaveDimensions(wv)
	CHECK_EQUAL_WAVES(sizes, {1, 2, 3, 4}, mode = WAVE_DATA)

	Make/FREE/N=(1, 2, 0, 4) wv
	WAVE sizes = GetWaveDimensions(wv)
	CHECK_EQUAL_WAVES(sizes, {1, 2, 0, 4}, mode = WAVE_DATA)
End

/// @}

/// WaveTypeToStringXXX
/// @{

Function WTSZero()

	string result

	Make/FREE/T text
	Make/FREE/DF dfr
	Make/FREE/WAVE wvRef

	result = WaveTypeToStringSelectorZero(WaveType(text, 0))
	CHECK_EQUAL_STR(result, "non-numeric (text, wave ref, dfref)")

	result = WaveTypeToStringSelectorZero(WaveType(dfr, 0))
	CHECK_EQUAL_STR(result, "non-numeric (text, wave ref, dfref)")

	result = WaveTypeToStringSelectorZero(WaveType(wvRef, 0))
	CHECK_EQUAL_STR(result, "non-numeric (text, wave ref, dfref)")

	Make/FREE/R SPFloat
	result = WaveTypeToStringSelectorZero(WaveType(SPFloat, 0))
	CHECK_EQUAL_STR(result, "32-bit float")

	Make/FREE/D FPFloat
	result = WaveTypeToStringSelectorZero(WaveType(FPFloat, 0))
	CHECK_EQUAL_STR(result, "64-bit float")

	Make/FREE/B X_8bitInt
	result = WaveTypeToStringSelectorZero(WaveType(X_8bitInt, 0))
	CHECK_EQUAL_STR(result, "8-bit int")

	Make/FREE/B/U X_8bitUInt
	result = WaveTypeToStringSelectorZero(WaveType(X_8bitUInt, 0))
	CHECK_EQUAL_STR(result, "8-bit int unsigned")

	Make/FREE/W X_16bitInt
	result = WaveTypeToStringSelectorZero(WaveType(X_16bitInt, 0))
	CHECK_EQUAL_STR(result, "16-bit int")

	Make/FREE/W/U X_16bitUInt
	result = WaveTypeToStringSelectorZero(WaveType(X_16bitUInt, 0))
	CHECK_EQUAL_STR(result, "16-bit int unsigned")

	Make/FREE/I X_32bitInt
	result = WaveTypeToStringSelectorZero(WaveType(X_32bitInt, 0))
	CHECK_EQUAL_STR(result, "32-bit int")

	Make/FREE/I/U X_32bitUInt
	result = WaveTypeToStringSelectorZero(WaveType(X_32bitUInt, 0))
	CHECK_EQUAL_STR(result, "32-bit int unsigned")

	Make/FREE/L X_64bitInt
	result = WaveTypeToStringSelectorZero(WaveType(X_64bitInt, 0))
	CHECK_EQUAL_STR(result, "64-bit int")

	Make/FREE/L/U X_64bitUInt
	result = WaveTypeToStringSelectorZero(WaveType(X_64bitUInt, 0))
	CHECK_EQUAL_STR(result, "64-bit int unsigned")

	Make/FREE/R/C SPFloatComplex
	result = WaveTypeToStringSelectorZero(WaveType(SPFloatComplex, 0))
	CHECK_EQUAL_STR(result, "complex 32-bit float")

	// support partial type information
	result = WaveTypeToStringSelectorZero(IGOR_TYPE_COMPLEX)
	CHECK_EQUAL_STR(result, "complex")

	result = WaveTypeToStringSelectorZero(IGOR_TYPE_UNSIGNED)
	CHECK_EQUAL_STR(result, "unsigned")
End

Function WTSOne()

	string result

	Make/FREE/T text
	Make/FREE/DF dfr
	Make/FREE/WAVE wvRef

	result = WaveTypeToStringSelectorOne(WaveType($"", 1))
	CHECK_EQUAL_STR(result, "null")

	Make/FREE/R floatWave
	result = WaveTypeToStringSelectorOne(WaveType(floatWave, 1))
	CHECK_EQUAL_STR(result, "numeric")

	result = WaveTypeToStringSelectorOne(WaveType(text, 1))
	CHECK_EQUAL_STR(result, "text")

	result = WaveTypeToStringSelectorOne(WaveType(dfr, 1))
	CHECK_EQUAL_STR(result, "datafolder reference")

	result = WaveTypeToStringSelectorOne(WaveType(wvRef, 1))
	CHECK_EQUAL_STR(result, "wave reference")

	try
		WaveTypeToStringSelectorOne(1 << 32)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry
End
/// @}

/// ConcatenateWavesWithNoteIndex
/// @{
Function TestConcat_MissingDest()

	try
		ConcatenateWavesWithNoteIndex($"", $"")
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry
End

Function TestConcat_NoNote()

	try
		Make/FREE dest
		ConcatenateWavesWithNoteIndex(dest, $"")
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry
End

Function TestConcat_UnmatchedTypes0()

	try
		Make/FREE dest
		SetNumberInWaveNote(dest, NOTE_INDEX, 0)

		Make/FREE/T src
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry
End

Function TestConcat_UnmatchedTypes1()

	try
		Make/FREE/D dest
		SetNumberInWaveNote(dest, NOTE_INDEX, 0)

		Make/FREE/R src
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry
End

Function TestConcat_OneDWaves()

	try
		Make/FREE dest
		SetNumberInWaveNote(dest, NOTE_INDEX, 0)

		Make/FREE/N=(1, 1) src
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry

	try
		Make/FREE/N=(1, 1) dest
		SetNumberInWaveNote(dest, NOTE_INDEX, 0)

		Make/FREE src
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry
End

Function TestConcat_NullSrc()

	variable index

	Make/FREE/N=1 dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	index = ConcatenateWavesWithNoteIndex(dest, $"")
	CHECK_EQUAL_VAR(index, 0)
	CHECK_EQUAL_VAR(dest[0], 0)
	CHECK_EQUAL_VAR(DimSize(dest, ROWS), 1)
End

Function TestConcat_EmptySrc()

	variable index

	Make/FREE/N=1 dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE/N=0 src
	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 0)
	CHECK_EQUAL_VAR(dest[0], 0)
	CHECK_EQUAL_VAR(DimSize(dest, ROWS), 1)
End

// UTF_TD_GENERATOR DataGenerators#GetConcatSingleElementWaves
Function TestConcat_AddingSingleElement([WAVE src])

	variable index

	Duplicate/FREE src, dest
	Redimension/N=(1) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 1)

	CHECK_EQUAL_WAVES(dest, src, mode = WAVE_DATA)
	CHECK_EQUAL_VAR(DimSize(dest, ROWS), 1)
End

// UTF_TD_GENERATOR DataGenerators#GetConcatElementWaves2D
Function TestConcat_AddingElements2D([WAVE src])

	variable index

	Duplicate/FREE src, dest
	Redimension/N=(0, 2) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 2)

	CHECK_EQUAL_WAVES(dest, src, mode = WAVE_DATA)
	CHECK_EQUAL_VAR(DimSize(dest, ROWS), 2)
	CHECK_EQUAL_VAR(DimSize(dest, COLS), 2)
End

Function TestConcat_AddingMoreElements()

	variable index

	Make/N=(1)/FREE dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE src = p

	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 128)

	CHECK_EQUAL_WAVES(dest, src, mode = WAVE_DATA)
	CHECK_EQUAL_VAR(DimSize(dest, ROWS), 128)

	// and again
	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 256)
	CHECK_EQUAL_VAR(DimSize(dest, ROWS), 256)

	Duplicate/FREE/R=[0, 127] dest, slice
	CHECK_EQUAL_WAVES(slice, src, mode = WAVE_DATA)

	Duplicate/FREE/R=[128, 255] dest, slice
	CHECK_EQUAL_WAVES(slice, src, mode = WAVE_DATA)
End

Function TestConcat_ChaosDimension()

	Make/FREE/N=1 dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE/N=(1, 1) src
	try
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry

	Make/FREE/N=(0, 1) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE/N=(1, 2) src
	try
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry

	Make/FREE/N=(0, 1, 1) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE/N=(1, 1, 2) src
	try
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry

	Make/FREE/N=(0, 1, 1, 1) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE/N=(1, 1, 1, 2) src
	try
		ConcatenateWavesWithNoteIndex(dest, src)
		FAIL()
	catch
		CHECK_NO_RTE()
		PASS()
	endtry
End

Function TestConcat_SpecialWaveRef1D()

	// This checks if concatenate does NOT apply the {waveWave} syntax
	// (because dest exists as WaveRef wave)
	variable index

	Make/FREE/WAVE/N=(1) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE data
	Make/FREE/WAVE/N=2 src = data

	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 2)

	CHECK_EQUAL_WAVES(dest, src, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(dest[0], data, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(dest[1], data, mode = WAVE_DATA)
End

Function TestConcat_SpecialWaveRef2D()

	variable index, size

	Make/FREE data

	Make/FREE/WAVE/N=(0, 2) dest
	SetNumberInWaveNote(dest, NOTE_INDEX, 0)

	Make/FREE/WAVE/N=(2, 2) src = data

	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 2)
	size = GetNumberFromWaveNote(dest, NOTE_INDEX)
	CHECK_EQUAL_VAR(size, 2)
	CHECK_EQUAL_VAR(DimSize(dest, COLS), 2)
	CHECK_EQUAL_WAVES(dest, src, mode = WAVE_DATA)

	Make/FREE/WAVE/N=(2, 2) dest = data
	SetNumberInWaveNote(dest, NOTE_INDEX, 2)

	Make/FREE/WAVE/N=(2, 2) src = data

	index = ConcatenateWavesWithNoteIndex(dest, src)
	CHECK_EQUAL_VAR(index, 4)
	size = GetNumberFromWaveNote(dest, NOTE_INDEX)
	CHECK_EQUAL_VAR(size, 4)
	CHECK_EQUAL_VAR(DimSize(dest, COLS), 2)

	Make/FREE/WAVE/N=(4, 2) comp = data
	CHECK_EQUAL_WAVES(dest, comp, mode = WAVE_DATA)
End
/// @}

/// HasDimLabels
/// @{
Function TestHasDimlabels()

	WAVE/ZZ nullRef

	CHECK_EQUAL_VAR(HasDimLabels(nullRef, ROWS), 0)

	Make/FREE/N=0 emptyWave
	CHECK_EQUAL_VAR(HasDimLabels(emptyWave, ROWS), 0)

	Make/FREE/N=1 wv
	CHECK_EQUAL_VAR(HasDimLabels(wv, ROWS), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, LAYERS), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS), 0)

	SetDimlabel ROWS, 0, LABEL, wv
	CHECK_EQUAL_VAR(HasDimLabels(wv, ROWS), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS), 0)

	Make/FREE/N=(1, 1, 1, 1) wv
	SetDimlabel ROWS, 0, LABEL, wv
	SetDimlabel COLS, 0, LABEL, wv
	SetDimlabel LAYERS, 0, LABEL, wv
	SetDimlabel CHUNKS, 0, LABEL, wv
	CHECK_EQUAL_VAR(HasDimLabels(wv, ROWS), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, LAYERS), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS), 1)

	Make/FREE/N=(10, 10, 10, 10) wv
	SetDimlabel ROWS, 0, LABEL, wv
	SetDimlabel COLS, 1, LABEL, wv
	SetDimlabel LAYERS, 2, LABEL, wv
	SetDimlabel CHUNKS, 3, LABEL, wv
	CHECK_EQUAL_VAR(HasDimLabels(wv, ROWS), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, ROWS, deep = 2), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS, deep = 1), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS, deep = 2), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, COLS, deep = 3), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, LAYERS), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, LAYERS, deep = 2), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, LAYERS, deep = 3), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, LAYERS, deep = 4), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS, deep = 3), 0)
	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS, deep = 4), 1)
	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS, deep = 5), 1)

	CHECK_EQUAL_VAR(HasDimLabels(wv, CHUNKS, deep = 20), 1)

	Make/FREE/N=1 wv
	SetDimLabel ROWS, -1, LABEL, wv
	CHECK_EQUAL_VAR(HasDimLabels(wv, ROWS), 1)

	try
		HasDimLabels(wv, -1)
	catch
		PASS()
	endtry

	try
		HasDimLabels(wv, 5)
	catch
		PASS()
	endtry

	try
		HasDimLabels(wv, 0.5)
	catch
		PASS()
	endtry

	try
		HasDimLabels(wv, ROWS, deep = 0)
	catch
		PASS()
	endtry

	try
		HasDimLabels(wv, ROWS, deep = Inf)
	catch
		PASS()
	endtry

	try
		HasDimLabels(wv, ROWS, deep = 1.5)
	catch
		PASS()
	endtry

End
/// @}

/// EnsureSmallEnoughWave
/// @{

Function ESE_WorksWithSmallWave()

	Make/FREE/N=(100) wv
	EnsureSmallEnoughWave(wv)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 100)
End

Function ESE_WorksWithMaximumWave()

	Make/FREE/N=(MAXIMUM_WAVE_SIZE) wv
	EnsureSmallEnoughWave(wv)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), MAXIMUM_WAVE_SIZE)
End

Function ESE_TruncatesToMaximumSize()

	Make/FREE/N=(MAXIMUM_WAVE_SIZE + 100) wv
	EnsureSmallEnoughWave(wv)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), MAXIMUM_WAVE_SIZE)
End

Function ESE_WorksWithCustomMaximumSize()

	variable customMax = 100
	Make/FREE/N=(200) wv
	EnsureSmallEnoughWave(wv, maximumSize = customMax)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), customMax)
End

Function ESE_PreservesMultidimensionalStructure()

	Make/FREE/N=(MAXIMUM_WAVE_SIZE + 100, 5, 3) wv
	EnsureSmallEnoughWave(wv)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), MAXIMUM_WAVE_SIZE)
	CHECK_EQUAL_VAR(DimSize(wv, COLS), 5)
	CHECK_EQUAL_VAR(DimSize(wv, LAYERS), 3)
End

/// @}

/// GetSizeOfType
/// @{

// UTF_TD_GENERATOR DataGenerators#GetEmptyWavesOfAllTypes
Function GST_ReturnsCorrectSize([WAVE wv])

	variable expectedSize
	variable type = WaveType(wv)

	// Text, wave reference, and datafolder reference waves
	if(type == 0)
		expectedSize = 8 // pointer size
		// Complex waves
	elseif(type & IGOR_TYPE_COMPLEX)
		if(type & IGOR_TYPE_32BIT_FLOAT)
			expectedSize = 8 // single precision complex
		else
			expectedSize = 16 // double precision complex
		endif
		// Floating point waves
	elseif(type & IGOR_TYPE_32BIT_FLOAT)
		expectedSize = 4
	elseif(type & IGOR_TYPE_64BIT_FLOAT)
		expectedSize = 8
		// Integer waves
	elseif(type & IGOR_TYPE_8BIT_INT)
		expectedSize = 1
	elseif(type & IGOR_TYPE_16BIT_INT)
		expectedSize = 2
	elseif(type & IGOR_TYPE_32BIT_INT)
		expectedSize = 4
	elseif(type & IGOR_TYPE_64BIT_INT)
		expectedSize = 8
	else
		FAIL()
	endif

	CHECK_EQUAL_VAR(GetSizeOfType(wv), expectedSize)
End

/// @}

/// GetNumberFromWaveNote
/// @{

Function GNFWN_AbortsWithMissingWave()

	try
		GetNumberFromWaveNote($"", "key")
		FAIL()
	catch
		PASS()
	endtry
End

Function GNFWN_AbortsWithEmptyKey()

	Make/FREE wv

	try
		GetNumberFromWaveNote(wv, "")
		FAIL()
	catch
		PASS()
	endtry
End

Function GNFWN_ReturnsNaNForMissingKey()

	Make/FREE wv
	Note wv, "key1:123;"
	CHECK_EQUAL_VAR(GetNumberFromWaveNote(wv, "key2"), NaN)
End

Function GNFWN_ReturnsCorrectValue()

	Make/FREE wv
	Note wv, "key1:123;key2:456;"
	CHECK_EQUAL_VAR(GetNumberFromWaveNote(wv, "key1"), 123)
	CHECK_EQUAL_VAR(GetNumberFromWaveNote(wv, "key2"), 456)
End

Function GNFWN_WorksWithFloatingPoint()

	Make/FREE wv
	Note wv, "key:3.14159;"
	CHECK_CLOSE_VAR(GetNumberFromWaveNote(wv, "key"), 3.14159)
End

/// @}

/// AddEntryIntoWaveNoteAsList
/// @{

Function AEINWAL_AbortsWithMissingWave()

	try
		AddEntryIntoWaveNoteAsList($"", "key")
		FAIL()
	catch
		PASS()
	endtry
End

Function AEINWAL_AbortsWithEmptyKey()

	Make/FREE wv

	try
		AddEntryIntoWaveNoteAsList(wv, "")
		FAIL()
	catch
		PASS()
	endtry
End

Function AEINWAL_AbortsWithSemicolonInKey()

	Make/FREE wv

	try
		AddEntryIntoWaveNoteAsList(wv, "key;bad")
		FAIL()
	catch
		PASS()
	endtry
End

Function AEINWAL_AbortsWithSemicolonInString()

	Make/FREE wv

	try
		AddEntryIntoWaveNoteAsList(wv, "key", str = "value;bad")
		FAIL()
	catch
		PASS()
	endtry
End

Function AEINWAL_AbortsWithSemicolonInFormat()

	Make/FREE wv

	try
		AddEntryIntoWaveNoteAsList(wv, "key", var = 123, format = "%d;bad")
		FAIL()
	catch
		PASS()
	endtry
End

Function AEINWAL_AddsKeyOnly()

	Make/FREE wv
	AddEntryIntoWaveNoteAsList(wv, "key1")
	string noteStr = note(wv)
	CHECK_EQUAL_STR(noteStr, "key1;")
End

Function AEINWAL_AddsKeyWithVariable()

	Make/FREE wv
	AddEntryIntoWaveNoteAsList(wv, "key1", var = 123)
	string noteStr = note(wv)
	CHECK_EQUAL_STR(noteStr, "key1 = 123;")
End

Function AEINWAL_AddsKeyWithString()

	Make/FREE wv
	AddEntryIntoWaveNoteAsList(wv, "key1", str = "value")
	string noteStr = note(wv)
	CHECK_EQUAL_STR(noteStr, "key1 = value;")
End

Function AEINWAL_WorksWithCustomFormat()

	Make/FREE wv
	AddEntryIntoWaveNoteAsList(wv, "key1", var = 123.456, format = "%.2f")
	string noteStr = note(wv)
	CHECK_EQUAL_STR(noteStr, "key1 = 123.46;")
End

Function AEINWAL_ReplacesEntry()

	Make/FREE wv
	AddEntryIntoWaveNoteAsList(wv, "key1", var = 123)
	AddEntryIntoWaveNoteAsList(wv, "key1", var = 456, replaceEntry = 1)
	string noteStr = note(wv)
	CHECK_EQUAL_STR(noteStr, "key1 = 456;")
End

Function AEINWAL_WorksWithCarriageReturn()

	Make/FREE wv
	AddEntryIntoWaveNoteAsList(wv, "key1", var = 123, appendCR = 1)
	string noteStr = note(wv)
	CHECK_GE_VAR(strsearch(noteStr, "\r", 0), 0)
End

/// @}

/// HasEntryInWaveNoteList
/// @{

Function HEIWNL_ReturnsFalseForMissingEntry()

	Make/FREE wv
	Note wv, "key1 = value1;"
	CHECK_EQUAL_VAR(HasEntryInWaveNoteList(wv, "key2", "value2"), 0)
End

Function HEIWNL_ReturnsTrueForExistingEntry()

	Make/FREE wv
	Note wv, "key1 = value1;"
	CHECK_EQUAL_VAR(HasEntryInWaveNoteList(wv, "key1", "value1"), 1)
End

Function HEIWNL_WorksWithEmptyValue()

	Make/FREE wv
	Note wv, "key1;"
	CHECK_EQUAL_VAR(HasEntryInWaveNoteList(wv, "key1", ""), 1)
End

Function HEIWNL_IgnoresSpaces()

	Make/FREE wv
	Note wv, "key1=value1;"
	CHECK_EQUAL_VAR(HasEntryInWaveNoteList(wv, "key1", "value1"), 1)

	Note/K wv
	Note wv, "key1  =  value1;"
	CHECK_EQUAL_VAR(HasEntryInWaveNoteList(wv, "key1", "value1"), 1)
End

Function HEIWNL_WorksWithSpacesInValue()

	Make/FREE wv
	Note wv, "key1 = value with spaces;"
	CHECK_EQUAL_VAR(HasEntryInWaveNoteList(wv, "key1", "value with spaces"), 1)
End

/// @}

/// UniqueWaveName
/// @{

Function UWN_AbortsWithEmptyBaseName()

	DFREF dfr = NewFreeDataFolder()

	try
		UniqueWaveName(dfr, "")
		FAIL()
	catch
		PASS()
	endtry
End

Function UWN_AbortsWithInvalidDFRef()

	DFREF dfr = $""

	try
		UniqueWaveName(dfr, "test")
		FAIL()
	catch
		PASS()
	endtry
End

Function UWN_ReturnsUniqueNameInEmptyFolder()

	DFREF  dfr  = NewFreeDataFolder()
	string name = UniqueWaveName(dfr, "test")
	CHECK_EQUAL_STR(name, "test")
End

Function UWN_ReturnsUniqueNameWithExistingWaves()

	DFREF dfr = NewFreeDataFolder()
	Make dfr:test
	string name = UniqueWaveName(dfr, "test")
	CHECK_EQUAL_STR(name, "test0")
End

/// @}

/// DuplicateSubRange
/// @{

Function DSR_AbortsWithMultidimensionalWave()

	Make/FREE/N=(10, 5) wv

	try
		WAVE/Z result = DuplicateSubRange(wv, 0, 5)
		FAIL()
	catch
		PASS()
	endtry
End

Function DSR_ReturnsCorrectSubrange()

	Make/FREE/N=10 wv = p
	WAVE result = DuplicateSubRange(wv, 2, 5)
	CHECK_EQUAL_VAR(DimSize(result, ROWS), 4)
	CHECK_EQUAL_VAR(result[0], 2)
	CHECK_EQUAL_VAR(result[3], 5)
End

Function DSR_WorksWithSingleElement()

	Make/FREE/N=10 wv = p
	WAVE result = DuplicateSubRange(wv, 5, 5)
	CHECK_EQUAL_VAR(DimSize(result, ROWS), 1)
	CHECK_EQUAL_VAR(result[0], 5)
End

Function DSR_WorksWithFullRange()

	Make/FREE/N=10 wv = p
	WAVE result = DuplicateSubRange(wv, 0, 9)
	CHECK_EQUAL_WAVES(result, wv)
End

/// @}

/// GetRowWithSameContent
/// @{

Function GRWSC_AbortsWithMismatchedColumns()

	Make/FREE/T/N=(5, 3) refWave
	Make/FREE/T/N=(5, 2) sourceWave

	try
		GetRowWithSameContent(refWave, sourceWave, 0)
		FAIL()
	catch
		PASS()
	endtry
End

Function GRWSC_ReturnsNaNForNoMatch()

	Make/FREE/T/N=(3, 2) refWave = "ref"
	Make/FREE/T/N=(3, 2) sourceWave = "source"
	CHECK_EQUAL_VAR(GetRowWithSameContent(refWave, sourceWave, 0), NaN)
End

Function GRWSC_FindsMatchingRow()

	Make/FREE/T/N=(3, 2) refWave
	refWave[0][0] = "a"; refWave[0][1] = "b"
	refWave[1][0] = "c"; refWave[1][1] = "d"
	refWave[2][0] = "e"; refWave[2][1] = "f"

	Make/FREE/T/N=(2, 2) sourceWave
	sourceWave[0][0] = "c"; sourceWave[0][1] = "d"
	sourceWave[1][0] = "a"; sourceWave[1][1] = "b"

	CHECK_EQUAL_VAR(GetRowWithSameContent(refWave, sourceWave, 0), 1)
	CHECK_EQUAL_VAR(GetRowWithSameContent(refWave, sourceWave, 1), 0)
End

Function GRWSC_WorksWith2DWaves()

	Make/FREE/T/N=(3, 2) refWave
	refWave[0][0] = "a"; refWave[0][1] = "x"
	refWave[1][0] = "b"; refWave[1][1] = "y"
	refWave[2][0] = "c"; refWave[2][1] = "z"

	Make/FREE/T/N=(2, 2) sourceWave
	sourceWave[0][0] = "b"; sourceWave[0][1] = "y"
	sourceWave[1][0] = "a"; sourceWave[1][1] = "x"

	CHECK_EQUAL_VAR(GetRowWithSameContent(refWave, sourceWave, 0), 1)
	CHECK_EQUAL_VAR(GetRowWithSameContent(refWave, sourceWave, 1), 0)
End

/// @}

/// GetColfromWavewithDimLabel
/// @{

Function GCFWWDL_AbortsWithInvalidLabel()

	Make/FREE/N=(5, 3) wv
	SetDimLabel COLS, 0, col0, wv
	SetDimLabel COLS, 1, col1, wv

	try
		WAVE/Z result = GetColfromWavewithDimLabel(wv, "nonexistent")
		FAIL()
	catch
		PASS()
	endtry
End

Function GCFWWDL_ReturnsCorrectColumn()

	Make/FREE/N=(5, 3) wv
	wv[][0] = 1
	wv[][1] = 2
	wv[][2] = 3
	SetDimLabel COLS, 0, col0, wv
	SetDimLabel COLS, 1, col1, wv
	SetDimLabel COLS, 2, col2, wv

	WAVE result = GetColfromWavewithDimLabel(wv, "col1")
	CHECK_EQUAL_VAR(DimSize(result, ROWS), 5)
	CHECK_EQUAL_VAR(result[0], 2)
End

Function GCFWWDL_Returns1DWave()

	Make/FREE/N=(5, 3) wv
	wv[][1] = p
	SetDimLabel COLS, 1, col1, wv

	WAVE result = GetColfromWavewithDimLabel(wv, "col1")
	CHECK_EQUAL_VAR(DimSize(result, COLS), 0)
	CHECK_EQUAL_VAR(DimSize(result, ROWS), 5)
End

/// @}

/// SetDimensionLabels
/// @{

Function SDL_AbortsWithNegativeStartPos()

	Make/FREE wv

	try
		SetDimensionLabels(wv, "a;b;c", ROWS, startPos = -1)
		FAIL()
	catch
		PASS()
	endtry
End

Function SDL_AbortsWithTooManyLabels()

	Make/FREE/N=3 wv

	try
		SetDimensionLabels(wv, "a;b;c;d;e", ROWS)
		FAIL()
	catch
		PASS()
	endtry
End

Function SDL_SetsRowLabels()

	Make/FREE/N=3 wv
	SetDimensionLabels(wv, "label0;label1;label2", ROWS)
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "label0")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 1), "label1")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 2), "label2")
End

Function SDL_SetsColumnLabels()

	Make/FREE/N=(3, 3) wv
	SetDimensionLabels(wv, "col0;col1;col2", COLS)
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 0), "col0")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 1), "col1")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 2), "col2")
End

Function SDL_WorksWithStartPos()

	Make/FREE/N=5 wv
	SetDimensionLabels(wv, "label2;label3", ROWS, startPos = 2)
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 1), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 2), "label2")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 3), "label3")
End

Function SDL_WorksWithPartialLabels()

	Make/FREE/N=5 wv
	SetDimensionLabels(wv, "a;b", ROWS)
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "a")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 1), "b")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 2), "")
End

Function SDL_WorksWithEmptyList()

	Make/FREE/N=0 wv
	SetDimensionLabels(wv, "", ROWS)
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "")
End

/// @}

/// RemoveAllDimLabels
/// @{

Function RADL_WorksWithUnlabeledWave()

	Make/FREE/N=(3, 3) wv
	RemoveAllDimLabels(wv)
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 0), "")
End

Function RADL_RemovesAllLabels()

	Make/FREE/N=(3, 3) wv
	SetDimLabel ROWS, 0, row0, wv
	SetDimLabel ROWS, 1, row1, wv
	SetDimLabel COLS, 0, col0, wv
	SetDimLabel COLS, 1, col1, wv
	SetDimLabel ROWS, -1, rowDim, wv
	SetDimLabel COLS, -1, colDim, wv

	RemoveAllDimLabels(wv)

	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 1), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 1), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, -1), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, -1), "")
End

Function RADL_WorksWithMultidimensionalWave()

	Make/FREE/N=(2, 2, 2, 2) wv
	SetDimLabel ROWS, 0, r0, wv
	SetDimLabel COLS, 0, c0, wv
	SetDimLabel LAYERS, 0, l0, wv
	SetDimLabel CHUNKS, 0, ch0, wv

	RemoveAllDimLabels(wv)

	CHECK_EQUAL_STR(GetDimLabel(wv, ROWS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, COLS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, LAYERS, 0), "")
	CHECK_EQUAL_STR(GetDimLabel(wv, CHUNKS, 0), "")
End

/// @}

/// MergeTwoWaves
/// @{

Function MTW_AbortsWithDifferentSizes()

	Make/FREE/N=3 wv1
	Make/FREE/N=5 wv2

	try
		WAVE/Z result = MergeTwoWaves(wv1, wv2)
		FAIL()
	catch
		PASS()
	endtry
End

Function MTW_AbortsWithDifferentTypes()

	Make/FREE/D wv1
	Make/FREE/I wv2

	try
		WAVE/Z result = MergeTwoWaves(wv1, wv2)
		FAIL()
	catch
		PASS()
	endtry
End

Function MTW_AbortsWithNonFloatingPoint()

	Make/FREE/I wv1, wv2

	try
		WAVE/Z result = MergeTwoWaves(wv1, wv2)
		FAIL()
	catch
		PASS()
	endtry
End

Function MTW_AbortsWithMultidimensionalWave()

	Make/FREE/N=(3, 2) wv1, wv2

	try
		WAVE/Z result = MergeTwoWaves(wv1, wv2)
		FAIL()
	catch
		PASS()
	endtry
End

Function MTW_PrefersFirstWave()

	Make/FREE/N=3 wv1 = {1, NaN, 3}
	Make/FREE/N=3 wv2 = {4, 5, 6}
	WAVE result = MergeTwoWaves(wv1, wv2)
	CHECK_EQUAL_VAR(result[0], 1)
	CHECK_EQUAL_VAR(result[1], 5)
	CHECK_EQUAL_VAR(result[2], 3)
End

Function MTW_PrefersSecondWaveIfFirstIsNaN()

	Make/FREE/N=3 wv1 = {NaN, NaN, 3}
	Make/FREE/N=3 wv2 = {4, 5, 6}
	WAVE result = MergeTwoWaves(wv1, wv2)
	CHECK_EQUAL_VAR(result[0], 4)
	CHECK_EQUAL_VAR(result[1], 5)
	CHECK_EQUAL_VAR(result[2], 3)
End

Function MTW_LeavesNaNIfBothAreNaN()

	Make/FREE/N=3 wv1 = {1, NaN, 3}
	Make/FREE/N=3 wv2 = {4, NaN, 6}
	WAVE result = MergeTwoWaves(wv1, wv2)
	CHECK_EQUAL_VAR(result[0], 1)
	CHECK_EQUAL_VAR(result[1], NaN)
	CHECK_EQUAL_VAR(result[2], 3)
End

Function MTW_PrefersSecondWaveWhenFirstHasInfinity()

	Make/FREE/N=4 wv1 = {Inf, -Inf, 1, NaN}
	Make/FREE/N=4 wv2 = {4, 5, 6, 7}
	WAVE result = MergeTwoWaves(wv1, wv2)
	CHECK_EQUAL_VAR(result[0], 4) // wv2 preferred since Inf is not finite
	CHECK_EQUAL_VAR(result[1], 5) // wv2 preferred since -Inf is not finite
	CHECK_EQUAL_VAR(result[2], 1) // wv1 preferred since 1 is finite
	CHECK_EQUAL_VAR(result[3], 7) // wv2 preferred since NaN is not finite
End

/// @}

/// ChangeWaveLock
/// @{

Function CWL_LocksWave()

	Make/FREE/WAVE/N=1 wv
	Make/FREE subWave
	wv[0] = subWave

	ChangeWaveLock(wv, 1)
	CHECK_EQUAL_VAR(GetLockState(wv), 1)
	CHECK_EQUAL_VAR(GetLockState(subWave), 1)
End

Function CWL_UnlocksWave()

	Make/FREE/WAVE/N=1 wv
	Make/FREE subWave
	wv[0] = subWave
	SetWaveLock 1, wv
	SetWaveLock 1, subWave

	ChangeWaveLock(wv, 0)
	CHECK_EQUAL_VAR(GetLockState(wv), 0)
	CHECK_EQUAL_VAR(GetLockState(subWave), 0)
End

Function CWL_WorksWithNonWaveRefWave()

	Make/FREE wv
	ChangeWaveLock(wv, 1)
	CHECK_EQUAL_VAR(GetLockState(wv), 1)
End

Function CWL_HandlesMissingSubWaves()

	Make/FREE/WAVE/N=2 wv
	Make/FREE subWave
	wv[0] = subWave
	// wv[1] is null

	ChangeWaveLock(wv, 1)
	CHECK_EQUAL_VAR(GetLockState(wv), 1)
	CHECK_EQUAL_VAR(GetLockState(subWave), 1)
End

/// @}

/// RemoveTextWaveEntry1D
/// @{

Function RTWE1D_AbortsWithNonTextWave()

	Make/FREE wv

	try
		RemoveTextWaveEntry1D(wv, "entry")
		FAIL()
	catch
		PASS()
	endtry
End

Function RTWE1D_ReturnsOneIfNotFound()

	Make/FREE/T wv = {"a", "b", "c"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "d"), 1)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
End

Function RTWE1D_RemovesFirstEntry()

	Make/FREE/T wv = {"a", "b", "c"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "a"), 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 2)
	CHECK_EQUAL_STR(wv[0], "b")
End

Function RTWE1D_RemovesOnlyFirstOccurrence()

	Make/FREE/T wv = {"a", "b", "a", "c"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "a"), 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 3)
	CHECK_EQUAL_STR(wv[0], "b")
	CHECK_EQUAL_STR(wv[1], "a")
	CHECK_EQUAL_STR(wv[2], "c")
End

Function RTWE1D_RemovesAllOccurrences()

	Make/FREE/T wv = {"a", "b", "a", "c", "a"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "a", all = 1), 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 2)
	CHECK_EQUAL_STR(wv[0], "b")
	CHECK_EQUAL_STR(wv[1], "c")
End

Function RTWE1D_WorksWithCustomOptions()

	Make/FREE/T wv = {"ABC", "abc", "def"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "abc", options = TXOP_CASE_SENSE), 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 2)
	CHECK_EQUAL_STR(wv[0], "ABC", case_sensitive = 1)
	CHECK_EQUAL_STR(wv[1], "def")
End

Function RTWE1D_WorksWithWholeElement()

	Make/FREE/T wv = {"abcd", "abc", "aabc"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "abc", options = TXOP_WHOLE_ELEM), 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 2)
	CHECK_EQUAL_STR(wv[0], "abcd")
	CHECK_EQUAL_STR(wv[1], "aabc")
End

static Function RTWE1D_RemovesFirstRegExpMatch()

	Make/FREE/T wv = {"a (1)", "b", "a (C2)", "A (3)"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, RTWE1D_COUNT_REGEXP, regExp = 1), 0)
	CHECK_EQUAL_TEXTWAVES(wv, {"b", "a (C2)", "A (3)"})
End

static Function RTWE1D_RemovesAllRegExpMatches()

	Make/FREE/T wv = {"a (1)", "b", "a (C2)", "A (3)", "ab (4)"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, RTWE1D_COUNT_REGEXP, regExp = 1, all = 1), 0)
	CHECK_EQUAL_TEXTWAVES(wv, {"b", "A (3)", "ab (4)"})
End

static Function RTWE1D_ReturnsOneWithoutRegExpMatch()

	Make/FREE/T wv = {"a", "b"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, RTWE1D_COUNT_REGEXP, regExp = 1, all = 1), 1)
	CHECK_EQUAL_TEXTWAVES(wv, {"a", "b"})
End

static Function RTWE1D_RegExpDoesNotSupportOptions()

	Make/FREE/T wv = {"a"}

	try
		RemoveTextWaveEntry1D(wv, "a", regExp = 1, options = TXOP_WHOLE_ELEM)
		FAIL()
	catch
		PASS()
	endtry
End

Function RTWE1D_CombinedOptionsWithAll()

	Make/FREE/T wv = {"Testing", "test", "TEST", "tests", "test"}
	CHECK_EQUAL_VAR(RemoveTextWaveEntry1D(wv, "test", options = TXOP_CASE_SENSE, all = 1), 0)
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 2)
	CHECK_EQUAL_STR(wv[0], "Testing")
	CHECK_EQUAL_STR(wv[1], "TEST")
End

/// @}

/// SplitTextWaveBySuffix
/// @{

Function STWBS_WorksWithEmptySuffix()

	Make/FREE/T source = {"test1", "test2"}
	WAVE/T withSuffix, woSuffix
	[withSuffix, woSuffix] = SplitTextWaveBySuffix(source, "")
	CHECK_EQUAL_WAVES(withSuffix, source, mode = WAVE_DATA)
	CHECK_EQUAL_VAR(DimSize(woSuffix, ROWS), 1)
	CHECK_EQUAL_STR(woSuffix[0], "")
End

Function STWBS_SplitsCorrectly()

	Make/FREE/T source = {"test_1", "data", "test_2", "other"}
	WAVE/T withSuffix, woSuffix
	[withSuffix, woSuffix] = SplitTextWaveBySuffix(source, "_1")

	CHECK_EQUAL_VAR(DimSize(withSuffix, ROWS), 1)
	CHECK_EQUAL_STR(withSuffix[0], "test_1")

	CHECK_EQUAL_VAR(DimSize(woSuffix, ROWS), 3)
	CHECK_EQUAL_STR(woSuffix[0], "data")
	CHECK_EQUAL_STR(woSuffix[1], "test_2")
	CHECK_EQUAL_STR(woSuffix[2], "other")
End

Function STWBS_EmptyResultsWhenNoMatches()

	Make/FREE/T source = {"test", "data"}
	WAVE/T withSuffix, woSuffix
	[withSuffix, woSuffix] = SplitTextWaveBySuffix(source, "_suffix")

	CHECK_EQUAL_VAR(DimSize(withSuffix, ROWS), 0)
	CHECK_EQUAL_VAR(DimSize(woSuffix, ROWS), 2)
End

Function STWBS_AllMatchSuffix()

	Make/FREE/T source = {"test_1", "data_1", "other_1"}
	WAVE/T withSuffix, woSuffix
	[withSuffix, woSuffix] = SplitTextWaveBySuffix(source, "_1")

	CHECK_EQUAL_VAR(DimSize(withSuffix, ROWS), 3)
	CHECK_EQUAL_VAR(DimSize(woSuffix, ROWS), 0)
End

/// @}

/// WaveRef
/// @{

Function WR_ReturnsNullForMissingWave()

	WAVE/Z result = WaveRef($"")
	CHECK_WAVE(result, NULL_WAVE)
End

Function WR_ReturnsWaveRefWaveWithoutIndex()

	Make/FREE data1, data2
	Make/FREE/WAVE source = {data1, data2}
	WAVE/WAVE result = WaveRef(source)
	CHECK(WaveRefsEqual(result, source))
End

Function WR_ReturnsElementWithRow()

	Make/FREE data1, data2
	Make/FREE/WAVE source = {data1, data2}
	WAVE result = WaveRef(source, row = 0)
	CHECK(WaveRefsEqual(result, data1))
	WAVE result = WaveRef(source, row = 1)
	CHECK(WaveRefsEqual(result, data2))
End

Function WR_ReturnsElementWithRowCol()

	Make/FREE data1, data2, data3, data4
	Make/FREE/WAVE/N=(2, 2) source
	source[0][0] = data1
	source[0][1] = data2
	source[1][0] = data3
	source[1][1] = data4

	WAVE result = WaveRef(source, row = 1, col = 1)
	CHECK(WaveRefsEqual(result, data4))
End

Function WR_ReturnsElementWithRowColLayer()

	Make/FREE data1, data2
	Make/FREE/WAVE/N=(1, 1, 2) source
	source[0][0][0] = data1
	source[0][0][1] = data2

	WAVE result = WaveRef(source, row = 0, col = 0, layer = 1)
	CHECK(WaveRefsEqual(result, data2))
End

Function WR_ReturnsElementWithAllDimensions()

	Make/FREE data1, data2
	Make/FREE/WAVE/N=(1, 1, 1, 2) source
	source[0][0][0][0] = data1
	source[0][0][0][1] = data2

	WAVE result = WaveRef(source, row = 0, col = 0, layer = 0, chunk = 1)
	CHECK(WaveRefsEqual(result, data2))
End

/// @}

/// WaveText
/// @{

Function WT_ReturnsEmptyForMissingWave()

	string result = WaveText($"")
	CHECK_EMPTY_STR(result)
End

Function WT_ReturnsElementWithRow()

	Make/FREE/T wv = {"a", "b", "c"}
	CHECK_EQUAL_STR(WaveText(wv, row = 0), "a")
	CHECK_EQUAL_STR(WaveText(wv, row = 1), "b")
	CHECK_EQUAL_STR(WaveText(wv, row = 2), "c")
End

Function WT_ReturnsElementWithRowCol()

	Make/FREE/T/N=(2, 2) wv
	wv[0][0] = "a"; wv[0][1] = "b"
	wv[1][0] = "c"; wv[1][1] = "d"

	CHECK_EQUAL_STR(WaveText(wv, row = 1, col = 1), "d")
End

Function WT_ReturnsElementWithRowColLayer()

	Make/FREE/T/N=(1, 1, 2) wv
	wv[0][0][0] = "first"
	wv[0][0][1] = "second"

	CHECK_EQUAL_STR(WaveText(wv, row = 0, col = 0, layer = 1), "second")
End

Function WT_ReturnsElementWithAllDimensions()

	Make/FREE/T/N=(1, 1, 1, 2) wv
	wv[0][0][0][0] = "first"
	wv[0][0][0][1] = "last"

	CHECK_EQUAL_STR(WaveText(wv, row = 0, col = 0, layer = 0, chunk = 1), "last")
End

/// @}

/// WaveDouble
/// @{

static Function WD_Helper_IGNORE(WAVE wv)

	return WaveType(wv)
End

Function WD_Works()

	CHECK_WAVE(WaveDouble($""), NULL_WAVE)
	CHECK_EQUAL_VAR(WD_Helper_IGNORE({1}), IGOR_TYPE_32BIT_FLOAT)
	CHECK_EQUAL_VAR(WD_Helper_IGNORE(WaveDouble({1})), IGOR_TYPE_64BIT_FLOAT)
End

/// @}

/// DuplicateWaveToFree
/// @{

Function DWTF_CreatesFreeCopy()

	Make/FREE original = p
	WAVE copy = DuplicateWaveToFree(original)
	CHECK_EQUAL_WAVES(copy, original)
	CHECK_WAVE(copy, FREE_WAVE)
End

Function DWTF_CopyIsIndependent()

	Make/FREE original = {1, 2, 3}
	WAVE copy = DuplicateWaveToFree(original)
	copy[0] = 999
	CHECK_EQUAL_VAR(original[0], 1)
	CHECK_EQUAL_VAR(copy[0], 999)
End

Function DWTF_WorksWithTextWave()

	Make/FREE/T original = {"a", "b", "c"}
	WAVE/T copy = DuplicateWaveToFree(original)
	CHECK_EQUAL_WAVES(copy, original, mode = WAVE_DATA | DATA_FULL_SCALE)
End

Function DWTF_WorksWithMultidimensional()

	Make/FREE/N=(3, 3) original = p + q
	WAVE copy = DuplicateWaveToFree(original)
	CHECK_EQUAL_WAVES(copy, original)
End

/// @}

/// ConvertFreeWaveToPermanent
/// @{

Function CFWTP_CreatesPermanentWave()

	Make/FREE original = {1, 2, 3}
	NewDataFolder/O root:tempTest
	DFREF dfr  = root:tempTest
	WAVE  perm = ConvertFreeWaveToPermanent(original, dfr, "test")
	CHECK_WAVE(perm, NORMAL_WAVE)
	CHECK_EQUAL_WAVES(perm, original)
	KillDataFolder/Z dfr
End

Function CFWTP_OverwritesExisting()

	Make/FREE original = {1, 2, 3}
	NewDataFolder/O root:tempTest
	DFREF dfr = root:tempTest
	Make dfr:test = {4, 5, 6}
	WAVE perm = ConvertFreeWaveToPermanent(original, dfr, "test")
	CHECK_EQUAL_WAVES(perm, original)
	KillDataFolder/Z dfr
End

Function CFWTP_WorksWithTextWave()

	Make/FREE/T original = {"a", "b"}
	NewDataFolder/O root:tempTest
	DFREF  dfr  = root:tempTest
	WAVE/T perm = ConvertFreeWaveToPermanent(original, dfr, "test")
	CHECK_EQUAL_WAVES(perm, original, mode = WAVE_DATA)
	KillDataFolder/Z dfr
End

/// @}

/// MoveFreeWaveToPermanent
/// @{

Function MFWTP_MovesFreeWave()

	Make/FREE original = {1, 2, 3}
	NewDataFolder/O root:tempTest
	DFREF dfr  = root:tempTest
	WAVE  perm = MoveFreeWaveToPermanent(original, dfr, "test")
	CHECK_WAVE(perm, NORMAL_WAVE)
	CHECK_EQUAL_VAR(perm[0], 1)
	KillDataFolder/Z dfr
End

Function MFWTP_GeneratesUniqueName()

	Make/FREE original = {1, 2, 3}
	NewDataFolder/O root:tempTest
	DFREF dfr = root:tempTest
	Make dfr:test
	WAVE perm = MoveFreeWaveToPermanent(original, dfr, "test")
	CHECK_EQUAL_STR(NameOfWave(perm), "test0")
	KillDataFolder/Z dfr
End

Function MFWTP_WorksWithTextWave()

	Make/FREE/T original = {"a", "b"}
	NewDataFolder/O root:tempTest
	DFREF  dfr  = root:tempTest
	WAVE/T perm = MoveFreeWaveToPermanent(original, dfr, "test")
	CHECK_WAVE(perm, NORMAL_WAVE)
	CHECK_EQUAL_STR(perm[0], "a")
	KillDataFolder/Z dfr
End

/// @}

/// GetDecimatedWaveSize
/// @{

Function GDWS_AbortsWithInvalidDecimationFactor()

	try
		GetDecimatedWaveSize(100, 1, DECIMATION_MINMAX)
		FAIL()
	catch
		PASS()
	endtry

	try
		GetDecimatedWaveSize(100, 0, DECIMATION_MINMAX)
		FAIL()
	catch
		PASS()
	endtry

	try
		GetDecimatedWaveSize(100, 2.5, DECIMATION_MINMAX)
		FAIL()
	catch
		PASS()
	endtry
End

Function GDWS_AbortsWithInvalidMethod()

	try
		GetDecimatedWaveSize(100, 2, 999)
		FAIL()
	catch
		PASS()
	endtry
End

Function GDWS_ReturnsOriginalSizeForNone()

	CHECK_EQUAL_VAR(GetDecimatedWaveSize(100, 2, DECIMATION_NONE), 100)
	CHECK_EQUAL_VAR(GetDecimatedWaveSize(1000, 10, DECIMATION_NONE), 1000)
End

Function GDWS_CalculatesMinMaxCorrectly()

	// 100 / 2 = 50, already even
	CHECK_EQUAL_VAR(GetDecimatedWaveSize(100, 2, DECIMATION_MINMAX), 50)

	// 101 / 2 = 50.5 -> ceil to 51 -> make even -> 52
	CHECK_EQUAL_VAR(GetDecimatedWaveSize(101, 2, DECIMATION_MINMAX), 52)

	// 100 / 3 = 33.33 -> ceil to 34, already even
	CHECK_EQUAL_VAR(GetDecimatedWaveSize(100, 3, DECIMATION_MINMAX), 34)

	// 99 / 3 = 33 -> make even -> 34
	CHECK_EQUAL_VAR(GetDecimatedWaveSize(99, 3, DECIMATION_MINMAX), 34)
End

Function GDWS_AlwaysReturnsEvenNumber()

	variable i, result
	for(i = 2; i < 20; i += 1)
		result = GetDecimatedWaveSize(1000, i, DECIMATION_MINMAX)
		CHECK_EQUAL_VAR(mod(result, 2), 0)
	endfor
End

/// @}

/// GetLastNonEmptyEntry
/// @{

Function GLNEE_ReturnsEmptyForAllEmpty()

	Make/FREE/T/N=(3, 1) wv = ""
	SetDimLabel COLS, 0, col0, wv
	string result = GetLastNonEmptyEntry(wv, "col0", 2)
	CHECK_EMPTY_STR(result)
End

Function GLNEE_ReturnsLastNonEmpty()

	Make/FREE/T/N=(5, 1) wv
	wv[0][0] = "first"
	wv[1][0] = "second"
	wv[2][0] = ""
	wv[3][0] = "fourth"
	wv[4][0] = ""
	SetDimLabel COLS, 0, col0, wv

	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "col0", 4), "fourth")
	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "col0", 3), "fourth")
	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "col0", 2), "second")
	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "col0", 1), "second")
	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "col0", 0), "first")
End

Function GLNEE_WorksWithMultipleColumns()

	Make/FREE/T/N=(3, 2) wv
	wv[0][0] = "a1"
	wv[1][0] = "a2"
	wv[2][0] = ""
	wv[0][1] = "b1"
	wv[1][1] = ""
	wv[2][1] = "b3"
	SetDimLabel COLS, 0, colA, wv
	SetDimLabel COLS, 1, colB, wv

	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "colA", 2), "a2")
	CHECK_EQUAL_STR(GetLastNonEmptyEntry(wv, "colB", 2), "b3")
End

/// @}

// GetWaveDimensionality
/// @{

Function GWD_AbortsWOWave()

	try
		GetWaveDimensionality($"")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry
End

Function GWD_Works1D()

	Make/FREE/N=(5) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_Works2D()

	Make/FREE/N=(3, 4) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), COLS)
End

Function GWD_Works3D()

	Make/FREE/N=(2, 3, 4) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), LAYERS)
End

Function GWD_Works4D()

	Make/FREE/N=(2, 3, 4, 5) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), CHUNKS)
End

Function GWD_LastDim1Returns1D()

	// Wave with (5, 1) should effectively be 1D
	Make/FREE/N=(5, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_LastTwoDims1Returns1D()

	// Wave with (5, 1, 1) should effectively be 1D
	Make/FREE/N=(5, 1, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_LastThreeDims1Returns1D()

	// Wave with (5, 1, 1, 1) should effectively be 1D
	Make/FREE/N=(5, 1, 1, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_MixedDims1()

	// Wave with (3, 4, 1) should be 2D (cols is the last meaningful dimension)
	Make/FREE/N=(3, 4, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), COLS)
End

Function GWD_MixedDims2()

	// Wave with (2, 3, 1, 1) should be 2D
	Make/FREE/N=(2, 3, 1, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), COLS)
End

Function GWD_MixedDims3()

	// Wave with (2, 3, 4, 1) should be 3D
	Make/FREE/N=(2, 3, 4, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), LAYERS)
End

Function GWD_AllDims1()

	// Wave with (1, 1, 1, 1) should return ROWS
	Make/FREE/N=(1, 1, 1, 1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_SingleElement()

	// Single element wave
	Make/FREE/N=(1) wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_EmptyWave()

	// Completely empty wave (0 points)
	Make/FREE/N=0 wv
	CHECK_EQUAL_VAR(GetWaveDimensionality(wv), ROWS)
End

Function GWD_IsThreadsafe()

	Make/FREE/N=(3, 4, 5) wv
	Make/FREE/N=1 result
	MultiThread result = GetWaveDimensionality(wv)
	CHECK_EQUAL_VAR(result[0], LAYERS)
End

/// @}

// ExpandWildcards
/// @{

Function EWC_Works()

	Make/T/FREE/N=(0) empty
	WAVE/Z result = ExpandWildcards(empty, empty)
	print result
	CHECK_WAVE(result, NULL_WAVE)

	// no wildcard, matches case insensitive, drops duplicates
	WAVE/Z result = ExpandWildcards({"a"}, {"a", "b", "c", "A", "a"})
	CHECK_EQUAL_TEXTWAVES(result, {"a", "A"})

	// two wildcards
	WAVE/Z result = ExpandWildcards({"a*", "*a"}, {"ab", "ba", "c"})
	CHECK_EQUAL_TEXTWAVES(result, {"ab", "ba"})

	// no match
	WAVE/Z result = ExpandWildcards({"ab*"}, {"a", "b", "c"})
	CHECK_WAVE(result, NULL_WAVE)
End

/// @}
