#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = DataBrowserTests

// UTF_TD_GENERATOR DataGenerators#DeviceNameGeneratorMD1
Function CanFindAllDataBrowsers([string str])

	string win, bsPanel

	// locked device
	ACD_CreateLockedDAEphys(str)

	// first db
	ACD_CreateLockedDatabrowser(str)

	// second db
	ACD_CreateLockedDatabrowser(str)

	WAVE/Z/T matches = DB_FindAllDataBrowser(str)
	CHECK_WAVE(matches, TEXT_WAVE)

	CHECK_EQUAL_VAR(DimSize(matches, ROWS), 2)

	WAVE/Z/T matchesAll = DB_FindAllDataBrowser(str, mode = BROWSER_MODE_ALL)
	CHECK_EQUAL_WAVES(matches, matchesAll)

	WAVE/Z/T matchesUser = DB_FindAllDataBrowser(str, mode = BROWSER_MODE_USER)
	CHECK_EQUAL_WAVES(matches, matchesUser)

	WAVE/Z/T matchesAuto = DB_FindAllDataBrowser(str, mode = BROWSER_MODE_AUTOMATION)
	CHECK_WAVE(matchesAuto, NULL_WAVE)

	DB_GetBoundDataBrowser(str, mode = BROWSER_MODE_AUTOMATION)

	WAVE/Z/T matchesAuto = DB_FindAllDataBrowser(str, mode = BROWSER_MODE_AUTOMATION)
	CHECK_WAVE(matchesAuto, TEXT_WAVE)

	CHECK_EQUAL_VAR(DimSize(matchesAuto, ROWS), 1)
End

// UTF_TD_GENERATOR DataGenerators#DeviceNameGeneratorMD1
Function CheckWindowTitles([string str])

	string win

	ACD_CreateLockedDAEphys(str)

	// check window titles

	win = DB_GetBoundDataBrowser(str, mode = BROWSER_MODE_USER)
	GetWindow $win, wtitle
	CHECK_EQUAL_STR(S_Value, "Browser with \"" + str + "\"")

	win = DB_GetBoundDataBrowser(str, mode = BROWSER_MODE_AUTOMATION)
	GetWindow $win, wtitle
	CHECK_EQUAL_STR(S_Value, "Browser with \"" + str + "\" (A*U*T*O*M*A*T*I*O*N)")
End

// UTF_TD_GENERATOR DataGenerators#AllDatabrowserSubWindows
Function RestoreButtonWorks([string str])

	string win, subWindow

	win       = DB_OpenDatabrowser()
	subWindow = str

	CHECK(WindowExists(subWindow))

	// restore button is hidden
	CHECK(IsControlHidden(win, BSP_SHOW_WIN_BUTTON))

	// restore button is not hidden amymore after killing the subwindow
	KillWindow $subWindow
	CHECK(!IsControlHidden(win, BSP_SHOW_WIN_BUTTON))

	// subwindow is hidden
	GetWindow $subWindow, hide
	CHECK_EQUAL_VAR(V_Value, 0x1)

	// restoring
	PGC_SetAndActivateControl(win, BSP_SHOW_WIN_BUTTON)
	CHECK(WindowExists(subWindow))

	// subwindow is not hidden
	GetWindow $subWindow, hide
	CHECK_EQUAL_VAR(V_Value, 0x0)

	// but the button is hidden again
	CHECK(IsControlHidden(win, BSP_SHOW_WIN_BUTTON))
End

Function NextPreviousSweepUnlocked()

	string win, scPanel

	win     = DB_OpenDatabrowser()
	scPanel = BSP_GetSweepControlsPanel(win)

	try
		PGC_SetAndActivateControl(scPanel, "button_SweepControl_NextSweep")
		PGC_SetAndActivateControl(scPanel, "button_SweepControl_PrevSweep")
		PASS()
	catch
		FAIL()
	endtry
End

// UTF_TD_GENERATOR DataGenerators#DeviceNameGeneratorMD1
Function NextPreviousNoData([string str])

	string win, scPanel

	ACD_CreateLockedDAEphys(str)

	win     = DB_OpenDatabrowser()
	scPanel = BSP_GetSweepControlsPanel(win)

	try
		PGC_SetAndActivateControl(scPanel, "button_SweepControl_NextSweep")
		PGC_SetAndActivateControl(scPanel, "button_SweepControl_PrevSweep")
		PASS()
	catch
		FAIL()
	endtry
