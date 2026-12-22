#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = UTF_SweepFormula

Function/S CreateFakeSweepBrowser_IGNORE()

	string win

	Display
	win = S_name
	DFREF dfr = GetUniqueTempPath()
	AddVersionToPanel(win, DATA_SWEEP_BROWSER_PANEL_VERSION)
	BSP_SetFolder(win, dfr, MIES_BSP_PANEL_FOLDER)
	BSP_SetSweepBrowser(win, BROWSER_MODE_USER)

	return win
End

static Function/S CreateFormulaGraphForBrowser(string browser)

	string win

	win = CleanupName(SF_PLOT_NAME_TEMPLATE, 0)
	NewPanel/N=$win
	win = S_name
	Display/HOST=$win/N=$"subwin"

	SetWindow $win, userData($SFH_USER_DATA_BROWSER)=browser

	return win
End

static Function FailFormula(string code)

	try
		DirectToFormulaParser(code)
		FAIL()
	catch
		PASS()
	endtry
End

Function DirectToFormulaParser(string code)

	variable jsonId, srcLocId

	code               = MIES_SF#SF_PreprocessInput(code)
	[jsonId, srcLocId] = MIES_SFP#SFP_ParseFormulaToJSON(code)
	JSON_Release(srcLocId)

	return jsonId
End

Function TestOperationMinMaxHelper(string win, string jsonRefText, string formula, variable refResult)

	CheckEqualFormulas(jsonRefText, formula)
	WAVE data = SFE_ExecuteFormula(formula, win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)

	if(IsNumericWave(data))
		CHECK_EQUAL_VAR(data[0], refResult)
	else
		WAVE/T dataText = data
		CHECK_EQUAL_STR(dataText[0], num2str(refResult))
	endif
End

Function TestOperationMinMaxHelperText(string win, string jsonRefText, string formula, string refResult)

	CheckEqualFormulas(jsonRefText, formula)
	WAVE data = SFE_ExecuteFormula(formula, win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 1)
	CHECK(IsTextWave(data))
	WAVE/T dataText = data
	CHECK_EQUAL_STR(dataText[0], refResult)
End

static Function primitiveOperations()

	variable jsonID0, jsonID1
	string win

	win = GetDataBrowserWithData()

	jsonID0 = JSON_Parse("null")
	jsonID1 = DirectToFormulaParser("")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	TestOperationMinMaxHelper(win, "1", "1", 1)
	TestOperationMinMaxHelper(win, "{\"+\":[1,2]}", "1+2", 1 + 2)
	TestOperationMinMaxHelper(win, "{\"*\":[1,2]}", "1*2", 1 * 2)
	TestOperationMinMaxHelper(win, "{\"-\":[1,2]}", "1-2", 1 - 2)
	TestOperationMinMaxHelper(win, "{\"/\":[1,2]}", "1/2", 1 / 2)
	TestOperationMinMaxHelper(win, "-1", "-1", -1)
	TestOperationMinMaxHelper(win, "1", "+1", +1)
	TestOperationMinMaxHelper(win, "{\"-\":[-1,1]}", "-1-1", -1 - 1)
	TestOperationMinMaxHelper(win, "{\"-\":[1,-1]}", "1--1", 1 - -1)
	TestOperationMinMaxHelper(win, "{\"+\":[1,1]}", "1++1", 1 + +1)
End

static Function TestNonFiniteValues()

	string win

	win = GetDataBrowserWithData()

	TestOperationMinMaxHelper(win, "\"inf\"", "inf", +Inf)
	TestOperationMinMaxHelper(win, "\"-inf\"", "-inf", -Inf)
	TestOperationMinMaxHelper(win, "\"NaN\"", "NaN", NaN)
	TestOperationMinMaxHelper(win, "\"-NaN\"", "-NaN", NaN)

	WAVE data = SFE_ExecuteFormula("inf", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {Inf}, mode = WAVE_DATA)
	WAVE data = SFE_ExecuteFormula("-inf", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {-Inf}, mode = WAVE_DATA)
	WAVE data = SFE_ExecuteFormula("NaN", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {NaN}, mode = WAVE_DATA)
	WAVE data = SFE_ExecuteFormula("-NaN", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {NaN}, mode = WAVE_DATA)
End

// UTF_TD_GENERATOR DataGenerators#NonFiniteValues
static Function TestNonFiniteValuesPrimitiveOperations([variable var])

	string win, str

	win = GetDataBrowserWithData()

	str = "\"" + num2str(var) + "\""
	TestOperationMinMaxHelper(win, "{\"+\":[1," + str + "]}", "1+" + str, 1 + var)
	TestOperationMinMaxHelper(win, "{\"*\":[1," + str + "]}", "1*" + str, 1 * var)
	TestOperationMinMaxHelper(win, "{\"-\":[1," + str + "]}", "1-" + str, 1 - var)
	TestOperationMinMaxHelper(win, "{\"/\":[1," + str + "]}", "1/" + str, 1 / var)
End

// UTF_TD_GENERATOR DataGenerators#NonFinitePrimitiveOperations
static Function TestNonFiniteValuesPrimitiveOperations2([WAVE/WAVE tuple])

	string win

	win = GetDataBrowserWithData()

	WAVE/T wt   = tuple[0]
	WAVE   wv   = tuple[1]
	WAVE   data = SFE_ExecuteFormula(wt[0], win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {wv[0]}, mode = WAVE_DATA)
End

static Function TestScientificNotation()

	string win

	win = GetDataBrowserWithData()

	// numbers in scientific notation, including signed exponents (see #1863)
	TestOperationMinMaxHelper(win, "1000", "1e3", 1e3)
	TestOperationMinMaxHelper(win, "1000", "10.0e2", 10.0e2)
	TestOperationMinMaxHelper(win, "0.001", "1e-3", 1e-3)
	TestOperationMinMaxHelper(win, "1000", "1e+3", 1e+3)
	TestOperationMinMaxHelper(win, "-0.001", "-1e-3", -1e-3)
	TestOperationMinMaxHelper(win, "1500", "1.5e3", 1.5e3)
	TestOperationMinMaxHelper(win, "0.0015", "1.5e-3", 1.5e-3)

	TestOperationMinMaxHelper(win, "1000", "1E3", 1e3)
	TestOperationMinMaxHelperText(win, "\"1e1.1\"", "1e1.1", "1e1.1")
	TestOperationMinMaxHelper(win, "-0.11", "- 1 . 1 e - 1", -1.1e-1)

	// scientific notation as operand of a calculation
	TestOperationMinMaxHelper(win, "{\"+\":[1,0.001]}", "1+1e-3", 1 + 1e-3)
	TestOperationMinMaxHelper(win, "{\"-\":[1,0.001]}", "1-1e-3", 1 - 1e-3)
End

static Function Transitions()

	string win

	win = GetDataBrowserWithData()

	// number calculation function
	TestOperationMinMaxHelper(win, "{\"+\": [1,{\"max\": [1]}]}", "1+max(1)", 2)
	TestOperationMinMaxHelper(win, "{\"+\": [1,{\"max\": [1]}]}", "1 + max ( 1 )", 2)
	TestOperationMinMaxHelper(win, "{\"+\": [1,{\"max\": [1]}]}", "1  +  max  (  1  )", 2)

	TestOperationMinMaxHelper(win, "{\"-\": [1,{\"max\": [1]}]}", "1-max(1)", 0)
	TestOperationMinMaxHelper(win, "{\"-\": [1,{\"max\": [1]}]}", "1 - max ( 1 )", 0)
	TestOperationMinMaxHelper(win, "{\"-\": [1,{\"max\": [1]}]}", "1  -  max  (  1  )", 0)

	TestOperationMinMaxHelper(win, "{\"*\": [1,{\"max\": [1]}]}", "1*max(1)", 1)
	TestOperationMinMaxHelper(win, "{\"*\": [1,{\"max\": [1]}]}", "1 * max ( 1 )", 1)
	TestOperationMinMaxHelper(win, "{\"*\": [1,{\"max\": [1]}]}", "1  *  max  (  1  )", 1)

	TestOperationMinMaxHelper(win, "{\"/\": [1,{\"max\": [1]}]}", "1/max(1)", 1)
	TestOperationMinMaxHelper(win, "{\"/\": [1,{\"max\": [1]}]}", "1 / max ( 1 )", 1)
	TestOperationMinMaxHelper(win, "{\"/\": [1,{\"max\": [1]}]}", "1  /  max  (  1  )", 1)

	// function calculation number
	TestOperationMinMaxHelper(win, "{\"+\": [{\"max\": [1]},1]}", "max(1)+1", 2)
	TestOperationMinMaxHelper(win, "{\"+\": [{\"max\": [1]},1]}", "max( 1 ) + 1", 2)
	TestOperationMinMaxHelper(win, "{\"+\": [{\"max\": [1]},1]}", "max(  1  )  +  1", 2)

	TestOperationMinMaxHelper(win, "{\"-\": [{\"max\": [1]},1]}", "max(1)-1", 0)
	TestOperationMinMaxHelper(win, "{\"-\": [{\"max\": [1]},1]}", "max( 1 ) - 1", 0)
	TestOperationMinMaxHelper(win, "{\"-\": [{\"max\": [1]},1]}", "max(  1  )  -  1", 0)

	TestOperationMinMaxHelper(win, "{\"*\": [{\"max\": [1]},1]}", "max(1)*1", 1)
	TestOperationMinMaxHelper(win, "{\"*\": [{\"max\": [1]},1]}", "max( 1 ) * 1", 1)
	TestOperationMinMaxHelper(win, "{\"*\": [{\"max\": [1]},1]}", "max(  1  )  *  1", 1)

	TestOperationMinMaxHelper(win, "{\"/\": [{\"max\": [1]},1]}", "max(1)/1", 1)
	TestOperationMinMaxHelper(win, "{\"/\": [{\"max\": [1]},1]}", "max( 1 ) / 1", 1)
	TestOperationMinMaxHelper(win, "{\"/\": [{\"max\": [1]},1]}", "max(  1  )  /  1", 1)

	// array calculation number
	CheckEqualFormulas("{\"+\": [[1,2,3],1]}", "[1,2,3]+1")
	CheckEqualFormulas("{\"+\": [[1,2,3],1]}", "[1,2,3] + 1")
	CheckEqualFormulas("{\"+\": [[1,2,3],1]}", "[1,2,3]  +  1")

	CheckEqualFormulas("{\"-\": [[1,2,3],1]}", "[1,2,3]-1")
	CheckEqualFormulas("{\"-\": [[1,2,3],1]}", "[1,2,3] - 1")
	CheckEqualFormulas("{\"-\": [[1,2,3],1]}", "[1,2,3]  -  1")

	CheckEqualFormulas("{\"*\": [[1,2,3],1]}", "[1,2,3]*1")
	CheckEqualFormulas("{\"*\": [[1,2,3],1]}", "[1,2,3] * 1")
	CheckEqualFormulas("{\"*\": [[1,2,3],1]}", "[1,2,3]  *  1")

	CheckEqualFormulas("{\"/\": [[1,2,3],1]}", "[1,2,3]/1")
	CheckEqualFormulas("{\"/\": [[1,2,3],1]}", "[1,2,3] / 1")
	CheckEqualFormulas("{\"/\": [[1,2,3],1]}", "[1,2,3]  /  1")

	// number calculation array
	CheckEqualFormulas("{\"+\": [1,[1,2,3]]}", "1+[1,2,3]")
	CheckEqualFormulas("{\"+\": [1,[1,2,3]]}", "1 + [1,2,3]")
	CheckEqualFormulas("{\"+\": [1,[1,2,3]]}", "1  +  [1,2,3]")

	CheckEqualFormulas("{\"-\": [1,[1,2,3]]}", "1-[1,2,3]")
	CheckEqualFormulas("{\"-\": [1,[1,2,3]]}", "1 - [1,2,3]")
	CheckEqualFormulas("{\"-\": [1,[1,2,3]]}", "1  -  [1,2,3]")

	CheckEqualFormulas("{\"*\": [1,[1,2,3]]}", "1*[1,2,3]")
	CheckEqualFormulas("{\"*\": [1,[1,2,3]]}", "1 * [1,2,3]")
	CheckEqualFormulas("{\"*\": [1,[1,2,3]]}", "1  *  [1,2,3]")

	CheckEqualFormulas("{\"/\": [1,[1,2,3]]}", "1/[1,2,3]")
	CheckEqualFormulas("{\"/\": [1,[1,2,3]]}", "1 / [1,2,3]")
	CheckEqualFormulas("{\"/\": [1,[1,2,3]]}", "1  /  [1,2,3]")
End

static Function stringHandling()

	variable jsonID0, jsonID1

	// basic strings
	jsonID0 = JSON_Parse("\"abc\"")
	jsonID1 = DirectToFormulaParser("abc")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// ignore white spaces
	jsonID0 = JSON_Parse("\"abcdef\"")
	jsonID1 = DirectToFormulaParser("abc def")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// allow white space in strings
	jsonID0 = JSON_Parse("\"abc def\"")
	jsonID1 = DirectToFormulaParser("\"abc def\"")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// ignore comments
	jsonID0 = JSON_Parse("null")
	jsonID1 = DirectToFormulaParser("# comment")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// do not evaluate calculations in strings
	jsonID0 = JSON_Parse("\"1+1\"")
	jsonID1 = DirectToFormulaParser("\"1+1\"")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("\"\"")
	jsonID1 = DirectToFormulaParser("\"\"")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// evil strings
	jsonID0 = JSON_Parse("\"-\"")
	jsonID1 = DirectToFormulaParser("-")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("\"+\"")
	jsonID1 = DirectToFormulaParser("+")

	CHECK_EQUAL_JSON(jsonID0, jsonID1)
	jsonID0 = JSON_Parse("\"-a\"")
	jsonID1 = DirectToFormulaParser("-a")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	CHECK_EQUAL_JSON(jsonID0, jsonID1)
	jsonID0 = JSON_Parse("\"+a\"")
	jsonID1 = DirectToFormulaParser("+a")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)
End

static Function arrayOperations(string win, string array2d, variable numeric)

	string str

	WAVE input = JSON_GetWave(JSON_Parse(array2d), "")
	// simulate simplified array expansion
	input[][] = IsNaN(input[p][q]) ? input[p][0] : input[p][q]

	str = array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input, output, mode = WAVE_DATA)

	Duplicate/FREE input, input0
	input0[][][][] = input[p][q][r][s] - input[p][q][r][s]
	str            = array2d + "-" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input0, output, mode = WAVE_DATA)

	Duplicate/FREE input, input1
	input1[][][][] = input[p][q][r][s] + input[p][q][r][s]
	str            = array2d + "+" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input1, output, mode = WAVE_DATA)

	Duplicate/FREE input, input2
	input2[][][][] = input[p][q][r][s] / input[p][q][r][s]
	str            = array2d + "/" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input2, output, mode = WAVE_DATA)

	Duplicate/FREE input, input3
	input3[][][][] = input[p][q][r][s] * input[p][q][r][s]
	str            = array2d + "*" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input3, output, mode = WAVE_DATA)

	Duplicate/FREE input, input10
	input10 -= numeric
	str      = array2d + "-" + num2str(numeric)
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input10, output, mode = WAVE_DATA)
	input10[][][][] = numeric - input[p][q][r][s]
	str             = num2str(numeric) + "-" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input10, output, mode = WAVE_DATA)

	Duplicate/FREE input, input11
	input11 += numeric
	str      = array2d + "+" + num2str(numeric)
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input11, output, mode = WAVE_DATA)
	input11[][][][] = numeric + input[p][q][r][s]
	str             = num2str(numeric) + "+" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input11, output, mode = WAVE_DATA)

	Duplicate/FREE input, input12
	input12 /= numeric
	str      = array2d + "/" + num2str(numeric)
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input12, output, mode = WAVE_DATA)
	input12[][][][] = numeric / input[p][q][r][s]
	str             = num2str(numeric) + "/" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input12, output, mode = WAVE_DATA)

	Duplicate/FREE input, input13
	input13 *= numeric
	str      = array2d + "*" + num2str(numeric)
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input13, output, mode = WAVE_DATA)
	input13[][][][] = numeric * input[p][q][r][s]
	str             = num2str(numeric) + "*" + array2d
	WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
	REQUIRE_EQUAL_WAVES(input13, output, mode = WAVE_DATA)
End

static Function primitiveOperations2D()

	string win

	win = GetDataBrowserWithData()

	arrayOperations(win, "[1,2]", 1)
	arrayOperations(win, "[[1,2],[3,4],[5,6]]", 1)
	arrayOperations(win, "[[1,2],[3,4],[5,6]]", 42)
	arrayOperations(win, "[[1],[3,4],[5,6]]", 1)
	arrayOperations(win, "[[1,2],[3],[5,6]]", 1)
	arrayOperations(win, "[[1,2],[3,4],[5]]", 1)
	arrayOperations(win, "[[1,2],[3,4],[5,6]]", 1.5)
End

static Function TestArrayExpansionText()

	string win, str

	win = GetDataBrowserWithData()

	str = "[[\"1\"],[\"3\",\"4\"],[\"5\",\"6\"]]"
	WAVE/T output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)

	WAVE/T input = JSON_GetTextWave(JSON_Parse(str), "")
	// simulate simplified array expansion
	input[][] = SelectString(IsEmpty(input[p][q]), input[p][q], input[p][0])

	REQUIRE_EQUAL_WAVES(input, output, mode = WAVE_DATA)
End

static Function NoConcatenationOfOperations()

	string win

	win = GetDataBrowserWithData()

	TestOperationMinMaxHelper(win, "{\"+\":[1,{\"+\":[2,{\"+\":[3,4]}]}]}", "1+2+3+4", 1 + 2 + 3 + 4)
	TestOperationMinMaxHelper(win, "{\"-\":[{\"-\":[{\"-\":[1,2]},3]},4]}", "1-2-3-4", 1 - 2 - 3 - 4)
	TestOperationMinMaxHelper(win, "{\"/\":[{\"/\":[{\"/\":[1,2]},3]},4]}", "1/2/3/4", 1 / 2 / 3 / 4)
	TestOperationMinMaxHelper(win, "{\"*\":[1,{\"*\":[2,{\"*\":[3,4]}]}]}", "1*2*3*4", 1 * 2 * 3 * 4)
