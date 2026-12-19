#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = UTILSTEST_MIES_GUI

/// EqualizeVerticalAxesRanges
/// @{

static Function EVAR_UsesRangeOfClampModeForSingleTraceAxes()

	string graph

	Make/O/D/N=10 vcData = p * 50
	Make/O/D/N=10 icData = p

	Display/L=vcAxis vcData
	graph = S_name
	AppendToGraph/W=$graph/L=icAxis icData
	TUD_SetUserDataFromWaves(graph, "vcData", {"traceName", "fullPath", "YAXIS", "clampMode"}, {"vcData", GetWavesDataFolder(vcData, 2), "vcAxis", num2str(V_CLAMP_MODE)})
	TUD_SetUserDataFromWaves(graph, "icData", {"traceName", "fullPath", "YAXIS", "clampMode"}, {"icData", GetWavesDataFolder(icData, 2), "icAxis", num2str(I_CLAMP_MODE)})
	DoUpdate/W=$graph

	EqualizeVerticalAxesRanges(graph, rangePerClampMode = 1)

	GetAxis/W=$graph/Q vcAxis
	CHECK_EQUAL_VAR(V_max - V_min, 450)

	GetAxis/W=$graph/Q icAxis
	CHECK_EQUAL_VAR(V_max - V_min, 9)

	KillWindow $graph
	KillWaves vcData, icData
End

static Function EVAR_UsesGlobalRangeForAxesWithMixedClampModes()

	string graph

	Make/O/D/N=10 vcData1 = p
	Make/O/D/N=10 icData1 = p * 2
	Make/O/D/N=10 vcData2 = p
	Make/O/D/N=10 icData2 = p * 50

	Display/L=mixedAxis vcData1, icData1, vcData2
	graph = S_name
	AppendToGraph/W=$graph/L=icAxis icData2
	TUD_SetUserDataFromWaves(graph, "vcData1", {"traceName", "fullPath", "YAXIS", "clampMode"}, {"vcData1", GetWavesDataFolder(vcData1, 2), "mixedAxis", num2str(V_CLAMP_MODE)})
	TUD_SetUserDataFromWaves(graph, "icData1", {"traceName", "fullPath", "YAXIS", "clampMode"}, {"icData1", GetWavesDataFolder(icData1, 2), "mixedAxis", num2str(I_CLAMP_MODE)})
	TUD_SetUserDataFromWaves(graph, "vcData2", {"traceName", "fullPath", "YAXIS", "clampMode"}, {"vcData2", GetWavesDataFolder(vcData2, 2), "mixedAxis", num2str(V_CLAMP_MODE)})
	TUD_SetUserDataFromWaves(graph, "icData2", {"traceName", "fullPath", "YAXIS", "clampMode"}, {"icData2", GetWavesDataFolder(icData2, 2), "icAxis", num2str(I_CLAMP_MODE)})
	DoUpdate/W=$graph

	EqualizeVerticalAxesRanges(graph, rangePerClampMode = 1)

	GetAxis/W=$graph/Q mixedAxis
	CHECK_EQUAL_VAR(V_max - V_min, 450)

	KillWindow $graph
	KillWaves vcData1, icData1, vcData2, icData2
End

/// @}