End

// UTF_TD_GENERATOR DataGenerators#DeviceNameGeneratorMD1
static Function DDAQDisplayModeWorks([string str])

	[STRUCT ACD_DAQSettings s] = ACD_InitDAQSettingsFromString("MD1_RA0_I0_L0_BKG1_dDAQ1"                   + \
	                                                           "__HS0_DA0_AD0_CM:VC:_ST:StimulusSetA_DA_0:" + \
	                                                           "__HS1_DA1_AD1_CM:VC:_ST:StimulusSetA_DA_0:")

	ACD_AcquireData(s, str)
End

static Function DDAQDisplayModeWorks_REENTRY([string str])

	string win, axis, axisDesc
	variable first, last, numRegions

	win = DB_GetBoundDataBrowser(str)
	PGC_SetAndActivateControl(BSP_GetPanel(win), "check_BrowserSettings_dDAQ", val = CHECKBOX_SELECTED)

	// the horizontal axes of the dDAQ regions are side by side
	WAVE/T axes = ListToTextWave(GrepList(AxisList(win), "_b$"), ";")
	REQUIRE_GT_VAR(DimSize(axes, ROWS), 0)

	for(axis : axes)
		axisDesc = AxisInfo(win, axis)
		sscanf StringByKey("axisEnab(x)", axisDesc, "=", ";"), "{%g,%g}", first, last
		INFO("axis: %s, first: %g, last: %g", s0 = axis, n0 = first, n1 = last)
		CHECK_EQUAL_VAR(V_flag, 2)
		CHECK_GE_VAR(first, 0)
		CHECK_LT_VAR(first, last)
		CHECK_LE_VAR(last, 1)

		numRegions += (first > 0)
	endfor

	CHECK_GT_VAR(numRegions, 0)
End

static Function [variable first, variable last] GetADTraceRange(string win, variable region)

	WAVE/Z/T ranges = TUD_GetUserDataAsWave(win, "YRANGE", keys = {"channelType", "headstage", "occurence"}, values = {"AD", "0", num2str(region)})
	REQUIRE_WAVE(ranges, TEXT_WAVE)
	REQUIRE_EQUAL_VAR(DimSize(ranges, ROWS), 1)

	sscanf ranges[0], "[%d,%d][0]", first, last
	REQUIRE_EQUAL_VAR(V_flag, 2)

	return [first, last]
End

// UTF_TD_GENERATOR DataGenerators#DeviceNameGeneratorMD1
static Function DDAQDisplayModeUsesRegionPositions([string str])

	[STRUCT ACD_DAQSettings s] = ACD_InitDAQSettingsFromString("MD1_RA0_I0_L0_BKG1_dDAQ1"                   + \
	                                                           "__HS0_DA0_AD0_CM:VC:_ST:StimulusSetA_DA_0:" + \
	                                                           "__HS2_DA2_AD2_CM:VC:_ST:StimulusSetA_DA_0:")

	ACD_AcquireData(s, str)
End

static Function DDAQDisplayModeUsesRegionPositions_REENTRY([string str])

	string win, bsPanel
	variable firstHS0, lastHS0, firstHS2, lastHS2, first, last

	win     = DB_GetBoundDataBrowser(str)
	bsPanel = BSP_GetPanel(win)
	PGC_SetAndActivateControl(bsPanel, "check_BrowserSettings_dDAQ", val = CHECKBOX_SELECTED)

	// no dDAQ delay, so the region of HS2 follows directly the one of HS0
	[firstHS0, lastHS0] = GetADTraceRange(win, 0)
	[firstHS2, lastHS2] = GetADTraceRange(win, 1)
	CHECK_EQUAL_VAR(firstHS2 - firstHS0, lastHS0 - firstHS0)

	// only the region of HS2
	PGC_SetAndActivateControl(bsPanel, "slider_BrowserSettings_dDAQ", val = 2)
	[first, last] = GetADTraceRange(win, 0)
	CHECK_EQUAL_VAR(first, firstHS2)
	CHECK_EQUAL_VAR(last, lastHS2)
End