End

// + > - > * > /
static Function orderOfCalculation()

	string win

	win = GetDataBrowserWithData()

	// + and -
	TestOperationMinMaxHelper(win, "{\"+\":[2,{\"-\":[3,4]}]}", "2+3-4", 2 + 3 - 4)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"-\":[2,3]},4]}", "2-3+4", 2 - 3 + 4)

	// + and *
	TestOperationMinMaxHelper(win, "{\"+\":[2,{\"*\":[3,4]}]}", "2+3*4", 2 + 3 * 4)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"*\":[2,3]},4]}", "2*3+4", 2 * 3 + 4)

	// + and /
	TestOperationMinMaxHelper(win, "{\"+\":[2,{\"/\":[3,4]}]}", "2+3/4", 2 + 3 / 4)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"/\":[2,3]},4]}", "2/3+4", 2 / 3 + 4)

	// - and *
	TestOperationMinMaxHelper(win, "{\"-\":[2,{\"*\":[3,4]}]}", "2-3*4", 2 - 3 * 4)
	TestOperationMinMaxHelper(win, "{\"-\":[{\"*\":[2,3]},4]}", "2*3-4", 2 * 3 - 4)

	// - and /
	TestOperationMinMaxHelper(win, "{\"-\":[2,{\"/\":[3,4]}]}", "2-3/4", 2 - 3 / 4)
	TestOperationMinMaxHelper(win, "{\"-\":[{\"/\":[2,3]},4]}", "2/3-4", 2 / 3 - 4)

	// * and /
	TestOperationMinMaxHelper(win, "{\"*\":[2,{\"/\":[3,4]}]}", "2*3/4", 2 * 3 / 4)
	TestOperationMinMaxHelper(win, "{\"*\":[{\"/\":[2,3]},4]}", "2/3*4", 2 / 3 * 4)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"+\":[{\"*\":[5,1]},{\"*\":[2,3]}]},{\"+\":[4,{\"*\":[5,20]}]}]}", "5*1+2*3+4+5*20", 5 * 1 + 2 * 3 + 4 + 5 * 20)
End

static Function TestSigns()

	string win

	win = GetDataBrowserWithData()

	// using as sign after primitive operation
	TestOperationMinMaxHelper(win, "{\"+\":[1,1]}", "+1++1", +1 + (+1))
	TestOperationMinMaxHelper(win, "{\"+\":[1,-1]}", "+1+-1", +1 + -1)
	TestOperationMinMaxHelper(win, "{\"+\":[-1,1]}", "-1++1", -1 + (+1))
	TestOperationMinMaxHelper(win, "{\"+\":[-1,-1]}", "-1+-1", -1 + -1)

	TestOperationMinMaxHelper(win, "{\"-\":[1,1]}", "+1-+1", +1 - +1)
	TestOperationMinMaxHelper(win, "{\"-\":[1,-1]}", "+1--1", +1 - (-1))
	TestOperationMinMaxHelper(win, "{\"-\":[-1,1]}", "-1-+1", -1 - +1)
	TestOperationMinMaxHelper(win, "{\"-\":[-1,-1]}", "-1--1", -1 - (-1))

	TestOperationMinMaxHelper(win, "{\"*\":[1,1]}", "+1*+1", +1 * +1)
	TestOperationMinMaxHelper(win, "{\"*\":[1,-1]}", "+1*-1", +1 * -1)
	TestOperationMinMaxHelper(win, "{\"*\":[-1,1]}", "-1*+1", -1 * +1)
	TestOperationMinMaxHelper(win, "{\"*\":[-1,-1]}", "-1*-1", -1 * -1)

	TestOperationMinMaxHelper(win, "{\"/\":[1,1]}", "+1/+1", +1 / +1)
	TestOperationMinMaxHelper(win, "{\"/\":[1,-1]}", "+1/-1", +1 / -1)
	TestOperationMinMaxHelper(win, "{\"/\":[-1,1]}", "-1/+1", -1 / +1)
	TestOperationMinMaxHelper(win, "{\"/\":[-1,-1]}", "-1/-1", -1 / -1)
End

static Function TestSigns2()

	variable jsonID0, jsonID1

	jsonID0 = JSON_Parse("[1,1]")
	jsonID1 = DirectToFormulaParser("[+1,+1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,-1]")
	jsonID1 = DirectToFormulaParser("[+1,-1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[-1,1]")
	jsonID1 = DirectToFormulaParser("[-1,+1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[-1,-1]")
	jsonID1 = DirectToFormulaParser("[-1,-1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)
End

static Function TestSigns3()

	variable jsonID0, jsonID1

	jsonID0 = JSON_Parse("[-1,-1]")
	jsonID1 = DirectToFormulaParser("[ -1,-1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[-1,-1], -1]")
	jsonID1 = DirectToFormulaParser("[[\r -1,\r -1], -1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[1,1], 1]")
	jsonID1 = DirectToFormulaParser("[[\r +1,\r +1], +1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("{\"-\":[-1,-1]}")
	jsonID1 = DirectToFormulaParser("(\r -1)\r --1")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("{\"+\":[-1,-1]}")
	jsonID1 = DirectToFormulaParser("(\r -1)\r +-1")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("{\"+\":[1,1]}")
	jsonID1 = DirectToFormulaParser("(\r +1)\r ++1")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("{\"*\":[-1,[1]]}")
	jsonID1 = DirectToFormulaParser("-[1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("{\"-\":[[1],{\"*\":[-1,[1]]}]}")
	jsonID1 = DirectToFormulaParser("[1]--[1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1]")
	jsonID1 = DirectToFormulaParser("+[1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("{\"-\":[[1],[1]]}")
	jsonID1 = DirectToFormulaParser("[1]-+[1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)
End

static Function TestSigns4()

	string win

	win = GetDataBrowserWithData()

	// using as sign for operations
	TestOperationMinMaxHelper(win, "{\"max\":[1]}", "+max(1)", 1)
	TestOperationMinMaxHelper(win, "{\"*\":[-1,{\"max\":[1]}]}", "-max(1)", -1)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"max\":[1]},{\"max\":[1]}]}", "+max(1)++max(1)", 2)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"max\":[1]},{\"*\":[-1,{\"max\":[1]}]}]}", "+max(1)+-max(1)", 0)
	TestOperationMinMaxHelper(win, "[{\"*\":[-1,{\"max\":[1]}]}]", "[-max(1)]", -1)
	TestOperationMinMaxHelper(win, "{\"*\":[-1,{\"max\":[1]}]}", "(-max(1))", -1)
End

// UTF_TD_GENERATOR DataGenerators#InvalidInputs
static Function TestInvalidInput([string str])

	try
		DirectToFormulaParser(str)
		FAIL()
	catch
		PASS()
	endtry
End

static Function brackets()

	string win

	win = GetDataBrowserWithData()

	TestOperationMinMaxHelper(win, "{\"+\":[1,2]}", "(1+2)", 1 + 2)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"+\":[1,2]},{\"+\":[3,4]}]}", "(1+2)+(3+4)", (1 + 2) + (3 + 4))
	TestOperationMinMaxHelper(win, "{\"+\":[{\"+\":[4,3]},{\"+\":[2,1]}]}", "(4+3)+(2+1)", (4 + 3) + (2 + 1))
	TestOperationMinMaxHelper(win, "{\"+\":[{\"+\":[1,{\"+\":[2,3]}]},4]}", "1+(2+3)+4", 1 + (2 + 3) + 4)
	TestOperationMinMaxHelper(win, "{\"+\":[{\"*\":[3,2]},1]}", "(3*2)+1", (3 * 2) + 1)
	TestOperationMinMaxHelper(win, "{\"+\":[1,{\"*\":[2,3]}]}", "1+(2*3)", 1 + (2 * 3))
	TestOperationMinMaxHelper(win, "{\"*\":[{\"+\":[1,2]},3]}", "(1+2)*3", (1 + 2) * 3)
	TestOperationMinMaxHelper(win, "{\"*\":[3,{\"+\":[2,1]}]}", "3*(2+1)", 3 * (2 + 1))
	TestOperationMinMaxHelper(win, "{\"*\":[{\"/\":[2,{\"+\":[3,4]}]},5]}", "2/(3+4)*5", 2 / (3 + 4) * 5)
	TestOperationMinMaxHelper(win, "{\"*\":[{\"*\":[5,{\"+\":[1,2]}]},{\"/\":[3,{\"+\":[4,{\"*\":[5,20]}]}]}]}", "5*(1+2)*3/(4+5*20)", 5 * (1 + 2) * 3 / (4 + 5 * 20))
	TestOperationMinMaxHelper(win, "{\"-\": [{\"-\": [{\"-\": [2,2]},2]},2]}", "(2)-(2)-(2)-(2)", (2) - (2) - (2) - (2))
	TestOperationMinMaxHelper(win, "{\"+\": [{\"+\": [{\"+\": [2,2]},2]},2]}", "(2)+(2)+(2)+(2)", (2) + (2) + (2) + (2))
	TestOperationMinMaxHelper(win, "{\"*\": [{\"*\": [{\"*\": [2,2]},2]},2]}", "(2)*(2)*(2)*(2)", (2) * (2) * (2) * (2))
	TestOperationMinMaxHelper(win, "{\"/\": [{\"/\": [{\"/\": [2,2]},2]},2]}", "(2)/(2)/(2)/(2)", (2) / (2) / (2) / (2))
	TestOperationMinMaxHelper(win, "{\"*\": [-1,2]}", "-(2)", -(2))
	TestOperationMinMaxHelper(win, "{\"-\": [{\"-\": [{\"-\": [2,{\"*\": [-1,2]}]},{\"*\": [-1,2]}]},{\"*\": [-1,2]}]}", "(2)--(2)--(2)--(2)", (2) - -(2) - -(2) - -(2))
	TestOperationMinMaxHelper(win, "{\"/\": [{\"/\": [{\"/\": [2,{\"*\": [-1,2]}]},{\"*\": [-1,2]}]},{\"*\": [-1,2]}]}", "(2)/-(2)/-(2)/-(2)", (2) / -(2) / -(2) / -(2))
	TestOperationMinMaxHelper(win, "{\"-\": [{\"-\": [{\"-\": [{\"*\": [-1,2]},{\"*\": [-1,2]}]},{\"*\": [-1,2]}]},{\"*\": [-1,2]}]}", "-(2)--(2)--(2)--(2)", -(2) - -(2) - -(2) - -(2))

	// empty parentheses must fail: verifies the 1-char buffer "(" is correctly rejected
	// by the caller after SFP_ParserEvaluatePossibleSign (with and without preceding sign)
	FailFormula("()")
	FailFormula("+()")
	FailFormula("-()")
End

static Function array()

	variable jsonID0, jsonID1

	jsonID0 = JSON_Parse("[]")
	jsonID1 = DirectToFormulaParser("[]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,[]]")
	jsonID1 = DirectToFormulaParser("[1,[]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[],1]")
	jsonID1 = DirectToFormulaParser("[[],1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[]]")
	jsonID1 = DirectToFormulaParser("[[]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1]")
	jsonID1 = DirectToFormulaParser("[1]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[1]]")
	jsonID1 = DirectToFormulaParser("[[1]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[[1]]]")
	jsonID1 = DirectToFormulaParser("[[[1]]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[0, [1, 2], 3]]")
	jsonID1 = DirectToFormulaParser("[[0, [1, 2], 3]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,2,3]")
	jsonID1 = DirectToFormulaParser("1,2,3")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID1 = DirectToFormulaParser("[1,2,3]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[1,2],3,4]")
	jsonID1 = DirectToFormulaParser("[[1,2],3,4]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,[2,3],4]")
	jsonID1 = DirectToFormulaParser("[1,[2,3],4]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,2,[3,4]]")
	jsonID1 = DirectToFormulaParser("[1,2,[3,4]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[0,1],[1,2],[2,3]]")
	jsonID1 = DirectToFormulaParser("[[0,1],[1,2],[2,3]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[0,1],[2,3],[4,5]]")
	jsonID1 = DirectToFormulaParser("[[0,1],[2,3],[4,5]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[0],[2,3],[4,5]]")
	jsonID1 = DirectToFormulaParser("[[0],[2,3],[4,5]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[0,1],[2],[4,5]]")
	jsonID1 = DirectToFormulaParser("[[0,1],[2],[4,5]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[[0,1],[2,3],[5]]")
	jsonID1 = DirectToFormulaParser("[[0,1],[2,3],[5]]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,{\"+\":[2,3]}]")
	jsonID1 = DirectToFormulaParser("1,2+3")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[{\"+\":[1,2]},3]")
	jsonID1 = DirectToFormulaParser("1+2,3")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[1,{\"/\":[5,{\"+\":[6,7]}]}]")
	jsonID1 = DirectToFormulaParser("1,5/(6+7)")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// positive sign before array is a no-op: verifies that the 1-char buffer "[" from "[]"
	// is accepted by SFP_ParserEvaluatePossibleSign (regression guard for the >= 1 assert)
	jsonID0 = JSON_Parse("[1,2]")
	jsonID1 = DirectToFormulaParser("+[1,2]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = JSON_Parse("[]")
	jsonID1 = DirectToFormulaParser("+[]")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	// failures that have to SFH_ASSERT
	FailFormula("1]")
	FailFormula("[1")
	FailFormula("0[1]")
	FailFormula("[1]2")
	FailFormula("[0,[1]2]")
	FailFormula("[0[1],2]")

End

static Function TestSweepFormulaArrayExecution()

	string win

	win = GetDataBrowserWithData()

	WAVE data = SFE_ExecuteFormula("[]", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_VAR(DimSize(data, ROWS), 0)
	CHECK_WAVE(data, NUMERIC_WAVE)

	ExecuteSweepFormulaCode(win, "[1,[]]", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "[[],1]", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "[[]]", expectFailure = 1)
End

static Function whiteSpace()

	variable jsonID0, jsonID1

	jsonID0 = DirectToFormulaParser("1+(2*3)")
	jsonID1 = DirectToFormulaParser(" 1 + (2 * 3) ")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = DirectToFormulaParser("(2+3)")
	jsonID1 = DirectToFormulaParser("(2+3)  ")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID0 = DirectToFormulaParser("1+(2*3)")
	jsonID1 = DirectToFormulaParser("\r1\r+\r(\r2\r*\r3\r)\r")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID1 = DirectToFormulaParser("\t1\t+\t(\t2\t*\t3\t)\t")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID1 = DirectToFormulaParser("\r\t1+\r\t\t(2*3)")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID1 = DirectToFormulaParser("\r\t1+\r\t# this is a \t comment\r\t(2*3)")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID1 = DirectToFormulaParser("\r\t1+\r\t# this is a \t comment\n\t(2*3)#2")
	CHECK_EQUAL_JSON(jsonID0, jsonID1)

	jsonID1 = DirectToFormulaParser("# this is a comment which does not calculate 1+1")
	CHECK_EQUAL_JSON(JSON_PARSE("null"), jsonID1)
End

Function CheckEqualFormulas(string ref, string formula)

	variable jsonID0, jsonID1

	jsonID0 = JSON_Parse(ref)
	jsonID1 = DirectToFormulaParser(formula)
	CHECK_EQUAL_JSON(jsonID0, jsonID1)
End

Function/WAVE FakeSweepDataGeneratorAPF0(WAVE sweep, variable numChannels)

	variable pnts = 9

	Redimension/D/N=(pnts, numChannels) sweep
	sweep[0][] = 10
	sweep[1][] = 20
	sweep[2][] = 30
	sweep[3][] = 10
	sweep[4][] = 20
	sweep[5][] = 30
	sweep[6][] = 10
	sweep[7][] = 20
	sweep[8][] = 30

	SetScale x, 0, 0, "ms", sweep

	return sweep
End

Function/WAVE FakeSweepDataGeneratorAPF1(WAVE sweep, variable numChannels)

	variable pnts = 9

	Redimension/D/N=(pnts, numChannels) sweep
	sweep[0][] = 30
	sweep[1][] = 10
	sweep[2][] = 30
	sweep[3][] = 10
	sweep[4][] = 30
	sweep[5][] = 10
	sweep[6][] = 30
	sweep[7][] = 10
	sweep[8][] = 30

	SetScale x, 0, 0, "ms", sweep

	return sweep
End

static Function TestPlotting()

	string traces

	variable minimum, maximum, i, pos
	string win, gInfo, tmpStr, refStr

	string sweepBrowser = CreateFakeSweepBrowser_IGNORE()
	DFREF  dfr          = BSP_GetFolder(sweepBrowser, MIES_BSP_PANEL_FOLDER)
	string winBase      = BSP_GetFormulaGraph(sweepBrowser)

	string strArray2D         = "[range(10), range(10,20), range(10), range(10,20)]"
	string strArray1D         = "range(4)"
	string strScale1D         = "time(setscale(range(4),x,1,0.1))"
	string strArray0D         = "1"
	string strCombined        = "[1, 2] vs [3, 4]\rand\r[5, 6] vs [7, 8]\rand\r[9, 10]\rand\r"
	string strCombinedPartial = "[1, 2] vs [1, 2]\rand\r[1?=*, 2] vs [1, 2]"
	string strWith            = "[1, 2] vs [3, 4] \rwith\r[2, 3] vs [3, 4]\rand\r[5, 6]  vs [7, 8] \rwith\r[2, 3] vs [7, 8] \rwith\r[4, 5] vs [7, 8]\rand\r[9, 10]"

	// Reference data waves must be moved out of the working DF for the further tests as
	// calling the FormulaPlotter later kills the working DF
	WAVE globalarray2D = SFE_ExecuteFormula(strArray2D, sweepBrowser, singleResult = 1, useVariables = 0)
	Duplicate/FREE globalarray2D, array2D, array2Dvs, array2DAsX
	JWN_SetStringInWaveNote(array2D, SF_META_FORMULA, strArray2D)
	JWN_SetStringInWaveNote(array2Dvs, SF_META_FORMULA, strArray2D + " ")
	WAVE globalarray1D = SFE_ExecuteFormula(strArray1D, sweepBrowser, singleResult = 1, useVariables = 0)
	Duplicate/FREE globalarray1D, array1D, array1Dvs, array1DAsX
	JWN_SetStringInWaveNote(array1D, SF_META_FORMULA, strArray1D)
	JWN_SetStringInWaveNote(array1Dvs, SF_META_FORMULA, strArray1D + " ")
	WAVE globalarray0D = SFE_ExecuteFormula(strArray0D, sweepBrowser, singleResult = 1, useVariables = 0)
	Duplicate/FREE globalarray0D, array0D
	JWN_SetStringInWaveNote(array0D, SF_META_FORMULA, strArray0D)
	WAVE globalscale1D = SFE_ExecuteFormula(strScale1D, sweepBrowser, singleResult = 1, useVariables = 0)
	Duplicate/FREE globalscale1D, scale1D
	JWN_SetStringInWaveNote(scale1D, SF_META_FORMULA, strScale1D)

	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray2D)
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	REQUIRE_EQUAL_VAR(ItemsInList(traces), DimSize(array2D, COLS))
	WAVE wvY = TraceNameToWaveRef(win, StringFromList(0, traces))
	REQUIRE_EQUAL_WAVES(array2D, wvY)

	// one to many
	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray1D + " vs " + strArray2D); DoUpdate
	traces = TraceNameList(win, ";", 0x1)
	REQUIRE_EQUAL_VAR(ItemsInList(traces), DimSize(array2D, COLS))
	WAVE wvX = XWaveRefFromTrace(win, StringFromList(0, traces))
	REQUIRE_EQUAL_WAVES(wvX, array2DAsX)
	WAVE wvY = TraceNameToWaveRef(win, StringFromList(0, traces))
	Redimension/N=(-1, 0) wvY
	REQUIRE_EQUAL_WAVES(wvY, array1Dvs)
	[minimum, maximum] = GetAxisRange(win, "bottom", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(array2D))
	REQUIRE_EQUAL_VAR(maximum, WaveMax(array2D))
	[minimum, maximum] = GetAxisRange(win, "left", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(array1D))
	REQUIRE_EQUAL_VAR(maximum, WaveMax(array1D))
	MIES_SF#SF_FormulaPlotter(sweepBrowser, strScale1D + " vs " + strArray2D); DoUpdate
	[minimum, maximum] = GetAxisRange(win, "left", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(scale1D))
	REQUIRE_CLOSE_VAR(maximum, WaveMax(scale1D))

	// many to one
	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray2D + " vs " + strArray1D); DoUpdate
	traces = TraceNameList(win, ";", 0x1)
	REQUIRE_EQUAL_VAR(ItemsInList(traces), DimSize(array2D, COLS))
	WAVE wvY = TraceNameToWaveRef(win, StringFromList(0, traces))
	REQUIRE_EQUAL_WAVES(wvY, array2Dvs)
	WAVE wvX = XWaveRefFromTrace(win, StringFromList(0, traces))
	Redimension/N=(-1, 0) wvX
	REQUIRE_EQUAL_WAVES(wvX, array1DAsX)
	[minimum, maximum] = GetAxisRange(win, "bottom", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(array1D))
	REQUIRE_EQUAL_VAR(maximum, WaveMax(array1D))
	[minimum, maximum] = GetAxisRange(win, "left", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(array2D))
	REQUIRE_EQUAL_VAR(maximum, WaveMax(array2D))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray2D + " vs range(3)"); DoUpdate
	traces = TraceNameList(win, ";", 0x1)
	REQUIRE_EQUAL_VAR(ItemsInList(traces), DimSize(array2D, COLS))
	[minimum, maximum] = GetAxisRange(win, "bottom", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(maximum, array1D[2])

	MIES_SF#SF_FormulaPlotter(sweepBrowser, "time(setscale(range(4),x,1,0.1)) vs [range(10), range(10,20), range(10), range(10,20)]"); DoUpdate
	[minimum, maximum] = GetAxisRange(win, "left", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(scale1D))
	REQUIRE_CLOSE_VAR(maximum, WaveMax(scale1D))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray1D + " vs " + strArray1D); DoUpdate
	traces = TraceNameList(win, ";", 0x1)
	REQUIRE_EQUAL_VAR(ItemsInList(traces), 1)
	[minimum, maximum] = GetAxisRange(win, "left", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(array1D))
	REQUIRE_CLOSE_VAR(maximum, WaveMax(array1D))
	[minimum, maximum] = GetAxisRange(win, "bottom", mode = AXIS_RANGE_INC_AUTOSCALED)
	REQUIRE_EQUAL_VAR(minimum, WaveMin(array1D))
	REQUIRE_CLOSE_VAR(maximum, WaveMax(array1D))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray2D + " vs " + strArray2D); DoUpdate
	traces = TraceNameList(win, ";", 0x1)
	REQUIRE_EQUAL_VAR(ItemsInList(traces), DimSize(array2D, COLS))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray1D + " vs " + strArray1D); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), 1)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray1D + " vs " + strArray0D); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), DimSize(array1D, ROWS))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray0D + " vs " + strArray1D); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), DimSize(array1D, ROWS))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strArray0D + " vs " + strArray0D); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), DimSize(array0D, ROWS))

	// plotting of unaligned data
	MIES_SF#SF_FormulaPlotter(sweepBrowser, "range(10) vs range(5)"); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), floor(10 / 5))
	MIES_SF#SF_FormulaPlotter(sweepBrowser, "range(5) vs range(10)"); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), floor(10 / 5))
	MIES_SF#SF_FormulaPlotter(sweepBrowser, "range(3) vs range(90)"); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), floor(90 / 3))
	MIES_SF#SF_FormulaPlotter(sweepBrowser, "range(3) vs range(7)"); DoUpdate
	REQUIRE_EQUAL_VAR(ItemsInList(TraceNameList(win, ";", 0x1)), floor(7 / 3))

	MIES_SF#SF_FormulaPlotter(sweepBrowser, "[0...3],[1...4] vs 1"); DoUpdate
	WAVE wvX = WaveRefIndexed(win, 0, 2)
	CHECK_EQUAL_VAR(DimSize(wvX, ROWS), 2)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strCombined, dmMode = SF_DM_NORMAL); DoUpdate
	DFREF dfr = SF_GetBrowserDF(sweepBrowser)

	WAVE wvY0 = GetSweepFormulaY(dfr, 0)
	WAVE wvX0 = GetSweepFormulaX(dfr, 0)
	WAVE wvY1 = GetSweepFormulaY(dfr, 1)
	WAVE wvX1 = GetSweepFormulaX(dfr, 1)
	Make/FREE/D wvY0ref = {{1, 2}}
	CHECK_EQUAL_WAVES(wvY0, wvY0ref, mode = WAVE_DATA)
	Make/FREE/D wvX0ref = {{3, 4}}
	CHECK_EQUAL_WAVES(wvX0, wvX0ref)
	Make/FREE/D wvY1ref = {{5, 6}}
	CHECK_EQUAL_WAVES(wvY1, wvY1ref, mode = WAVE_DATA)
	Make/FREE/D wvX1ref = {{7, 8}}
	CHECK_EQUAL_WAVES(wvX1, wvX1ref)

	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	KillWindow/Z $win
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	KillWindow/Z $win
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "2"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	KillWindow/Z $win

	try
		MIES_SF#SF_FormulaPlotter(sweepBrowser, strCombinedPartial, dmMode = SF_DM_NORMAL)
		FAIL()
	catch
		PASS()
	endtry
	DoUpdate
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strCombined, dmMode = SF_DM_SUBWINDOWS); DoUpdate
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	for(i = 0; i < 4; i += 1)
		gInfo = GuideInfo(win, "HOR" + num2istr(i))
		CHECK_NON_EMPTY_STR(gInfo)
		pos = NumberByKey("RELPOSITION", gInfo)
		CHECK_CLOSE_VAR(pos, i / 3, tol = 0.01)
		pos = NumberByKey("HORIZONTAL", gInfo)
		CHECK_EQUAL_VAR(pos, 1)
		tmpStr = StringByKey("GUIDE1", gInfo)
		refStr = "FT"
		CHECK_EQUAL_STR(tmpStr, refStr)
		tmpStr = StringByKey("GUIDE2", gInfo)
		refStr = "FB"
		CHECK_EQUAL_STR(tmpStr, refStr)
	endfor
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "2"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)

	try
		MIES_SF#SF_FormulaPlotter(sweepBrowser, "[abc,def]")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strWith)
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	WAVE wvWin0Y0 = WaveRefIndexed(win, 0, 1)
	WAVE wvWin0Y1 = WaveRefIndexed(win, 1, 1)
	WAVE wvWin0X0 = WaveRefIndexed(win, 0, 2)
	WAVE wvWin0X1 = WaveRefIndexed(win, 1, 2)
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	WAVE wvWin1Y0 = WaveRefIndexed(win, 0, 1)
	WAVE wvWin1Y1 = WaveRefIndexed(win, 1, 1)
	WAVE wvWin1Y2 = WaveRefIndexed(win, 2, 1)
	WAVE wvWin1X0 = WaveRefIndexed(win, 0, 2)
	WAVE wvWin1X1 = WaveRefIndexed(win, 1, 2)
	WAVE wvWin1X2 = WaveRefIndexed(win, 2, 2)
	win = winBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "2"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	WAVE wvWin2Y0 = WaveRefIndexed(win, 0, 1)
	WAVE wvY0     = GetSweepFormulaY(dfr, 0)
	WAVE wvX0     = GetSweepFormulaX(dfr, 0)
	WAVE wvY1     = GetSweepFormulaY(dfr, 1)
	WAVE wvX1     = GetSweepFormulaX(dfr, 1)
	WAVE wvY2     = GetSweepFormulaY(dfr, 2)
	WAVE wvX2     = GetSweepFormulaX(dfr, 2)
	WAVE wvY3     = GetSweepFormulaY(dfr, 3)
	WAVE wvX3     = GetSweepFormulaX(dfr, 3)
	WAVE wvY4     = GetSweepFormulaY(dfr, 4)
	WAVE wvX4     = GetSweepFormulaX(dfr, 4)
	WAVE wvY5     = GetSweepFormulaY(dfr, 5)
	Make/FREE/D wvXref = {{3, 4}}
	CHECK_EQUAL_WAVES(wvX0, wvXref)
	CHECK_EQUAL_WAVES(wvX1, wvXref)
	CHECK_EQUAL_WAVES(wvWin0X0, wvX0)
	CHECK_EQUAL_WAVES(wvWin0X1, wvX1)
	Make/FREE/D wvXref = {{7, 8}}
	CHECK_EQUAL_WAVES(wvX2, wvXref)
	CHECK_EQUAL_WAVES(wvX3, wvXref)
	CHECK_EQUAL_WAVES(wvX4, wvXref)
	CHECK_EQUAL_WAVES(wvWin1X0, wvX2)
	CHECK_EQUAL_WAVES(wvWin1X1, wvX3)
	CHECK_EQUAL_WAVES(wvWin1X2, wvX4)
	Make/FREE/D wvYref = {{1, 2}}
	CHECK_EQUAL_WAVES(wvY0, wvYref, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(wvWin0Y0, wvY0)
	Make/FREE/D wvYref = {{2, 3}}
	CHECK_EQUAL_WAVES(wvY1, wvYref, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(wvWin0Y1, wvY1)
	Make/FREE/D wvYref = {{5, 6}}
	CHECK_EQUAL_WAVES(wvY2, wvYref, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(wvWin1Y0, wvY2)
	Make/FREE/D wvYref = {{2, 3}}
	CHECK_EQUAL_WAVES(wvY3, wvYref, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(wvWin1Y1, wvY3)
	Make/FREE/D wvYref = {{4, 5}}
	CHECK_EQUAL_WAVES(wvY4, wvYref, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(wvWin1Y2, wvY4)
	Make/FREE/D wvYref = {{9, 10}}
	CHECK_EQUAL_WAVES(wvY5, wvYref, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(wvWin2Y0, wvY5)
End

static Function TestPlottingWithTablesSubWindows()

	string win, winBaseTable, winBaseGraph, subwinTable0, subwinTable1, subwinTable2, subwinGraph0, subwinGraph1
	string traceName, tInfo, recMacro

	string sweepBrowser = CreateFakeSweepBrowser_IGNORE()
	DFREF  dfr          = BSP_GetFolder(sweepBrowser, MIES_BSP_PANEL_FOLDER)
	string winBase      = MIES_SF#SF_GetFormulaWinNameTemplate(sweepBrowser)

	string strSimpleTable          = "table(1)"
	string strSimpleTableWithTable = "table(1)\rwith\rtable(2)"
	string strSimpleTableWithPlot  = "table(1)\rwith\r2"
	string strSimpleTableVsX       = "table(1) vs 2"
	string strSimpleTableAndTable  = "table(1)\rand\rtable(2)"
	string strSimpleTableAndPlot   = "table(1)\rand\r2"
	string strSimpleTableDataset   = "table(dataset(1,2))"
	string strMixingChain          = "2\rwith\rtable(3)\rwith\r4\rwith\rtable(5)"

	winBaseTable = winBase + SF_WINNAME_SUFFIX_TABLE
	winBaseGraph = winBase + SF_WINNAME_SUFFIX_GRAPH
	subwinTable0 = winBaseTable + "#" + SF_WINNAME_SUFFIX_TABLE + "0"
	subwinTable1 = winBaseTable + "#" + SF_WINNAME_SUFFIX_TABLE + "1"
	subwinTable2 = winBaseTable + "#" + SF_WINNAME_SUFFIX_TABLE + "2"
	subwinGraph0 = winBaseGraph + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	subwinGraph1 = winBaseGraph + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTable)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 0)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 0)
	WAVE wv = WaveRefIndexed(subwinTable0, 0, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{1}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable0, 1, 3)
	CHECK_WAVE(wv, NULL_WAVE)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableWithTable)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 0)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 0)
	WAVE wv = WaveRefIndexed(subwinTable0, 0, 3) // data column first table
	CHECK_EQUAL_WAVES(wv, {{1}}, mode = WAVE_DATA)
	WAVE wv = WaveRefIndexed(subwinTable0, 1, 3) // data column second table
	CHECK_EQUAL_WAVES(wv, {{2}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable0, 2, 3)
	CHECK_WAVE(wv, NULL_WAVE)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableWithPlot)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 0)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinGraph0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinGraph1), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableVsX)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 0)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableAndTable)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable2), 0)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 0)
	WAVE wv = WaveRefIndexed(subwinTable0, 0, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{1}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable0, 1, 3)
	CHECK_WAVE(wv, NULL_WAVE)
	WAVE wv = WaveRefIndexed(subwinTable1, 0, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{2}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable1, 1, 3)
	CHECK_WAVE(wv, NULL_WAVE)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableAndPlot)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 0)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinGraph0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinGraph1), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableDataset)
	WAVE wv = WaveRefIndexed(subwinTable0, 0, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{1}}, mode = WAVE_DATA)
	WAVE wv = WaveRefIndexed(subwinTable0, 1, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{2}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable0, 2, 3)
	CHECK_WAVE(wv, NULL_WAVE)

	KillWaves/Z waveWithDimlabels
	Make/N=1 waveWithDimlabels = 1
	SetDimLabel ROWS, 0, LABEL, waveWithDimlabels
	string wPath = GetWavesDataFolder(waveWithDimlabels, 2)
	MIES_SF#SF_FormulaPlotter(sweepBrowser, "table(wave(\"" + wPath + "\"))")
	WAVE wv = WaveRefIndexed(subwinTable0, 0, 3) // dimlabel column
	CHECK_EQUAL_WAVES(wv, {{1}}, mode = WAVE_DATA)
	WAVE wv = WaveRefIndexed(subwinTable0, 1, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{1}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable0, 2, 3) // end of data
	CHECK_WAVE(wv, NULL_WAVE)

	KillWaves/Z waveWithDimlabels

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strMixingChain)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinTable1), 0)
	WAVE wv = WaveRefIndexed(subwinTable0, 0, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{3}}, mode = WAVE_DATA)
	WAVE wv = WaveRefIndexed(subwinTable0, 1, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{5}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(subwinTable0, 2, 3)
	CHECK_WAVE(wv, NULL_WAVE)
	CHECK_EQUAL_VAR(WindowExists(winBaseGraph), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinGraph0), 1)
	CHECK_EQUAL_VAR(WindowExists(subwinGraph1), 0)
	traceName = TraceNameList(subwinGraph0, ";", 1)
	traceName = StringFromList(0, traceName)
	tInfo     = TraceInfo(subwinGraph0, traceName, 0)
	recMacro  = tInfo[strsearch(tInfo, ";RECREATION:", 0) + 12, Inf]
	CHECK_GE_VAR(WhichListItem("marker(x)=19", recMacro), 0)
	CHECK_GE_VAR(WhichListItem("mode(x)=3", recMacro), 0)
End

static Function TestPlottingWithTablesNormal()

	string win, winBase, winBaseTable
	string traceName, tInfo, recMacro

	string sweepBrowser = CreateFakeSweepBrowser_IGNORE()
	DFREF  dfr          = BSP_GetFolder(sweepBrowser, MIES_BSP_PANEL_FOLDER)
	string baseName     = MIES_SF#SF_GetFormulaWinNameTemplate(sweepBrowser)

	string strSimpleTable          = "table(1)"
	string strSimpleTableWithTable = "table(1)\rwith\rtable(2)"
	string strSimpleTableWithPlot  = "table(1)\rwith\r2"
	string strSimpleTableVsX       = "table(1) vs 2"
	string strSimpleTableAndTable  = "table(1)\rand\rtable(2)"
	string strSimpleTableAndPlot   = "table(1)\rand\r2"
	string strMixingChain          = "2\rwith\rtable(3)\rwith\r4\rwith\rtable(5)"

	winBase      = baseName + "graph"
	winBaseTable = baseName + "table"

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTable, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase), 0)

	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "0"), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableWithTable, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "0"), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableWithPlot, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBase + "1"), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableVsX, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "1"), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableAndTable, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "2"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "0"), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strSimpleTableAndPlot, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBase + "1"), 0)

	MIES_SF#SF_FormulaPlotter(sweepBrowser, strMixingChain, dmMode = SF_DM_NORMAL)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBaseTable + "1"), 0)
	CHECK_EQUAL_VAR(WindowExists(winBase + "0"), 1)
	CHECK_EQUAL_VAR(WindowExists(winBase + "1"), 0)
	WAVE wv = WaveRefIndexed(winBaseTable + "0", 0, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{3}}, mode = WAVE_DATA)
	WAVE wv = WaveRefIndexed(winBaseTable + "0", 1, 3) // data column
	CHECK_EQUAL_WAVES(wv, {{5}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(winBaseTable + "0", 2, 3)
	CHECK_WAVE(wv, NULL_WAVE)
	WAVE wv = WaveRefIndexed(winBase + "0", 0, 3)
	CHECK_EQUAL_WAVES(wv, {{2}}, mode = WAVE_DATA)
	WAVE wv = WaveRefIndexed(winBase + "0", 1, 3)
	CHECK_EQUAL_WAVES(wv, {{4}}, mode = WAVE_DATA)
	WAVE/Z wv = WaveRefIndexed(winBase + "0", 2, 3)
	CHECK_WAVE(wv, NULL_WAVE)
	traceName = TraceNameList(winBase + "0", ";", 1)
	traceName = StringFromList(0, traceName)
	tInfo     = TraceInfo(winBase + "0", traceName, 0)
	recMacro  = tInfo[strsearch(tInfo, ";RECREATION:", 0) + 12, Inf]
	CHECK_GE_VAR(WhichListItem("marker(x)=19", recMacro), 0)
	CHECK_GE_VAR(WhichListItem("mode(x)=3", recMacro), 0)
End

// UTF_TD_GENERATOR DataGenerators#SweepFormulaWindowModes
static Function TestPlottingInfoRestore([variable var])

	string sweepBrowser, baseName
	string code, tracename, cursorInfo, annoInfo, axInfo, firstWin, secondWin
	variable windowMode = var

	sweepBrowser = CreateFakeSweepBrowser_IGNORE()
	DFREF dfr = BSP_GetFolder(sweepBrowser, MIES_BSP_PANEL_FOLDER)
	baseName = MIES_SF#SF_GetFormulaWinNameTemplate(sweepBrowser)

	code = "[1, 3, 4]\r and\r [2, 3] vs [4,5]"

	MIES_SF#SF_FormulaPlotter(sweepBrowser, code, dmMode = windowMode)

	if(windowMode == SF_DM_NORMAL)
		firstWin  = baseName + "graph0"
		secondWin = baseName + "graph1"
	else
		firstWin  = baseName + "graph#graph0"
		secondWin = baseName + "graph#graph1"
	endif

	INFO(firstWin)
	CHECK(WindowExists(firstWin))

	INFO(secondWin)
	CHECK(WindowExists(secondWin))

	ShowInfo/CP=1/W=$GetMainWindow(firstWin)
	tracename = StringFromList(0, TraceNameList(firstwin, ";", 1 + 2))
	Cursor/W=$firstwin C, $tracename, 2
	Cursor/W=$firstwin D, $tracename, 1

	Legend/C/W=$firstwin/N=$SF_ANNOTATION_NAME/X=30/Y=60

	// adapt left axis viewport
	SetAxis/W=$firstwin left, 2.5, 3.5

	ShowInfo/CP=2/W=$GetMainWindow(secondWin)
	tracename = StringFromList(0, TraceNameList(secondWin, ";", 1 + 2))
	Cursor/P/W=$secondWin E, $tracename, 1
	Cursor/P/W=$secondWin F, $tracename, 0
	Legend/C/W=$secondWin/N=$SF_ANNOTATION_NAME/X=40/Y=90

	// cheat, so that the user selection is kept
	SVAR lastCode = $GetLastSweepFormulaCode(dfr)
	lastCode = code

	// now plot it again
	MIES_SF#SF_FormulaPlotter(sweepBrowser, code, dmMode = windowMode)

	// and check cursor and annotation positions

	cursorInfo = CsrInfo(C, firstWin)
	INFO(cursorInfo)
	CHECK_EQUAL_VAR(NumberByKey("POINT", cursorInfo), 2)

	cursorInfo = CsrInfo(D, firstWin)
	INFO(cursorInfo)
	CHECK_EQUAL_VAR(NumberByKey("POINT", cursorInfo), 1)

	annoInfo = StringByKey("FLAGS", AnnotationInfo(firstWin, SF_ANNOTATION_NAME))

	CHECK_EQUAL_VAR(NumberByKey("X", annoInfo, "=", "/"), 30)
	CHECK_EQUAL_VAR(NumberByKey("Y", annoInfo, "=", "/"), 60)

	axInfo = AxisInfo(firstWin, "left")
	INFO(axInfo)
	CHECK_EQUAL_STR(StringByKey("SETAXISCMD", axInfo), "SetAxis left 2.5,3.5")

	cursorInfo = CsrInfo(E, secondWin)
	INFO(cursorInfo)
	CHECK_EQUAL_VAR(NumberByKey("POINT", cursorInfo), 1)

	cursorInfo = CsrInfo(F, secondWin)
	INFO(cursorInfo)
	CHECK_EQUAL_VAR(NumberByKey("POINT", cursorInfo), 0)

	annoInfo = StringByKey("FLAGS", AnnotationInfo(secondWin, SF_ANNOTATION_NAME))

	INFO(annoInfo)
	CHECK_EQUAL_VAR(NumberByKey("X", annoInfo, "=", "/"), 40)

	INFO(annoInfo)
	CHECK_EQUAL_VAR(NumberByKey("Y", annoInfo, "=", "/"), 90)
End

static Function TestSFPreprocessor()

	string input, output
	string refOutput

	input     = ""
	refOutput = ""
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "\r\r\r"
	refOutput = "\r\r\r"
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "text\rtext\r"
	refOutput = "text\rtext\r"
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "# comment"
	refOutput = ""
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "text#comment"
	refOutput = "text"
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "text####comment"
	refOutput = "text"
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "text####comment#comment#comment##comment"
	refOutput = "text"
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)

	input     = "text#comment\rtext#comment\rtext"
	refOutput = "text\rtext\rtext"
	output    = MIES_SF#SF_PreprocessInput(input)
	CHECK_EQUAL_STR(output, refOutput)
End

// UTF_TD_GENERATOR DataGenerators#SweepFormulaFunctionsWithSweepsArgument
static Function AvoidAssertingOutWithNoSweeps([string str])

	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	MIES_DB#DB_LockToDevice(win, device)
	win = GetCurrentWindow()

	WAVE/WAVE dataRef = SFE_ExecuteFormula(str, win, useVariables = 0)
	CHECK_EQUAL_VAR(DimSize(dataRef, ROWS), 0)
End

// UTF_TD_GENERATOR DataGenerators#TestHelpNotebookGetter_IGNORE
static Function TestHelpNotebook([string str])

	string browser, headLine, helpText, sfHelpWin

	browser = DB_OpenDataBrowser()

	sfHelpWin = BSP_GetSFHELP(browser)
	headLine  = MIES_BSP#BSP_GetHelpOperationHeadline(str)

	INFO("Op: %s", s0 = str)

	helpText = MIES_BSP#BSP_RetrieveSFHelpTextImpl(sfHelpWin, headLine, "to_top_" + str)
	CHECK_PROPER_STR(helpText)

	CHECK_EQUAL_VAR(DB_SFHelpJumpToLine(headLine), 0)
End

static Function NonExistingOperation()

	string win, str

	win = GetDataBrowserWithData()

	str = "bogusOp(1,2,3)"
	try
		// this is currently caught by an additional check specifically for automated testing
		// but it would also cause an Abort in the main code
		WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry
End

static Function ZeroSizedSubArrayTest()

	STRUCT SF_ExecutionData exd

	exd.graph  = GetDataBrowserWithData()
	exd.jsonId = JSON_Parse("[]")
	WAVE wTextRef = MIES_SFE#SFE_FormulaExecutor(exd)
	CHECK(IsTextWave(wTextRef))
	CHECK_EQUAL_VAR(DimSize(wTextRef, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(wTextRef, COLS), 0)
	WAVE/WAVE wRefResult = MIES_SF#SF_ResolveDataset(wTextRef)
	CHECK_EQUAL_VAR(DimSize(wRefResult, ROWS), 1)
	CHECK_EQUAL_VAR(DimSize(wRefResult, COLS), 0)
	WAVE wv = wRefResult[0]
	CHECK_EQUAL_VAR(DimSize(wv, ROWS), 0)
End

static Function/WAVE TestAverageOverSweeps_CreateData(variable val, variable channelNumber, variable channelType, variable sweepNo)

	Make/FREE data = val
	JWN_SetNumberInWaveNote(data, SF_META_CHANNELNUMBER, channelNumber)
	JWN_SetNumberInWaveNote(data, SF_META_CHANNELTYPE, channelType)
	JWN_SetNumberInWaveNote(data, SF_META_SWEEPNO, sweepNo)

	return data
End

static Function/WAVE TestAverageOverSweeps_CheckMeta(WAVE data, variable channelNumber, variable channelType, variable firstSweep)

	variable val

	val = JWN_GetNumberFromWaveNote(data, SF_META_CHANNELNUMBER)
	CHECK_EQUAL_VAR(channelNumber, val)
	val = JWN_GetNumberFromWaveNote(data, SF_META_CHANNELTYPE)
	CHECK_EQUAL_VAR(channelType, val)
	val = JWN_GetNumberFromWaveNote(data, SF_META_ISAVERAGED)
	CHECK_EQUAL_VAR(1, val)

	return data
End

static Function TestAverageOverSweeps()

	Make/FREE/WAVE/N=6 input

	WAVE data0 = TestAverageOverSweeps_CreateData(1, 1, 1, 0)
	WAVE data1 = TestAverageOverSweeps_CreateData(3, 1, 1, 1)

	WAVE data2 = TestAverageOverSweeps_CreateData(3, 2, 1, 2)
	WAVE data3 = TestAverageOverSweeps_CreateData(5, 2, 1, 3)

	WAVE data4 = TestAverageOverSweeps_CreateData(5, 1, 1, NaN)
	WAVE data5 = TestAverageOverSweeps_CreateData(7, 1, 1, NaN)

	input[0] = data0
	input[1] = data1
	input[2] = data2
	input[3] = data3
	input[4] = data4
	input[5] = data5

	WAVE/WAVE output = MIES_SFO#SFO_AverageDataOverSweeps(input)
	CHECK_EQUAL_VAR(3, DimSize(output, ROWS))
	WAVE data = output[0]
	Make/FREE dataRef = 2
	CHECK_EQUAL_WAVES(dataRef, data, mode = WAVE_DATA)
	TestAverageOverSweeps_CheckMeta(data, 1, 1, 0)

	WAVE data = output[1]
	Make/FREE dataRef = 4
	CHECK_EQUAL_WAVES(dataRef, data, mode = WAVE_DATA)
	TestAverageOverSweeps_CheckMeta(data, 2, 1, 2)

	WAVE data = output[2]
	Make/FREE dataRef = 6
	CHECK_EQUAL_WAVES(dataRef, data, mode = WAVE_DATA)
	TestAverageOverSweeps_CheckMeta(data, NaN, NaN, NaN)

End

static Function TestLegendShrink()

	string str, result
	string strRef

	str    = "\s(T000000d0_Sweep_0_AD1) Sweep 0 AD1\r\s(T000000d1_Sweep_1_AD1) Sweep 1 AD1\r\s(T000000d2_Sweep_2_AD1) Sweep 2 AD1"
	strref = "\s(T000000d0_Sweep_0_AD1)Sweeps 0-2 AD1"
	result = MIES_SF#SF_ShrinkLegend(str)
	CHECK_EQUAL_STR(strRef, result)

	str    = "\s(T000000d0_Sweep_0_AD1) Sweep 0 AD1\r\s(T000000d1_Sweep_1_AD1) Sweep 1 AD1\r\s(T000000d2_Sweep_2_AD1) Sweep 2 AD2"
	strref = str
	result = MIES_SF#SF_ShrinkLegend(str)
	CHECK_EQUAL_STR(strRef, result)

	str    = "\s(T000000d0_Sweep_0_AD1) Sweep 0 AD1\r\s(T000000d1_Sweep_1_AD1) Sweep 1 AD1\r\s(T000000d2_Sweep_2_AD1) operation Sweep 2 AD1"
	strref = "\s(T000000d0_Sweep_0_AD1)Sweeps 0-1 AD1\r\s(T000000d2_Sweep_2_AD1)operation Sweep 2 AD1"
	result = MIES_SF#SF_ShrinkLegend(str)
	CHECK_EQUAL_STR(strRef, result)

	str    = "\s(T000000d0_Sweep_0_AD1) Sweep 0 AD1\r\s(T000000d1_Sweep_1_AD1) Sweep 1 AD1\r\s(T000000d2_Sweep_2_AD1) Sweep 23 AD1"
	strref = "\s(T000000d0_Sweep_0_AD1)Sweeps 0-1,23 AD1"
	result = MIES_SF#SF_ShrinkLegend(str)
	CHECK_EQUAL_STR(strRef, result)

	str    = "some other Sweep legend"
	strref = str
	result = MIES_SF#SF_ShrinkLegend(str)
	CHECK_EQUAL_STR(strRef, result)
End

static Function BrowserGraphConnectionWorks()

	string formulaGraph, browser, result

	browser = GetDataBrowserWithData()

	formulaGraph = CreateFormulaGraphForBrowser(browser)

	result = SFH_GetBrowserForFormulaGraph(formulaGraph)
	CHECK_EQUAL_STR(result, browser)

	result = SFH_GetFormulaPanelFromBrowser(browser, SF_DISPLAYTYPE_GRAPH)
	CHECK_EQUAL_STR(result, formulaGraph)

	result = SFH_GetFormulaPanelFromBrowser("I don't exist", SF_DISPLAYTYPE_GRAPH)
	CHECK_EMPTY_STR(result)
End

static Function TestArgSetup()

	string win, device, formula, argSetupStack, argSetup, str
	variable numResults, jsonId, jsonId1

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0, sweepGen = FakeSweepDataGeneratorAPF0)
	win = CreateFakeSweepData(win, device, sweepNo = 1, sweepGen = FakeSweepDataGeneratorAPF1)

	formula = "apfrequency(data(select(selrange(cursors(A,B)),selchannels(AD),selsweeps(0,1),selvis(all))), 3, 15, time, normoversweepsmin,time)"
	WAVE/WAVE outputRef = SFE_ExecuteFormula(formula, win, useVariables = 0)
	argSetupStack = JWN_GetStringFromWaveNote(outputRef, SF_META_ARGSETUPSTACK)
	jsonId        = JSON_Parse(argSetupStack)
	CHECK_NEQ_VAR(jsonId, NaN)

	argSetup = JSON_GetString(jsonId, "/0")
	jsonId1  = JSON_Parse(argSetup)
	CHECK_NEQ_VAR(jsonId1, NaN)

	str = JSON_GetString(jsonId1, "/Operation")
	CHECK_EQUAL_STR(str, "data")
	JSON_Release(jsonId1)

	argSetup = JSON_GetString(jsonId, "/1")
	jsonId1  = JSON_Parse(argSetup)
	CHECK_NEQ_VAR(jsonId1, NaN)

	str = JSON_GetString(jsonId1, "/Operation")
	CHECK_EQUAL_STR(str, "apfrequency")
	str = JSON_GetString(jsonId1, "/Level")
	CHECK_EQUAL_STR(str, "15")
	str = JSON_GetString(jsonId1, "/Method")
	CHECK_EQUAL_STR(str, "Instantaneous Pair")
	str = JSON_GetString(jsonId1, "/Normalize")
	CHECK_EQUAL_STR(str, "normoversweepsmin")
	str = JSON_GetString(jsonId1, "/ResultType")
	CHECK_EQUAL_STR(str, "time")
	str = JSON_GetString(jsonId1, "/XAxisType")
	CHECK_EQUAL_STR(str, "time")
	JSON_Release(jsonId1)

	JSON_Release(jsonId)

	Make/FREE/T wAnnotations = {"\s(T000000d0_apfrequency_data_Sweep_0_AD0)apfrequency data Sweeps 0-8,145 AD0", "\s(T000010d0_apfrequency_data_Sweep_0_AD0)apfrequency data Sweeps 0-8,145 AD0"}
	Make/FREE/T formulaArgSetup = {"{\n\"0\": \"{\\n\\\"Operation\\\": \\\"data\\\"\\n}\",\n\"1\": \"{\\n\\\"Level\\\": \\\"100\\\",\\n\\\"Method\\\": \\\"Instantaneous Pair\\\",\\n\\\"Normalize\\\": \\\"normoversweepsavg\\\",\\n\\\"Operation\\\": \\\"apfrequency\\\",\\n\\\"ResultType\\\": \\\"freq\\\",\\n\\\"XAxisType\\\": \\\"count\\\"\\n}\"}", \
	                               "{\n\"0\": \"{\\n\\\"Operation\\\": \\\"data\\\"\\n}\",\n\"1\": \"{\\n\\\"Level\\\": \\\"100\\\",\\n\\\"Method\\\": \\\"Instantaneous Pair\\\",\\n\\\"Normalize\\\": \\\"norminsweepsavg\\\",\\n\\\"Operation\\\": \\\"apfrequency\\\",\\n\\\"ResultType\\\": \\\"time\\\",\\n\\\"XAxisType\\\": \\\"count\\\"\\n}\"}"}
	Make/FREE/T result = {"\s(T000000d0_apfrequency_data_Sweep_0_AD0)apfrequency(Normalize:normoversweepsavg ResultType:freq) data Sweeps 0-8,145 AD0", "\s(T000010d0_apfrequency_data_Sweep_0_AD0)apfrequency(Normalize:norminsweepsavg ResultType:time) data Sweeps 0-8,145 AD0"}
	CHECK_EQUAL_VAR(SFH_EnrichAnnotations(wAnnotations, formulaArgSetup), 1)
	CHECK_EQUAL_WAVES(result, wAnnotations, mode = WAVE_DATA)
End

static Function TestInputCodeCheck()

	string win
	string formula, jsonRef, jsonTxt
	string srcLocPath    = "/graph_0/pair_0/source_location"
	string srcLocPathVar = "/variables"

	win = GetDataBrowserWithData()

	DFREF dfr    = SF_GetBrowserDF(win)
	NVAR  jsonID = $GetSweepFormulaJSONid(dfr)

	formula = "1"
	jsonRef = "{\n\"graph_0\": {\n\"pair_0\": {\n\"formula_y\": 1\n}\n}\n}"
	MIES_SF#SF_CheckInputCode(formula, win)
	JSON_Remove(jsonId, srcLocPath)
	jsonTxt = JSON_Dump(jsonId)
	JSON_Release(jsonId)
	CHECK_EQUAL_STR(jsonRef, jsonTxt)

	formula = "1 vs 1"
	jsonRef = "{\n\"graph_0\": {\n\"pair_0\": {\n\"formula_x\": 1,\n\"formula_y\": 1\n}\n}\n}"
	MIES_SF#SF_CheckInputCode(formula, win)
	JSON_Remove(jsonId, srcLocPath)
	jsonTxt = JSON_Dump(jsonId)
	JSON_Release(jsonId)
	CHECK_EQUAL_STR(jsonRef, jsonTxt)

	formula = "1\rwith\r1 vs 1"
	jsonRef = "{\n\"graph_0\": {\n\"pair_0\": {\n\"formula_y\": 1\n},\n\"pair_1\": {\n\"formula_x\": 1,\n\"formula_y\": 1\n}\n}\n}"
	MIES_SF#SF_CheckInputCode(formula, win)
	JSON_Remove(jsonId, srcLocPath)
	JSON_Remove(jsonId, "/graph_0/pair_1/source_location")
	jsonTxt = JSON_Dump(jsonId)
	JSON_Release(jsonId)
	CHECK_EQUAL_STR(jsonRef, jsonTxt)

	formula = "v = 1\r1"
	jsonRef = "{\n\"graph_0\": {\n\"pair_0\": {\n\"formula_y\": 1\n}\n},\n\"variable:v\": 1\n}"
	MIES_SF#SF_CheckInputCode(formula, win)
	JSON_Remove(jsonId, srcLocPath)
	JSON_Remove(jsonId, srcLocPathVar)
	jsonTxt = JSON_Dump(jsonId)
	JSON_Release(jsonId)
	CHECK_EQUAL_STR(jsonRef, jsonTxt)

	formula = "# comment\r var = 1\r\r $var"
	jsonRef = "{\n\"graph_0\": {\n\"pair_0\": {\n\"formula_y\": \"$var\"\n}\n},\n\"variable:var\": 1\n}"
	MIES_SF#SF_CheckInputCode(formula, win)
	JSON_Remove(jsonId, srcLocPath)
	JSON_Remove(jsonId, srcLocPathVar)
	jsonTxt = JSON_Dump(jsonId)
	JSON_Release(jsonId)
	CHECK_EQUAL_STR(jsonRef, jsonTxt)

	formula = "[*]"
	try
		MIES_SF#SF_CheckInputCode(formula, win)
		FAIL()
	catch
		PASS()
	endtry
End

// IUTF_TD_GENERATOR DataGenerators#SF_TestVariablesGen
static Function TestVariables1([WAVE wv])

	string win, device
	string str, code
	variable dim, i

	WAVE/WAVE wRef = wv

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	win           = CreateFakeSweepData(win, device, sweepNo = 0)
	win           = CreateFakeSweepData(win, device, sweepNo = 1)

	WAVE/T formulaAndRest = wRef[0]

	code = MIES_SFE#SFE_ExecuteVariableAssignments(win, formulaAndRest[0])
	CHECK_EQUAL_STR(formulaAndRest[1], code)

	WAVE/T    dimLbl     = wRef[1]
	WAVE/WAVE varStorage = GetSFVarStorage(win)
	CHECK_EQUAL_VAR(DimSize(dimLbl, ROWS), DimSize(varStorage, ROWS))
	i = 0
	for(lbl : dimLbl)
		dim = FindDimLabel(varStorage, ROWS, lbl)
		CHECK_NEQ_VAR(dim, -2)
		CHECK_LT_VAR(dim, DimSize(varStorage, ROWS))
		CHECK_EQUAL_VAR(dim, i)
		WAVE varContent = varStorage[dim]
		WAVE data       = MIES_SF#SF_ResolveDataset(varContent)
		CHECK_GT_VAR(DimSize(data, ROWS), 0)
		i += 1
	endfor

	WAVE/Z refData = wRef[2]
	if(WaveExists(refData))
		WAVE/Z result = SFE_ExecuteFormula(formulaAndRest[0], win, singleresult = 1)
		CHECK_WAVE(result, WaveType(refData, 1))
		CHECK_EQUAL_WAVES(result, refData, mode = WAVE_DATA)
	endif

End

static Function TestVariables2()

	string win, device
	string str, code

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)
	win = CreateFakeSweepData(win, device, sweepNo = 1)
	DFREF dfr = BSP_GetFolder(win, MIES_BSP_PANEL_FOLDER)

	// reuse of the same variable name
	str = "c=cursors(A,B)\rC=select(channels(AD),[0,1],all)\rd=data($c,$C)\r\r$d"
	try
		code = MIES_SFE#SFE_ExecuteVariableAssignments(win, str)
		FAIL()
	catch
		PASS()
	endtry

	// variable with invalid expression
	str = "c=[*#]"
	try
		code = MIES_SFE#SFE_ExecuteVariableAssignments(win, str)
		FAIL()
	catch
		PASS()
	endtry

	// No valid varName
	str  = "12c=cursors(A,B)"
	code = MIES_SFE#SFE_ExecuteVariableAssignments(win, str)
	CHECK_EQUAL_STR(str, code)

	// No variables defined
	str  = "cursors(A,B)"
	code = MIES_SFE#SFE_ExecuteVariableAssignments(win, str)
	CHECK_EQUAL_STR(str, code)

	// varName with all chars
	str  = "abcdefghijklmnopqrstuvwxyz0123456789_=cursors(A,B)\r12345\r"
	code = MIES_SFE#SFE_ExecuteVariableAssignments(win, str)
	CHECK_EQUAL_STR("12345\r", code)

	// WhiteSpaces are ok
	str  = " \ta \t= \tcursors(A,B)\r12345\r"
	code = MIES_SFE#SFE_ExecuteVariableAssignments(win, str)
	CHECK_EQUAL_STR("12345\r", code)
End

// Covers MIES_SweepFormula_Executor.ipf: SFE_ExecuteVariableAssignments appending a missing
// trailing CR to the SF notebook before erroring out on code that consists only of variable
// assignments (default allowEmptyCode = 0).
static Function TestOnlyVariablesNotebookFixup()

	string win, device, sfWin, nbText

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	win           = CreateFakeSweepData(win, device, sweepNo = 0)

	sfWin = BSP_GetSFFormula(win)
	ReplaceNotebookText(sfWin, "1")

	try
		MIES_SFE#SFE_ExecuteVariableAssignments(win, "var = 1")
		FAIL()
	catch
		PASS()
	endtry

	nbText = GetNotebookText(sfWin, mode = 2)
	CHECK(StringEndsWith(nbText, "\r"))
End

Function/WAVE TestOp_NestedComposite(STRUCT SF_ExecutionData &exd)

	WAVE/WAVE inner = SFH_CreateSFRefWave(exd.graph, SF_OP_TESTOP, 1)
	Make/FREE/D innerData = {42}
	inner[0] = innerData

	WAVE/WAVE output = SFH_CreateSFRefWave(exd.graph, SF_OP_TESTOP, 1)
	output[0] = inner

	return SFH_GetOutputForExecutor(output, exd.graph, SF_OP_TESTOP)
End

static Function TestArrayWithNestedComposite()

	string win, str

	win = GetDataBrowserWithData()

	SVAR funcName = $GetSFTestopName(win)
	funcName = "TestOp_NestedComposite"

	// The outermost array brackets are implicit, thus if there are outermost array bracket
	// the resulting data structure is that minus one array level
	// therefore, we see here array -> dataset -> content
	str = "[[testop()]]"
	WAVE/WAVE output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)

	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1)

	WAVE/WAVE array = output[0]
	CHECK(SFH_IsArray(array))

	WAVE/WAVE dataset = array[0]
	CHECK_WAVE(dataset, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(dataset, ROWS), 1)

	WAVE/Z leaf = dataset[0]
	CHECK_WAVE(leaf, NUMERIC_WAVE)
	CHECK_EQUAL_VAR(leaf[0], 42)
End

// Covers MIES_SweepFormula_Executor.ipf: SFE_FormulaExecutor's array literal handling growing
// the text accumulator (outT) via Redimension when a later element's actual result size
// exceeds what was assumed for earlier elements.
static Function TestArrayTextResize()

	string win, str

	win = GetDataBrowserWithData()

	str = "[text(1), text([1,2,3])]"
	WAVE/T output = SFE_ExecuteFormula(str, win, singleResult = 1, useVariables = 0)

	CHECK_EQUAL_TEXTWAVES(output, {{"1.0000000", "1.0000000"}, {"1.0000000", "2.0000000"}, {"1.0000000", "3.0000000"}})
End

static Function TestDefaultFormula()

	string win, bsPanel, winRec, str

	win     = GetDataBrowserWithData()
	bsPanel = BSP_GetPanel(win)

	PGC_SetAndActivateControl(bsPanel, "check_BrowserSettings_SF", val = CHECKBOX_SELECTED)
	PGC_SetAndActivateControl(bsPanel, "button_sweepFormula_display")

	CHECK_EQUAL_VAR(stringmatch(WinRecreation("", 0), "*Display*"), 1)
End

static Function TestParseFitConstraints()

	Make/FREE/D/N=0 emptyWave

	[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints($"", 0)
	CHECK_EQUAL_WAVES(holdWave, emptyWave)
	CHECK_EQUAL_WAVES(initialWave, emptyWave)

	[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints($"", 1)
	CHECK_EQUAL_WAVES(holdWave, {0}, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(initialWave, {NaN}, mode = WAVE_DATA)

	[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints({"K0=1.23", "K1=4.56"}, 3)
	CHECK_EQUAL_WAVES(holdWave, {1, 1, 0}, mode = WAVE_DATA)
	CHECK_EQUAL_WAVES(initialWave, {1.23, 4.56, NaN}, mode = WAVE_DATA, tol = 1e-3)

	// too many elements in constraints wave
	try
		[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints({"abcd"}, 0)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// invalid constraints wave format, as the regexp does not match
	try
		[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints({"abcd"}, 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// invalid constraints wave format, as the index, K1, is too large
	try
		[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints({"K1=1"}, 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// invalid constraints wave format, as the value is not a number
	try
		[WAVE holdWave, WAVE initialWave] = MIES_SFO#SFO_ParseFitConstraints({"K0=abcd"}, 1)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry
End

// check for formulas:
// [dataset(1, \"abcd\"), dataset(2, \"cdef\")]
// var1 = dataset(1, \"abcd\")\r[$var1, dataset(2, \"cdef\")]
static Function TestOperationOrVariableInArrayDSCheck1(WAVE/WAVE output)

	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from two dataset statements
	WAVE/WAVE datasets0 = arrayContent[0]
	CHECK_WAVE(datasets0, WAVE_WAVE) // from first dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets0, ROWS), 2) // from first dataset statement
	CHECK_EQUAL_WAVES(datasets0[0], {1}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets0[1], {"abcd"}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from second dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 2) // from second dataset statement
	CHECK_EQUAL_WAVES(datasets1[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets1[1], {"cdef"}, mode = WAVE_DATA)
End

// check for formulas:
// [\"text\", dataset(2, \"cdef\")]
// var1 = dataset(2, \"cdef\")\r[\"text\", $var1]
static Function TestOperationOrVariableInArrayDSCheck2(WAVE/WAVE output)

	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from promoted dataset and dataset statements
	WAVE/WAVE datasets0 = arrayContent[0]
	CHECK_WAVE(datasets0, WAVE_WAVE) // from promoted dataset
	CHECK_EQUAL_VAR(DimSize(datasets0, ROWS), 1) // from promoted dataset
	CHECK_EQUAL_TEXTWAVES(datasets0[0], {"text"}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 2) // from dataset statement
	CHECK_EQUAL_WAVES(datasets1[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets1[1], {"cdef"}, mode = WAVE_DATA)
End

// check for formulas:
// [dataset(2, \"cdef\"), \"text\"]
// var1 = dataset(2, \"cdef\")\r[$var1, \"text\"]
static Function TestOperationOrVariableInArrayDSCheck3(WAVE/WAVE output)

	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from promoted dataset and dataset statements
	WAVE/WAVE datasets0 = arrayContent[0]
	CHECK_WAVE(datasets0, WAVE_WAVE) // from promoted dataset
	CHECK_EQUAL_VAR(DimSize(datasets0, ROWS), 2) // from dataset statement
	CHECK_EQUAL_WAVES(datasets0[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets0[1], {"cdef"}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 1) // from promoted dataset
	CHECK_EQUAL_TEXTWAVES(datasets1[0], {"text"}, mode = WAVE_DATA)
End

// check for formulas:
// [123, dataset(2, \"cdef\")]
// var1 = dataset(2, \"cdef\")\r[123, $var1]
static Function TestOperationOrVariableInArrayDSCheck4(WAVE/WAVE output)

	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from promoted dataset and dataset statements
	WAVE/WAVE datasets0 = arrayContent[0]
	CHECK_WAVE(datasets0, WAVE_WAVE) // from promoted dataset
	CHECK_EQUAL_VAR(DimSize(datasets0, ROWS), 1) // from promoted dataset
	CHECK_EQUAL_WAVES(datasets0[0], {123}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 2) // from dataset statement
	CHECK_EQUAL_WAVES(datasets1[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets1[1], {"cdef"}, mode = WAVE_DATA)
End

// check for formulas:
// [dataset(2, \"cdef\"), 123]
// var1 = dataset(2, \"cdef\")\r[$var1, 123]
static Function TestOperationOrVariableInArrayDSCheck5(WAVE/WAVE output)

	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from promoted dataset and dataset statements
	WAVE/WAVE datasets0 = arrayContent[0]
	CHECK_WAVE(datasets0, WAVE_WAVE) // from promoted dataset
	CHECK_EQUAL_VAR(DimSize(datasets0, ROWS), 2) // from dataset statement
	CHECK_EQUAL_WAVES(datasets0[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets0[1], {"cdef"}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 1) // from promoted dataset
	CHECK_EQUAL_WAVES(datasets1[0], {123}, mode = WAVE_DATA)
End

static Function TestOperationOrVariableInArray()

	string win, device, code

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)

	// operation with simple numeric return - channels returns a (2, 1) array
	// as elements in an outer array -> (2, 1, 2) array
	code = "[selchannels(AD2), selchannels(DA3)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{XOP_CHANNEL_TYPE_ADC, XOP_CHANNEL_TYPE_DAC}}, {{2, 3}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "[123, selchannels(DA3)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{123, XOP_CHANNEL_TYPE_DAC}}, {{123, 3}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "[selchannels(AD2), 123]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{XOP_CHANNEL_TYPE_ADC, 123}}, {{2, 123}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "[\"abc\", selchannels(DA3)]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry

	code = "[selchannels(DA3), \"abc\"]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry

	// operation with simple text return - channels returns a (2, 1) array
	// as elements in an outer array -> (2, 1, 2) array
	code = "[text(123), text(456)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123.0000000", "456.0000000"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "[\"123\", text(456)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123", "456.0000000"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "[text(123), \"456\"]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123.0000000", "456"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "[123, text(123)]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry

	code = "[text(123), 123]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry

	// operation with dataset return

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two dataset statements
	//      -> array element 0 -> size 2 wave ref wave - from first dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	//      -> array element 1 -> size 2 wave ref wave - from second dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	code = "[dataset(1, \"abcd\"), dataset(2, \"cdef\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	TestOperationOrVariableInArrayDSCheck1(output)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> array element 0 -> size 1 wave ref wave - from first wave promoted to dataset
	//         -> element 0 -> size 1 TEXT wave
	//      -> array element 1 -> size 2 wave ref wave - from second dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	code = "[\"text\", dataset(2, \"cdef\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	TestOperationOrVariableInArrayDSCheck2(output)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> array element 0 -> size 1 wave ref wave - from first wave promoted to dataset
	//         -> element 0 -> size 1 DP wave
	//      -> array element 1 -> size 2 wave ref wave - from second dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	code = "[123, dataset(2, \"cdef\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	TestOperationOrVariableInArrayDSCheck4(output)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> array element 0 -> size 1 wave ref wave - from first wave
	//         -> element 0 -> size 2 DP wave
	//      -> array element 1 -> size 2 wave ref wave - from second dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	code = "[[123, 234], dataset(2, \"cdef\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from promoted dataset and dataset statements
	WAVE/WAVE array0 = arrayContent[0]
	CHECK(SFH_IsArray(array0))
	CHECK_EQUAL_WAVES(array0[0], {123, 234}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 2) // from dataset statement
	CHECK_EQUAL_WAVES(datasets1[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets1[1], {"cdef"}, mode = WAVE_DATA)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> array element 0 -> size 1 wave ref wave - from first wave
	//         -> element 0 -> size 2 TEXT wave
	//      -> array element 1 -> size 2 wave ref wave - from second dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	code = "[[abc, def], dataset(2, \"cdef\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE arrayContent = output[0]
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2) // from promoted dataset and dataset statements
	WAVE/WAVE array0 = arrayContent[0]
	CHECK(SFH_IsArray(array0))
	CHECK_EQUAL_TEXTWAVES(array0[0], {"abc", "def"}, mode = WAVE_DATA)
	WAVE/WAVE datasets1 = arrayContent[1]
	CHECK_WAVE(datasets1, WAVE_WAVE) // from dataset statement
	CHECK_EQUAL_VAR(DimSize(datasets1, ROWS), 2) // from dataset statement
	CHECK_EQUAL_WAVES(datasets1[0], {2}, mode = WAVE_DATA)
	CHECK_EQUAL_TEXTWAVES(datasets1[1], {"cdef"}, mode = WAVE_DATA)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> outer array element 0 -> size 2 wave ref wave - from inner array
	//         -> inner array element 0 -> size 2 wave ref wave - from first dataset statement
	//            -> element 0 -> size 1 DP wave value 1
	//            -> element 1 -> size 1 TEXT wave value abc
	//         -> inner array element 1 -> size 2 wave ref wave - from second dataset statement
	//            -> element 0 -> size 1 DP wave value 2
	//            -> element 1 -> size 1 TEXT wave value def
	//      -> outer array element 1 -> size 2 wave ref wave - from third dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	code = "[[dataset(1, \"abc\"), dataset(2, \"def\")], dataset(3, \"ghi\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))

	WAVE/WAVE arrayContent = output[0] // outer array
	CHECK_WAVE(arrayContent, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(arrayContent, ROWS), 2)

	WAVE/WAVE outerArray0 = arrayContent[0] // inner array that is element 0 of outer array
	CHECK_WAVE(outerArray0, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(outerArray0, ROWS), 2)

	WAVE/WAVE outerArray0Sub0 = outerArray0[0] // first dataset statement in inner array
	CHECK_WAVE(outerArray0Sub0, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(outerArray0Sub0, ROWS), 2)
	WAVE outerArray0Sub0Sub0 = outerArray0Sub0[0] // and its content
	CHECK_EQUAL_WAVES(outerArray0Sub0Sub0, {1}, mode = WAVE_DATA)
	WAVE outerArray0Sub0Sub1 = outerArray0Sub0[1]
	CHECK_EQUAL_TEXTWAVES(outerArray0Sub0Sub1, {"abc"}, mode = WAVE_DATA)

	WAVE/WAVE outerArray0Sub1 = outerArray0[1] // second dataset statement in inner array
	CHECK_WAVE(outerArray0Sub1, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(outerArray0Sub1, ROWS), 2)
	WAVE outerArray0Sub1Sub0 = outerArray0Sub1[0] // and its content
	CHECK_EQUAL_WAVES(outerArray0Sub1Sub0, {2}, mode = WAVE_DATA)
	WAVE outerArray0Sub1Sub1 = outerArray0Sub1[1]
	CHECK_EQUAL_TEXTWAVES(outerArray0Sub1Sub1, {"def"}, mode = WAVE_DATA)

	WAVE/WAVE outerArray1 = arrayContent[1] // dataset statement in element 1 of outer array
	CHECK_WAVE(outerArray1, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(outerArray1, ROWS), 2)

	WAVE outerArray1Sub0 = outerArray1[0] // and its content
	CHECK_EQUAL_WAVES(outerArray1Sub0, {3}, mode = WAVE_DATA)
	WAVE outerArray1Sub1 = outerArray1[1]
	CHECK_EQUAL_TEXTWAVES(outerArray1Sub1, {"ghi"}, mode = WAVE_DATA)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> array element 0 -> size 2 wave ref wave - from first dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	//      -> array element 1 -> size 1 wave ref wave - from text wave promoted to dataset
	//         -> element 0 -> size 1 TEXT wave
	code = "[dataset(2, \"cdef\"), \"text\"]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	TestOperationOrVariableInArrayDSCheck3(output)

	// outer array -> size 1 wave ref wave
	//   -> array elements -> size 2 wave ref wave - two array elements
	//      -> array element 0 -> size 2 wave ref wave - from second dataset statement
	//         -> element 0 -> size 1 DP wave
	//         -> element 1 -> size 1 TEXT wave
	//      -> array element 1 -> size 1 wave ref wave - from first wave promoted to dataset
	//         -> element 0 -> size 1 DP wave
	code = "[dataset(2, \"cdef\"), 123]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	TestOperationOrVariableInArrayDSCheck5(output)

	// with variables
	code = "var1 = selchannels(AD2)\r[$var1, selchannels(DA3)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{XOP_CHANNEL_TYPE_ADC, XOP_CHANNEL_TYPE_DAC}}, {{2, 3}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "var1 = selchannels(DA3)\r[selchannels(AD2), $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{XOP_CHANNEL_TYPE_ADC, XOP_CHANNEL_TYPE_DAC}}, {{2, 3}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "var1 = selchannels(AD2)\r[$var1, 123]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{XOP_CHANNEL_TYPE_ADC, 123}}, {{2, 123}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "var1 = selchannels(DA3)\r[123, $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE arrayNum = output[0]
	Make/FREE/D ref = {{{123, XOP_CHANNEL_TYPE_DAC}}, {{123, 3}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "var1 = selchannels(DA3)\r[$var1, \"abc\"]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
		FAIL()
	catch
		PASS()
	endtry

	code = "var1 = selchannels(DA3)\r[\"abc\", $var1]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
		FAIL()
	catch
		PASS()
	endtry

	code = "var1 = text(123)\r[$var1, text(456)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123.0000000", "456.0000000"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "var1 = text(456)\r[text(123), $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123.0000000", "456.0000000"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "var1 = text(123)\r[$var1, \"456\"]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123.0000000", "456"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "var1 = text(456)\r[\"123\", $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return

	WAVE/T array = output[0]
	Make/FREE/T refT = {"123", "456.0000000"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "var1 = text(123)\r[$var1, 456]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
		FAIL()
	catch
		PASS()
	endtry

	code = "var1 = text(123)\r[123, $var1]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
		FAIL()
	catch
		PASS()
	endtry

	code = "var1 = dataset(1, \"abcd\")\r[$var1, dataset(2, \"cdef\")]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	TestOperationOrVariableInArrayDSCheck1(output)

	code = "var1 = dataset(2, \"cdef\")\r[dataset(1, \"abcd\"), $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	TestOperationOrVariableInArrayDSCheck1(output)

	code = "var1 = dataset(2, \"cdef\")\r[\"text\", $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	TestOperationOrVariableInArrayDSCheck2(output)

	code = "var1 = dataset(2, \"cdef\")\r[$var1, \"text\"]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	TestOperationOrVariableInArrayDSCheck3(output)

	code = "var1 = dataset(2, \"cdef\")\r[123, $var1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	TestOperationOrVariableInArrayDSCheck4(output)

	code = "var1 = dataset(2, \"cdef\")\r[$var1, 123]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	TestOperationOrVariableInArrayDSCheck5(output)
End

static Function CheckMixingNonFiniteAndText()

	string win, device, code

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)

	code = "[abc,abc]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE/T array = output[0]
	Make/FREE/T refT = {"abc", "abc"}
	CHECK_EQUAL_WAVES(array, refT, mode = WAVE_DATA)

	code = "[inf,abc]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry

	code = "[abc,inf]"
	try
		WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
		FAIL()
	catch
		PASS()
	endtry

	code = "[inf,inf]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE/T array = output[0]
	CHECK_EQUAL_WAVES(array, {Inf, Inf}, mode = WAVE_DATA)

	code = "[inf,-INF, NAN, -nan]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE/T array = output[0]
	CHECK_EQUAL_WAVES(array, {Inf, -Inf, NaN, NaN}, mode = WAVE_DATA)
End

static Function CheckAddArraysInArray()

	string win, device, code

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)

	code = "[[1, 2] + [3, 4] + 1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE/T array = output[0]
	Make/FREE ref = {{5}, {7}}
	CHECK_EQUAL_WAVES(array, ref, mode = WAVE_DATA)

	code = "[selsweeps() + [3, 4] + 1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE/T array = output[0]
	Make/FREE ref = {{4}, {5}}
	CHECK_EQUAL_WAVES(array, ref, mode = WAVE_DATA)

	code = "[[dataset(dataset(1) + [3, 4] + 1) + dataset(2) + [5, 6] + 1, dataset(3)] + dataset(4) + [[5, 6],[7,8]] + 1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE arrayNum = output[0]
	Make/FREE ref = {{{23}, {15}}, {{26}, {16}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)

	code = "var1 = dataset(0)\r[[dataset($var1 + [3, 4] + 1) + $var1 + [5, 6] + 1, $var1] + $var1 + [[5, 6],[7,8]] + 1]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 1)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 1) // array return
	WAVE arrayNum = output[0]
	Make/FREE ref = {{{16}, {8}}, {{19}, {9}}}
	CHECK_EQUAL_WAVES(arrayNum, ref, mode = WAVE_DATA)
End

static Function DataTypePromotionInPrimitiveOperations()

	string win, device, code, type

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)

	code = "max(1,5) + 1"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, SF_DATATYPE_MAX)

	code = "max(1,5) - 1"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, SF_DATATYPE_MAX)

	code = "max(1,5) * 1"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, SF_DATATYPE_MAX)

	code = "max(1,5) / 1"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, SF_DATATYPE_MAX)

	code = "max(1,5) + max(1,5)"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, SF_DATATYPE_MAX)

	code = "max(1,5) * max(1,5)"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, "")

	code = "max(1,5) / max(1,5)"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, "")

	code = "max(1,5) + min(1,5)"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, "")

	code = "min(1,5) + max(1,5)"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	type = JWN_GetStringFromWaveNote(output, SF_META_DATATYPE)
	CHECK_EQUAL_STR(type, "")
End

static Function HelperMoveDatasetToHigherIfCompatible()

	string win, device, code, type

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)

	code = "[dataset(1, 2), dataset(3, 4)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK_WAVE(moved, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(moved, ROWS), 2)
	WAVE set0 = moved[0]
	Make/FREE/D ref = {1, 3}
	CHECK_EQUAL_WAVES(set0, ref, mode = WAVE_DATA | DIMENSION_SIZES)
	WAVE set1 = moved[1]
	Make/FREE/D ref = {2, 4}
	CHECK_EQUAL_WAVES(set1, ref, mode = WAVE_DATA | DIMENSION_SIZES)

	code = "[dataset(1, 2, 3), dataset(4, 5, 6)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK_WAVE(moved, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(moved, ROWS), 3)
	WAVE set0 = moved[0]
	Make/FREE/D ref = {1, 4}
	CHECK_EQUAL_WAVES(set0, ref, mode = WAVE_DATA | DIMENSION_SIZES)
	WAVE set1 = moved[1]
	Make/FREE/D ref = {2, 5}
	CHECK_EQUAL_WAVES(set1, ref, mode = WAVE_DATA | DIMENSION_SIZES)
	WAVE set2 = moved[2]
	Make/FREE/D ref = {3, 6}
	CHECK_EQUAL_WAVES(set2, ref, mode = WAVE_DATA | DIMENSION_SIZES)

	code = "[dataset(1, 2), dataset(3, 4), dataset(5, 6)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK_WAVE(moved, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(moved, ROWS), 2)
	WAVE set0 = moved[0]
	Make/FREE/D ref = {1, 3, 5}
	CHECK_EQUAL_WAVES(set0, ref, mode = WAVE_DATA | DIMENSION_SIZES)
	WAVE set1 = moved[1]
	Make/FREE/D ref = {2, 4, 6}
	CHECK_EQUAL_WAVES(set1, ref, mode = WAVE_DATA | DIMENSION_SIZES)

	code = "[dataset([1, 2], [3, 4]), dataset([5, 6], [7, 8])]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK_WAVE(moved, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(moved, ROWS), 2)
	WAVE set0 = moved[0]
	Make/FREE/D ref = {{1, 5}, {2, 6}}
	CHECK_EQUAL_WAVES(set0, ref, mode = WAVE_DATA | DIMENSION_SIZES)
	WAVE set1 = moved[1]
	Make/FREE/D ref = {{3, 7}, {4, 8}}
	CHECK_EQUAL_WAVES(set1, ref, mode = WAVE_DATA | DIMENSION_SIZES)

	code = "[dataset([a, b], [c, d]), dataset([e, f], [g, h])]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK_WAVE(moved, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(moved, ROWS), 2)
	WAVE set0 = moved[0]
	Make/FREE/T refT = {{"a", "e"}, {"b", "f"}}
	CHECK_EQUAL_WAVES(set0, refT, mode = WAVE_DATA | DIMENSION_SIZES)
	WAVE set1 = moved[1]
	Make/FREE/T refT = {{"c", "g"}, {"d", "h"}}
	CHECK_EQUAL_WAVES(set1, refT, mode = WAVE_DATA | DIMENSION_SIZES)

	code = "[dataset(1, 2), dataset(3, abc)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK(SFH_IsArray(moved))

	code = "[dataset(1, 2), dataset(3, 4, 5)]"
	WAVE/WAVE output = SFE_ExecuteFormula(code, win, useVariables = 0)
	CHECK(SFH_IsArray(output))
	WAVE/WAVE moved = SFH_MoveDatasetHigherIfCompatible(output)
	CHECK(SFH_IsArray(moved))
End

static Function TestVariablePlottingDoesNotModifyData()

	string graphBase, win, graph, code

	code = "data=wave(root:testData)\r$data"

	KillWaves/Z root:testData
	Make/N=10 root:testData

	win = GetDataBrowserWithData()

	graphBase = BSP_GetFormulaGraph(win)
	graph     = graphBase + "_graph#graph" + "0"

	ExecuteSweepFormulaCode(win, code)
	REQUIRE_EQUAL_VAR(WindowExists(graph), 1)

	WAVE/WAVE varStorage = GetSFVarStorage(win)
	WAVE/WAVE dataRef    = SFH_AttemptDatasetResolve(WaveText(WaveRef(varStorage, row = FindDimLabel(varStorage, ROWS, "data")), row = 0))
	WAVE      data       = dataRef[0]

	WAVE dataOrig = root:testData
	CHECK_EQUAL_WAVES(dataOrig, data)

	KillWaves/Z root:testData
End

static Function TestVariablePlottingDifferentSubsequentBaseTypes()

	string graphBase, win, graph, code

	KillWaves/Z root:testData
	Make/T root:testData = {"a", "b", "c"}

	code = "data=wave(root:testData)\r$data vs [1,2,3]"

	win       = GetDataBrowserWithData()
	graphBase = BSP_GetFormulaGraph(win)
	graph     = graphBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	ExecuteSweepFormulaCode(win, code)
	REQUIRE_EQUAL_VAR(WindowExists(graph), 1)
	WAVE/WAVE varStorage = GetSFVarStorage(win)
	WAVE/WAVE dataRef    = SFH_AttemptDatasetResolve(WaveText(WaveRef(varStorage, row = FindDimLabel(varStorage, ROWS, "data")), row = 0))
	WAVE      data       = dataRef[0]
	WAVE/T    dataRT     = root:testData
	CHECK_EQUAL_VAR(WaveRefsEqual(data, dataRT), 1)

	KillWaves/Z root:testData

	Make/N=3 root:testData = p

	code = "data=wave(root:testData)\r$data"
	ExecuteSweepFormulaCode(win, code)

	WAVE/WAVE varStorage = GetSFVarStorage(win)
	WAVE/WAVE dataRef    = SFH_AttemptDatasetResolve(WaveText(WaveRef(varStorage, row = FindDimLabel(varStorage, ROWS, "data")), row = 0))
	WAVE      data       = dataRef[0]
	WAVE      dataRN     = root:testData
	CHECK_EQUAL_VAR(WaveRefsEqual(data, dataRN), 1)

	KillWaves/Z root:testData
End

static Function TestVariableReadOnly()

	string graphBase, win, graph, code
	variable offset = 10

	win       = GetDataBrowserWithData()
	graphBase = BSP_GetFormulaGraph(win)
	graph     = graphBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	KillWaves/Z root:testData
	Make/N=100 root:testData = p + offset

	code = "data=wave(root:testData)\rpowerspectrum($data)"
	ExecuteSweepFormulaCode(win, code)
	REQUIRE_EQUAL_VAR(WindowExists(graph), 1)

	WAVE/WAVE varStorage = GetSFVarStorage(win)
	WAVE/WAVE dataRef    = SFH_AttemptDatasetResolve(WaveText(WaveRef(varStorage, row = FindDimLabel(varStorage, ROWS, "data")), row = 0))
	WAVE      data       = dataRef[0]
	WAVE      dataRN     = root:testData
	CHECK_EQUAL_VAR(WaveRefsEqual(data, dataRN), 1)

	Make/FREE/N=100 refData = p + offset
	CHECK_EQUAL_WAVES(data, refData, mode = WAVE_DATA)

	KillWaves/Z root:testData
End

static Function TestAllowedStringContent()

	string win, code

	win  = GetDataBrowserWithData()
	code = "\"<>\" vs 0"

	ExecuteSweepFormulaCode(win, code)
	CHECK_NO_RTE()

	code = "\"\\\" vs 0"
	ExecuteSweepFormulaCode(win, code)
	CHECK_NO_RTE()
End

static Function TestKeepsUnitsWhenMappingMultipleYToOne()

	string win, graph, xAxis, yAxis, code

	win = GetDataBrowserWithData()

	Make/O data1 = {1}
	SetScale/P x, 0, 1, "x1", data1
	SetScale/P y, 0, 1, "y1", data1

	Make/O data2 = {2, 3}
	SetScale/P x, 0, 1, "x2", data2
	SetScale/P y, 0, 1, "y2", data2

	code   = "dataset(wave(data1), wave(data1)) vs dataset(wave(data2))"
	graph  = ExecuteSweepFormulaCode(win, code)
	graph += "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	yAxis = AxisLabel(graph, "left")
	CHECK_EQUAL_STR(yAxis, "(y1)")
	xAxis = AxisLabel(graph, "bottom")
	CHECK_EQUAL_STR(xAxis, "(x2)")

	KillWaves/Z data1, data2
End

static Function TestAxisLabelGathering()

	string win, graph, xAxis, yAxis, code

	win = GetDataBrowserWithData()

	Make/O data1 = {1}
	SetScale/P x, 0, 1, "x1", data1
	SetScale/P y, 0, 1, "y1", data1

	Make/O data2 = {2}
	SetScale/P x, 0, 1, "x2", data2
	SetScale/P y, 0, 1, "y2", data2

	Make/O data3 = {3}
	SetScale/P x, 0, 1, "x3", data3
	SetScale/P y, 0, 1, "y3", data3

	code   = "wave(data1)\r"            + \
	         "with \r"                  + \
	         "wave(data2) vs wave(data3)\r"
	graph  = ExecuteSweepFormulaCode(win, code)
	graph += "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	yAxis = AxisLabel(graph, "left")
	CHECK_EQUAL_STR(yAxis, "(y1) / (y2)")
	xAxis = AxisLabel(graph, "bottom")
	CHECK_EQUAL_STR(xAxis, "(x1) / (x3)")

	KillWaves/Z data1, data2, data3
End

static Function TestTraceColor(string graph, string traces, variable index, WAVE colors)

	string info, trace

	trace = StringFromList(index, traces)
	CHECK_PROPER_STR(trace)

	info = TraceInfo(graph, trace, 0)
	CHECK_PROPER_STR(info)

	WAVE traceColors = NumericWaveByKey("rgb(x)", info, keySep = "=", listSep = ";")
	CHECK_EQUAL_WAVES(traceColors, colors, mode = WAVE_DATA)
End

static Function TestTraceColors()

	string win, device, code, graph, winBase, traces, trace, info

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)
	win = CreateFakeSweepData(win, device, sweepNo = 1)

	code    = "data()"
	winBase = ExecuteSweepFormulaCode(win, code)

	graph = winBase + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	traces = TraceNameList(graph, ";", 1 + 2)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)

	// these are the per headstage colors
	TestTraceColor(graph, traces, 0, {7967, 7710, 7710})
	TestTraceColor(graph, traces, 1, {60395, 52685, 15934})

	code    = "data(select(selchannels(AD6)))\r with\r data(select(selchannels(AD6)))\r with\r 1"
	winBase = ExecuteSweepFormulaCode(win, code)

	graph = winBase + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	traces = TraceNameList(graph, ";", 1 + 2)
	CHECK_EQUAL_VAR(ItemsInList(traces), 3)

	// color groups:
	// black
	TestTraceColor(graph, traces, 0, {0, 0, 0})

	// and
	// yellow
	TestTraceColor(graph, traces, 1, {59110, 40863, 0})

	// and red (as default color) as `1` does not have a color group
	TestTraceColor(graph, traces, 2, {65535, 0, 0})
End

// UTF_TD_GENERATOR DataGenerators#DG_SourceLocationsBrackets
static Function TestSourceLocationTrackingBrackets([string str])

	variable sweepNo, numChannels
	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	sweepNo = 0
	win     = CreateFakeSweepData(win, device, sweepNo = sweepNo)

	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_PARSER)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 3)
	endtry
End

static Function TestSourceLocationTrackingVariables()

	variable sweepNo, numChannels
	string win, device, str

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	sweepNo = 0
	win     = CreateFakeSweepData(win, device, sweepNo = sweepNo)

	str = "a = 1 +"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_PARSER)
		CHECK_EQUAL_STR(assertData[%FORMULA], " 1 +")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 3)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 4)
	endtry

	str = "a = [1]a"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_PARSER)
		CHECK_EQUAL_STR(assertData[%FORMULA], " [1]a")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 3)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 4)
	endtry

	str = "a = [a,b,,]"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_PARSER)
		CHECK_EQUAL_STR(assertData[%FORMULA], " [a,b,,]")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 3)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 6)
	endtry

	str = "a = [10,a]"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_EXECUTOR)
		CHECK_EQUAL_STR(assertData[%FORMULA], " [10,a]")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 3)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 5)
	endtry

	str = "a = [[[[[10]]]]]"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_EXECUTOR)
		CHECK_EQUAL_STR(assertData[%FORMULA], " [[[[[10]]]]]")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 3)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 1)
	endtry

	str = "a = selchannels(AB)\r"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_EXECUTOR)
		CHECK_EQUAL_STR(assertData[%FORMULA], " selchannels(AB)")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 3)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 13)
	endtry

	str = "a = 1\r"
	try
		WAVE/WAVE dataWref = SFE_ExecuteFormula(str, win, useVariables = 1)
		FAIL()
	catch
		WAVE/T assertData = GetSFAssertData()
		CHECK_EQUAL_VAR(str2numSafe(assertData[%STEP]), SF_STEP_PARSER)
		CHECK_EQUAL_STR(assertData[%FORMULA], "")
		CHECK_EQUAL_VAR(str2numSafe(assertData[%LINE]), 1)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%OFFSET]), 0)
		CHECK_EQUAL_VAR(str2numSafe(assertData[%INFORMULAOFFSET]), 1)
	endtry
End

static Function TestSourceLocationTrackingPosition()

	variable sweepNo, numChannels, paragraph, charposition
	string win, device, str, prefix

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	sweepNo = 0
	win     = CreateFakeSweepData(win, device, sweepNo = sweepNo)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "check_BrowserSettings_SF", val = CHECKBOX_SELECTED)

	prefix = "# comment\ra = 1 # comment\rb  =  2#comment\r\r1\rand\r1\rwith\r1\rand\r 1 +  #comment \r 1 vs 1 + \r"

	str = prefix + "selchannels(AB)"
	SF_SetFormula(win, str)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(paragraph, 12)
	CHECK_EQUAL_VAR(charPosition, 12)
End

static Function TestSourceLocationWithSeveralFormulas()

	variable paragraph, charPosition
	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	win = CreateFakeSweepData(win, device, sweepNo = 0)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "check_BrowserSettings_SF", val = CHECKBOX_SELECTED)

	// third formula of a graph
	SF_SetFormula(win, "1\rwith\r1\rwith\rselchannels(AB)")
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(paragraph, 4)
	CHECK_EQUAL_VAR(charPosition, 12)

	// first formula of a graph after a graph whose last formula has two lines
	SF_SetFormula(win, "1\rwith\r1 +\r2\rand\rselchannels(AB)")
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(paragraph, 5)
	CHECK_EQUAL_VAR(charPosition, 12)
End

static Function TestSourceLocationUnknownVariable()

	variable sweepNo, paragraph, charPosition
	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	sweepNo = 0
	win     = CreateFakeSweepData(win, device, sweepNo = sweepNo)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "check_BrowserSettings_SF", val = CHECKBOX_SELECTED)

	// a misspelled variable has no assignment
	SF_SetFormula(win, "a = 1\r1 + $b")
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(paragraph, 1)
	CHECK_EQUAL_VAR(charPosition, 4)
	CHECK_EQUAL_STR(ROStr(GetSweepFormulaOutputMessage()), "Unknown variable b\r1 + $b\r----^")

	// without any variable assignments
	SF_SetFormula(win, "1 + $b")
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(paragraph, 0)
	CHECK_EQUAL_VAR(charPosition, 4)
	CHECK_EQUAL_STR(ROStr(GetSweepFormulaOutputMessage()), "Unknown variable b\r1 + $b\r----^")

	// the formula of the assignment is only the variable, with the whitespace after the equal sign
	SF_SetFormula(win, "b = $c\r$b")
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(paragraph, 0)
	CHECK_EQUAL_VAR(charPosition, 4)
	CHECK_EQUAL_STR(ROStr(GetSweepFormulaOutputMessage()), "Unknown variable c\r $c\r-^")
End

// UTF_TD_GENERATOR DataGenerators#DG_SourceLocationsVarious
static Function TestSourceLocationTrackingPosition2([WAVE/WAVE wv])

	variable sweepNo, numChannels, paragraph, charposition
	string win, device, str, prefix

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	sweepNo = 0
	win     = CreateFakeSweepData(win, device, sweepNo = sweepNo)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "check_BrowserSettings_SF", val = CHECKBOX_SELECTED)

	WAVE   wvPos     = wv[0]
	WAVE/T wvFormula = wv[1]

	prefix = "# comment\ra = 1 # comment\rb  =  2#comment\r\r1\rand\r1\rwith\r1\rand\r 1 +  #comment \r 1 vs 1 + \r"
	str    = prefix + wvFormula[0]
	SF_SetFormula(win, str)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_display")
	[paragraph, charPosition] = MIES_SF#SF_CalculateErrorLocationInNotebook(win)
	CHECK_EQUAL_VAR(charPosition, wvPos[0])
End

// UTF_TD_GENERATOR DataGenerators#DG_SourceLocationsJSON
static Function TestSourceLocationJSON([WAVE/WAVE wv])

	variable sweepNo, numChannels, jsonId
	string win, device, str, prefix, srcPath

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()

	sweepNo = 0
	win     = CreateFakeSweepData(win, device, sweepNo = sweepNo)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "check_BrowserSettings_SF", val = CHECKBOX_SELECTED)

	WAVE   wvPos     = wv[0]
	WAVE/T wvFormula = wv[1]

	prefix = "# comment\ra = 1 # comment\rb  =  2#comment\r\r1\rand\r1\rwith\r1\rand\r 1 +  #comment \r 1 vs 1 + \r"
	str    = prefix + wvFormula[0]
	SF_SetFormula(win, str)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "button_sweepFormula_check")
	jsonId = ROVar(GetSweepFormulaJSONid(SF_GetBrowserDF(win)))
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/variables/source_location/variable:a"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/variables/source_location/variable:b"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_y"), 1)

	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/source_map"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/line"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/start_offset"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/source"), 1)
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/source_map/"), 1)
	srcPath = SF_EscapeJsonPath("/+")
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/source_map/" + srcPath), 1)
	srcPath = SF_EscapeJsonPath("/+/0")
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/source_map/" + srcPath), 1)
	srcPath = SF_EscapeJsonPath("/+/1")
	CHECK_EQUAL_VAR(JSON_Exists(jsonId, "/graph_2/pair_0/source_location/formula_x/source_map/" + srcPath), 1)
End

// UTF_TD_GENERATOR DataGenerators#DG_SourceLocationsContent
static Function TestSourceLocationContent([WAVE/WAVE wv])

	variable jsonId, size

	WAVE/T wFormula = wv[0]
	WAVE/T wSrcLocs = wv[1]

	[jsonId, WAVE/T srcLocs] = MIES_SFP#SFP_FormulaParser(wFormula[0], 0)
	JSON_Release(jsonId)
	size = GetNumberFromWaveNote(srcLocs, NOTE_INDEX)
	Redimension/N=(size, -1) srcLocs
	CHECK_EQUAL_WAVES(srcLocs, wSrcLocs, mode = WAVE_DATA)
End

Function/WAVE TestFullPlottingOp(STRUCT SF_ExecutionData &exd)

	string opShort = SF_OP_TESTOP
	string formula

	formula = "var = 1"

	WAVE/WAVE varStorage = GetSFVarStorage(exd.graph)
	Duplicate/FREE varStorage, varBackup
	SFE_ExecuteVariableAssignments(exd.graph, formula, allowEmptyCode = 1)

	WAVE/WAVE plotAND = GetFullPlottingAND(exd.graph, opShort, 2)
	// build the following construct for the full plot specification, $var is created independently in the code above beforehand
	// $var vs 2
	// with
	// 3 vs 4
	// and
	// 5 vs 6
	// with
	// 7 vs 8

	WAVE/WAVE plotWITH = GetFullPlottingWITH(2)
	formula = "$var"
	WAVE/WAVE wvY = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	JWN_SetStringInWaveNote(wvY[0], SF_META_LEGEND_LINE_PREFIX, "legend")
	JWN_SetStringInWaveNote(wvY, SF_META_YAXISLABEL, "yaxislabel")
	plotWITH[0][%FORMULAY] = wvY
	formula                = "2"
	WAVE/WAVE wvX = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[0][%FORMULAX] = wvX

	formula = "3"
	WAVE/WAVE wvY = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[1][%FORMULAY] = wvY
	formula                = "4"
	WAVE/WAVE wvX = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[1][%FORMULAX] = wvX

	plotAND[0] = plotWITH

	WAVE/WAVE plotWITH = GetFullPlottingWITH(2)
	formula = "5"
	WAVE/WAVE wvY = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[0][%FORMULAY] = wvY
	formula                = "6"
	WAVE/WAVE wvX = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[0][%FORMULAX] = wvX

	formula = "7"
	WAVE/WAVE wvY = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[1][%FORMULAY] = wvY
	formula                = "8"
	WAVE/WAVE wvX = SFE_ExecuteFormula(formula, exd.graph, preProcess = 0)
	plotWITH[1][%FORMULAX] = wvX

	plotAND[1] = plotWITH

	Duplicate/O varBackup, varStorage

	return SFH_GetOutputForExecutor(plotAND, exd.graph, opShort)
End

static Function TestFullPlottingSpecificationCheckTrace(string win, variable traceIndex, variable yRef, variable xRef)

	string traces = TraceNameList(win, ";", 0x1)
	WAVE   wvY    = TraceNameToWaveRef(win, StringFromList(traceIndex, traces))
	WAVE   wvX    = XWaveRefFromTrace(win, StringFromList(traceIndex, traces))
	Make/FREE/D wvRef = {{yRef}}
	CHECK_EQUAL_WAVES(wvY, wvRef, mode = WAVE_DATA)
	wvRef[] = xRef
	CHECK_EQUAL_WAVES(wvX, wvRef, mode = WAVE_DATA)
End

static Function TestFullPlottingSpecification()

	string win, traces, lbl, annoText
	string graph, winResultBase

	graph = CreateFakeSweepBrowser_IGNORE()
	DFREF dfr = BSP_GetFolder(graph, MIES_BSP_PANEL_FOLDER)
	winResultBase = BSP_GetFormulaGraph(graph)

	SVAR funcName = $GetSFTestopName(graph)
	funcName = "TestFullPlottingOp"

	MIES_SF#SF_FormulaPlotter(graph, "testop()")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 1, 2)
	TestFullPlottingSpecificationCheckTrace(win, 1, 3, 4)
	lbl = AxisLabel(win, "left")
	CHECK_EQUAL_STR(lbl, "yaxislabel")
	annoText = StringByKey("TEXT", AnnotationInfo(win, SF_ANNOTATION_NAME))
	CHECK_GT_VAR(strsearch(annoText, " legend", 0), 0)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 5, 6)
	TestFullPlottingSpecificationCheckTrace(win, 1, 7, 8)

	MIES_SF#SF_FormulaPlotter(graph, "9 vs 9\rand\rtestop()")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 1)
	TestFullPlottingSpecificationCheckTrace(win, 0, 9, 9)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 1, 2)
	TestFullPlottingSpecificationCheckTrace(win, 1, 3, 4)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "2"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 5, 6)
	TestFullPlottingSpecificationCheckTrace(win, 1, 7, 8)

	MIES_SF#SF_FormulaPlotter(graph, "9 vs 9\rwith\rtestop()")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 3)
	TestFullPlottingSpecificationCheckTrace(win, 0, 9, 9)
	TestFullPlottingSpecificationCheckTrace(win, 1, 1, 2)
	TestFullPlottingSpecificationCheckTrace(win, 2, 3, 4)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 5, 6)
	TestFullPlottingSpecificationCheckTrace(win, 1, 7, 8)

	MIES_SF#SF_FormulaPlotter(graph, "testop()\rand\r9 vs 9")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 1, 2)
	TestFullPlottingSpecificationCheckTrace(win, 1, 3, 4)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 5, 6)
	TestFullPlottingSpecificationCheckTrace(win, 1, 7, 8)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "2"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 1)
	TestFullPlottingSpecificationCheckTrace(win, 0, 9, 9)

	MIES_SF#SF_FormulaPlotter(graph, "testop()\rwith\r9 vs 9")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 2)
	TestFullPlottingSpecificationCheckTrace(win, 0, 1, 2)
	TestFullPlottingSpecificationCheckTrace(win, 1, 3, 4)
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "1"
	REQUIRE_EQUAL_VAR(WindowExists(win), 1)
	traces = TraceNameList(win, ";", 0x1)
	CHECK_EQUAL_VAR(ItemsInList(traces), 3)
	TestFullPlottingSpecificationCheckTrace(win, 0, 5, 6)
	TestFullPlottingSpecificationCheckTrace(win, 1, 7, 8)
	TestFullPlottingSpecificationCheckTrace(win, 2, 9, 9)
End

static Function TestAddVariableToStorage()

	string graph

	graph = CreateFakeSweepBrowser_IGNORE()

	WAVE/WAVE varStorage = GetSFVarStorage(graph)
	Make/FREE result1, result2

	try
		SFH_AddVariableToStorage(graph, "", result1)
		FAIL()
	catch
		PASS()
	endtry

	try
		SFH_AddVariableToStorage(graph, "0VAR", result1)
		FAIL()
	catch
		PASS()
	endtry

	try
		SFH_AddVariableToStorage(graph, " VAR", result1)
		FAIL()
	catch
		PASS()
	endtry

	try
		SFH_AddVariableToStorage(graph, "VAR ", result1)
		FAIL()
	catch
		PASS()
	endtry

	result2[] = 2
	SFH_AddVariableToStorage(graph, "result1", result1)
	CHECK_EQUAL_VAR(FindDimLabel(varStorage, ROWS, "result1"), 0)
	WAVE wv = varStorage[%result1]
	CHECK_EQUAL_WAVES(result1, wv)

	SFH_AddVariableToStorage(graph, "result2", result2)
	CHECK_EQUAL_VAR(FindDimLabel(varStorage, ROWS, "result2"), 1)
	WAVE wv = varStorage[%result2]
	CHECK_EQUAL_WAVES(result2, wv)

	SFH_AddVariableToStorage(graph, "result1", result2)
	CHECK_EQUAL_VAR(FindDimLabel(varStorage, ROWS, "result1"), 0)
	WAVE wv = varStorage[%result1]
	CHECK_EQUAL_WAVES(result2, wv)
End

Function/WAVE TestErrorBarsOp(STRUCT SF_ExecutionData &exd)

	string opShort = SF_OP_TESTOP

	Make/FREE data = {1, 2, 3, 4}
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARXPLUS, {0.1, 0.2, 0.3, 0.4})
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARXMINUS, {0.5, 0.6, 0.7, 0.8})
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARYPLUS, {0.9, 0.10, 0.11, 0.12})
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARYMINUS, {0.13, 0.14, 0.15, 0.16})

	WAVE/WAVE output = SFH_CreateSFRefWave(exd.graph, opShort, 1)

	output[0] = data

	return SFH_GetOutputForExecutor(output, exd.graph, opShort)
End

static Function TestErrorBars()

	string win, info, traces, errorBarsInfo
	string graph, winResultBase

	graph = CreateFakeSweepBrowser_IGNORE()
	DFREF dfr = BSP_GetFolder(graph, MIES_BSP_PANEL_FOLDER)
	winResultBase = BSP_GetFormulaGraph(graph)

	SVAR funcName = $GetSFTestopName(graph)
	funcName = "TestErrorBarsOp"

	MIES_SF#SF_FormulaPlotter(graph, "testop()")
	win    = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"
	traces = TraceNameList(win, ";", 1 + 2)
	info   = TraceInfo(win, StringFromList(0, traces, ";"), 0)
	CHECK_PROPER_STR(info)

	errorBarsInfo = StringByKey("ERRORBARS", info)
	CHECK_EQUAL_STR(errorBarsInfo, "ErrorBars T000000d0_X XY,wave=(::MIES:trash:sf_errorbar_T000000d0_X_xplus,::MIES:trash:sf_errorbar_T000000d0_X_xminus),wave=(::MIES:trash:sf_errorbar_T000000d0_X_yplus,::MIES:trash:sf_errorbar_T000000d0_X_yminus)")
End

static Function/WAVE CreateDataWithErrorBars()

	Make/FREE/D data = {1, 2, 3, 4}
	Duplicate/FREE data, bars
	bars[] = 0.1
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARXPLUS, bars)
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARXMINUS, bars)
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARYPLUS, bars)
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARYMINUS, bars)

	return data
End

static Function/WAVE SetErrorBarsStyle(STRUCT SF_ExecutionData &exd, WAVE style)

	string opShort = SF_OP_TESTOP
	WAVE   data    = CreateDataWithErrorBars()
	JWN_SetWaveInWaveNote(data, SF_META_ERRORBARSTYLE, style)

	WAVE/WAVE output = SFH_CreateSFRefWave(exd.graph, opShort, 1)

	output[0] = data

	return SFH_GetOutputForExecutor(output, exd.graph, opShort)
End

Function/WAVE TestErrorBarsStyleShadedOp(STRUCT SF_ExecutionData &exd)

	WAVE wErrorbarStyle = CreateSFErrorbarStyleWave()
	wErrorbarStyle[%TYPE]         = SF_ERRORBARSTYLE_SHADED
	wErrorbarStyle[%FILLMODE]     = 5
	wErrorbarStyle[%FGCOLOR_R]    = 11
	wErrorbarStyle[%FGCOLOR_G]    = 12
	wErrorbarStyle[%FGCOLOR_B]    = 13
	wErrorbarStyle[%BGCOLOR_R]    = 14
	wErrorbarStyle[%BGCOLOR_G]    = 15
	wErrorbarStyle[%BGCOLOR_B]    = 16
	wErrorbarStyle[%NEGFILLMODE]  = 5
	wErrorbarStyle[%NEGFGCOLOR_R] = 17
	wErrorbarStyle[%NEGFGCOLOR_G] = 18
	wErrorbarStyle[%NEGFGCOLOR_B] = 19
	wErrorbarStyle[%NEGBGCOLOR_R] = 20
	wErrorbarStyle[%NEGBGCOLOR_G] = 21
	wErrorbarStyle[%NEGBGCOLOR_B] = 22

	return SetErrorBarsStyle(exd, wErrorbarStyle)
End

Function/WAVE TestErrorBarsStyleNormalOp(STRUCT SF_ExecutionData &exd)

	WAVE wErrorbarStyle = CreateSFErrorbarStyleWave()
	wErrorbarStyle[%TYPE] = SF_ERRORBARSTYLE_NORMAL

	return SetErrorBarsStyle(exd, wErrorbarStyle)
End

Function/WAVE TestErrorBarsStyleEllipseOp(STRUCT SF_ExecutionData &exd)

	WAVE wErrorbarStyle = CreateSFErrorbarStyleWave()
	wErrorbarStyle[%TYPE]     = SF_ERRORBARSTYLE_ELLIPSE
	wErrorbarStyle[%ELLMODE]  = 0
	wErrorbarStyle[%ELLP]     = 0.6837
	wErrorbarStyle[%ELLALPHA] = 32000

	return SetErrorBarsStyle(exd, wErrorbarStyle)
End

// IUTF_TD_GENERATOR DataGenerators#SF_ErrorBarStyles
static Function TestErrorBarsStyle([WAVE/T input])

	string win
	string graph, winResultBase

	graph = CreateFakeSweepBrowser_IGNORE()
	DFREF dfr = BSP_GetFolder(graph, MIES_BSP_PANEL_FOLDER)
	winResultBase = BSP_GetFormulaGraph(graph)

	SVAR funcName = $GetSFTestopName(graph)
	funcName = input[0]

	MIES_SF#SF_FormulaPlotter(graph, "testop()")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	string traces, info, errorBarsInfo
	traces = TraceNameList(win, ";", 1 + 2)
	info   = TraceInfo(win, StringFromList(0, traces, ";"), 0)
	CHECK_PROPER_STR(info)

	errorBarsInfo = StringByKey("ERRORBARS", info)
	CHECK_EQUAL_STR(errorBarsInfo, input[1])
End

Function/WAVE SetAxisOffsetOp(STRUCT SF_ExecutionData &exd)

	string opShort = SF_OP_TESTOP
	WAVE   data    = CreateDataWithErrorBars()

	WAVE/WAVE output = SFH_CreateSFRefWave(exd.graph, opShort, 1)
	output[0] = data
	JWN_SetNumberInWaveNote(output, SF_META_XAXISOFFSET, 10)
	JWN_SetNumberInWaveNote(output, SF_META_YAXISOFFSET, 12)

	return SFH_GetOutputForExecutor(output, exd.graph, opShort)
End

static Function TestAxisOffset()

	string win, rec, info, key
	string graph, winResultBase
	variable pos, offset

	graph = CreateFakeSweepBrowser_IGNORE()
	DFREF dfr = BSP_GetFolder(graph, MIES_BSP_PANEL_FOLDER)
	winResultBase = BSP_GetFormulaGraph(graph)

	SVAR funcName = $GetSFTestopName(graph)
	funcName = "SetAxisOffsetOp"

	MIES_SF#SF_FormulaPlotter(graph, "testop()")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	key = ";RECREATION:"

	info = AxisInfo(win, "bottom")
	CHECK_PROPER_STR(info)
	pos    = strsearch(info, key, 0)
	rec    = info[pos + strlen(key), Inf]
	offset = GetNumFromModifyStr(rec, "axOffset", "", 0)
	CHECK_EQUAL_VAR(offset, 10)

	info = AxisInfo(win, "left")
	CHECK_PROPER_STR(info)
	pos    = strsearch(info, key, 0)
	rec    = info[pos + strlen(key), Inf]
	offset = GetNumFromModifyStr(rec, "axOffset", "", 0)
	CHECK_EQUAL_VAR(offset, 12)
End

Function/WAVE SetAxisPercentageOp(STRUCT SF_ExecutionData &exd)

	string opShort = SF_OP_TESTOP
	WAVE   data    = CreateDataWithErrorBars()

	WAVE/WAVE output = SFH_CreateSFRefWave(exd.graph, opShort, 1)
	output[0] = data
	JWN_SetNumberInWaveNote(output, SF_META_XAXISPERCENT, 85)
	JWN_SetNumberInWaveNote(output, SF_META_YAXISPERCENT, 95)

	return SFH_GetOutputForExecutor(output, exd.graph, opShort)
End

static Function TestAxisPercentage()

	string win, rec, info, key
	string graph, winResultBase
	variable pos, offset

	graph = CreateFakeSweepBrowser_IGNORE()
	DFREF dfr = BSP_GetFolder(graph, MIES_BSP_PANEL_FOLDER)
	winResultBase = BSP_GetFormulaGraph(graph)

	SVAR funcName = $GetSFTestopName(graph)
	funcName = "SetAxisPercentageOp"

	MIES_SF#SF_FormulaPlotter(graph, "testop()")
	win = winResultBase + "_" + SF_WINNAME_SUFFIX_GRAPH + "#" + SF_WINNAME_SUFFIX_GRAPH + "0"

	key = ";RECREATION:"

	info = AxisInfo(win, "bottom")
	CHECK_PROPER_STR(info)
	pos    = strsearch(info, key, 0)
	rec    = info[pos + strlen(key), Inf]
	offset = GetNumFromModifyStr(rec, "axisEnab", "{", 1)
	CHECK_EQUAL_VAR(offset, 0.85)

	info = AxisInfo(win, "left")
	CHECK_PROPER_STR(info)
	pos    = strsearch(info, key, 0)
	rec    = info[pos + strlen(key), Inf]
	offset = GetNumFromModifyStr(rec, "axisEnab", "{", 1)
	CHECK_EQUAL_VAR(offset, 0.95)
End

/// Directly exercises SFE_ConvertNonFiniteElements' numpnts(subArray) == 0 guard (see #1863):
static Function TestNonFiniteConvertEmptyTextWave()

	Make/FREE/T/N=0 emptyText

	WAVE/Z converted = MIES_SFE#SFE_ConvertNonFiniteElements(emptyText)
	CHECK_WAVE(converted, NULL_WAVE)
End

/// Test op that returns an empty text wave, mimicking an operation result with no
/// entries (e.g. a lookup with zero matches)
static Function/WAVE TestNonFiniteEmptyTextOp(STRUCT SF_ExecutionData &exd)

	Make/FREE/T/N=0 output

	return SFH_GetOutputForExecutorSingle(output, exd.graph, SF_OP_TESTOP)
End

/// Integration counterpart to TestNonFiniteConvertEmptyTextWave
static Function TestNonFiniteEmptyTextInDatasetArray()

	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	win           = CreateFakeSweepData(win, device, sweepNo = 0)

	SVAR funcName = $GetSFTestopName(win)
	funcName = "UTF_SWEEPFORMULA#TestNonFiniteEmptyTextOp"

	WAVE/WAVE output = SFE_ExecuteFormula("[testop(), data()]", win, singleResult = 1, useVariables = 0)
	CHECK_WAVE(output, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(output, ROWS), 2)

	WAVE/WAVE testopSlot = output[0]
	CHECK_WAVE(testopSlot, WAVE_WAVE)
	CHECK_EQUAL_VAR(DimSize(testopSlot, ROWS), 1)

	WAVE/Z leaf = testopSlot[0]
	CHECK_WAVE(leaf, TEXT_WAVE)
	CHECK_EQUAL_VAR(DimSize(leaf, ROWS), 0)
End

static Function TestSFHIsArray()

	Make/FREE numData
	CHECK_EQUAL_VAR(SFH_IsArray(numData), 0)

	Make/FREE/N=1 numData
	CHECK_EQUAL_VAR(SFH_IsArray(numData), 0)

	Make/FREE/WAVE datasets
	CHECK_EQUAL_VAR(SFH_IsArray(datasets), 0)

	Make/FREE/WAVE/N=1 anArray
	CHECK_EQUAL_VAR(SFH_IsArray(anArray), 1)
End

static Function/WAVE TestAssertDataStackOP(STRUCT SF_ExecutionData &exd)

	variable result
	string formula, expr

	string opShort = SF_OP_TESTOP

	result = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 0)
	SFH_ASSERT(result < 3, "TestOP result threshold reached")

	sprintf expr, "result=testop(%d)", result + 1
	formula = SF_AddExpressionToFormula("", expr)
	SFE_ExecuteVariableAssignments(exd.graph, formula, allowEmptyCode = 1, newFrame = 1)

	Make/FREE/D output = {0}

	return SFH_GetOutputForExecutorSingle(output, exd.graph, opShort)
End

static Function/WAVE TestAssertDataStack2OP(STRUCT SF_ExecutionData &exd)

	variable result
	string   formula

	string opShort = SF_OP_TESTOP

	result = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 0)
	SFH_ASSERT(result < 3, "TestOP result threshold reached")

	sprintf formula, "testop(%d)", result + 1
	SFE_ExecuteFormula(formula, exd.graph, newFrame = 1)
	Make/FREE/D output = {0}

	return SFH_GetOutputForExecutorSingle(output, exd.graph, opShort)
End

/// @brief Test op for TestAssertDataStack3: dispatched once, as the base ("testop(0)") frame. From
/// there it makes *two sequential* nested (newFrame = 1) calls at two different call sites:
/// - "testop(1)": succeeds normally, so its frame is pushed and popped again before the second call
///   is made. This is what used to (a) freeze the base frame's LOCMSG and (b) release the base
///   frame's SRCLOCID as a side effect of rendering that frozen message.
/// - "testop(2)": fails via SFH_ASSERT, forcing the base frame's location to be rendered a second
///   time for the final error message.
///
/// In between the two nested calls, the base frame's own SRCLOCID is checked directly: it must
/// still be valid, i.e. not released by the first (already completed, popped) nested call.
static Function/WAVE TestAssertDataStack3OP(STRUCT SF_ExecutionData &exd)

	variable result
	string opShort = SF_OP_TESTOP

	result = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 0)

	if(result == 0)
		SFE_ExecuteFormula("testop(1)", exd.graph, newFrame = 1)

		WAVE/T baseFrame = SFH_GetOutermostAssertDataFrame()
		CHECK_EQUAL_VAR(JSON_IsValid(str2numSafe(baseFrame[%SRCLOCID])), 1)

		SFE_ExecuteFormula("testop(2)", exd.graph, newFrame = 1)
	elseif(result == 2)
		SFH_FATAL_ERROR("TestOP result threshold reached")
	endif
	// result == 1: succeeds trivially, no assert, no further nesting

	Make/FREE/D output = {0}

	return SFH_GetOutputForExecutorSingle(output, exd.graph, opShort)
End

/// @brief Test op for TestAssertDataStack4: dispatched once, as the base ("testop(0)") frame.
///        Reproduces the bug fixed for ivscc_apfrequency's tag-groups feature (see
///        SFH_PushAssertDataFrame/SFH_PopAssertDataFrame): the first nested (newFrame = 1) call
///        below runs a *multi-statement* internal formula (unlike testop(1)'s single statement in
///        TestAssertDataStack3OP), so SFE_FormulaExecutor's live JSON path tracker ends up deep
///        inside *that* formula's own document (e.g. "/4") by the time it finishes and its frame
///        is popped. Before the fix, that leftover path was never restored, so pushing the
///        *second*, sibling nested frame ("testop(2)") tried to look it up in the base frame's
///        own (much simpler, single-statement) SRCLOCID document instead, printing
///        "SFH_ASSERT: source path not found" via BUG()
static Function/WAVE TestAssertDataStack4OP(STRUCT SF_ExecutionData &exd)

	variable result, i
	string opShort = SF_OP_TESTOP
	string formula, expr

	result = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 0)

	if(result == 0)
		formula = ""
		for(i = 0; i < 5; i += 1)
			sprintf expr, "unusedVar%d = %d", i, i
			formula = SF_AddExpressionToFormula(formula, expr)
		endfor
		SFE_ExecuteVariableAssignments(exd.graph, formula, allowEmptyCode = 1, newFrame = 1)

		SFE_ExecuteFormula("testop(2)", exd.graph, newFrame = 1)
	elseif(result == 2)
		SFH_FATAL_ERROR("TestOP result threshold reached")
	endif

	Make/FREE/D output = {0}

	return SFH_GetOutputForExecutorSingle(output, exd.graph, opShort)
End

// IUTF_TD_GENERATOR DataGenerators#SF_AssertDataStackCases
static Function TestAssertDataStack([WAVE/T input])

	string win, device, err

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	win           = CreateFakeSweepData(win, device, sweepNo = 0)

	SVAR funcName = $GetSFTestopName(win)
	funcName = input[0]

	try
		SFE_ExecuteFormula("testop(0)", win)
		FAIL()
	catch
		SVAR sfError = $GetSweepFormulaOutputMessage()
		err = sfError
		CHECK_EQUAL_STR(err, input[1])

		SFH_ResetAssertDataStack()
		WAVE/WAVE assertDataStack = GetSFAssertDataStack()
		CHECK_EQUAL_VAR(DimSize(assertDataStack, ROWS), 0)
	endtry
End

/// Test op that echoes its first argument resolved as numeric scalar via SFH_GetArgumentAsNumeric
static Function/WAVE TestNonFiniteScalarArgOp(STRUCT SF_ExecutionData &exd)

	variable result
	string opShort = SF_OP_TESTOP

	result = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 0)

	Make/FREE/D output = {result}

	return SFH_GetOutputForExecutorSingle(output, exd.graph, opShort)
End

static Function TestNonFiniteScalarArgument()

	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	win           = CreateFakeSweepData(win, device, sweepNo = 0)

	SVAR funcName = $GetSFTestopName(win)
	funcName = "UTF_SWEEPFORMULA#TestNonFiniteScalarArgOp"

	// bare non-finite literals are accepted wherever a numeric scalar argument is taken, see #1863
	WAVE data = SFE_ExecuteFormula("testop(inf)", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {Inf}, mode = WAVE_DATA)

	WAVE data = SFE_ExecuteFormula("testop(-inf)", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {-Inf}, mode = WAVE_DATA)

	WAVE data = SFE_ExecuteFormula("testop(NaN)", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {NaN}, mode = WAVE_DATA)

	WAVE data = SFE_ExecuteFormula("testop(-NaN)", win, singleResult = 1, useVariables = 0)
	CHECK_EQUAL_WAVES(data, {NaN}, mode = WAVE_DATA)

	// textual arguments that are not non-finite literals are still rejected
	ExecuteSweepFormulaCode(win, "testop(abc)", expectFailure = 1)
End

/// Test op that allows only the first arguments value as value for the second argument
static Function/WAVE TestNonFiniteAllowedValuesOp(STRUCT SF_ExecutionData &exd)

	variable result, allowedValue
	string opShort = SF_OP_TESTOP

	allowedValue = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 0)
	result       = SFH_GetArgumentAsNumeric(exd, SF_OP_TESTOP, 1, allowedValues = {allowedValue})

	Make/FREE/D output = {80085}

	return SFH_GetOutputForExecutorSingle(output, exd.graph, opShort)
End

static Function TestNonFiniteAllowedValues()

	string win, device

	[win, device] = CreateEmptyUnlockedDataBrowserWindow()
	win           = CreateFakeSweepData(win, device, sweepNo = 0)

	SVAR funcName = $GetSFTestopName(win)
	funcName = "UTF_SWEEPFORMULA#TestNonFiniteAllowedValuesOp"

	ExecuteSweepFormulaCode(win, "testop(inf,inf)")
	ExecuteSweepFormulaCode(win, "testop(-inf,-inf)")
	ExecuteSweepFormulaCode(win, "testop(NaN,NaN)")
	ExecuteSweepFormulaCode(win, "testop(NaN,-NaN)")
	ExecuteSweepFormulaCode(win, "testop(-NaN,NaN)")
	ExecuteSweepFormulaCode(win, "testop(inf,-inf)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(inf,NaN)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(inf,-NaN)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(NaN,inf)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(NaN,-inf)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(-inf,inf)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(-inf,NaN)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(-inf,-NaN)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(inf,1)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(-inf,1)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(NaN,1)", expectFailure = 1)
	ExecuteSweepFormulaCode(win, "testop(-NaN,1)", expectFailure = 1)
End
