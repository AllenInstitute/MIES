#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = ExportToNWB

static StrConstant TWO_DEVICES_FILENAME       = "NWB-Export-bug-two-devices.pxp"
static StrConstant PULSETRAIN_STIMSET_REGEXP  = "(?i)^PulseTrain_10Hz_DA_0_"
static StrConstant X4_RECOVERY_STIMSET_REGEXP = "(?i)^X4_Recovery_50Hz_DA_0_"

/// UTF_TD_GENERATOR HistoricDataHelpers#GetHistoricDataFilesPXP
static Function TestExportingDataToNWB([string str])

	string templateName, nwbFileName, device
	variable nwbVersion = GetNWBVersion()

	LoadMIESFolderFromPXP("input:" + str)

	PathInfo home
	templateName = S_path + GetBaseName(str)
	// attempt export
	NWB_ExportAllData(nwbVersion, overrideFileTemplate = templateName, writeStoredTestPulses = 1, writeIgorHistory = 1)

	CHECK_NO_RTE()

	WAVE/T devicesWithContent = ListToTextWave(GetAllDevicesWithContent(contentType = CONTENT_TYPE_ALL), ";")
	for(device : devicesWithContent)
		nwbFileName = templateName + MIES_NWB#NWB_GetFileNameSuffixDevice(device) + ".nwb"
		CHECK_EQUAL_VAR(FileExists(nwbFileName), 1)
	endfor
End

static Function TestExportWritesOnlyStimsetsOfDevice()

	string templateName, stimsets, matches
	variable fileID, stimsetCol
	variable nwbVersion = GetNWBVersion()

	Make/FREE/T files = {TWO_DEVICES_FILENAME}
	DownloadFilesIfRequired(files)
	LoadMIESFolderFromPXP("input:" + TWO_DEVICES_FILENAME)

	WAVE/T devices = ListToTextWave(GetAllDevicesWithContent(contentType = CONTENT_TYPE_ALL), ";")
	CHECK_EQUAL_TEXTWAVES(devices, {"ITC18USB_Dev_0", "Dev1"})

	// both devices acquired PulseTrain_10Hz_DA_0, let the first one use another stimset
	WAVE/T textualValues = GetLBTextualValues(devices[0])
	stimsetCol                     = FindDimLabel(textualValues, COLS, STIM_WAVE_NAME_KEY)
	textualValues[][stimsetCol][0] = SelectString(cmpstr(textualValues[p][stimsetCol][0], "PulseTrain_10Hz_DA_0"), "X4_Recovery_50Hz_DA_0", textualValues[p][stimsetCol][0])

	PathInfo home
	templateName = S_path + "StimsetsPerDevice"
	NWB_ExportAllData(nwbVersion, overrideFileTemplate = templateName, overwrite = 1)

	fileID   = H5_OpenFile(templateName + MIES_NWB#NWB_GetFileNameSuffixDevice(devices[0]) + ".nwb")
	stimsets = H5_ListGroupMembers(fileID, "/general/stimsets")
	H5_CloseFile(fileID)
	matches = GrepList(stimsets, PULSETRAIN_STIMSET_REGEXP)
	CHECK_EMPTY_STR(matches)
	CHECK_EQUAL_VAR(ItemsInList(GrepList(stimsets, X4_RECOVERY_STIMSET_REGEXP)), 3)

	fileID   = H5_OpenFile(templateName + MIES_NWB#NWB_GetFileNameSuffixDevice(devices[1]) + ".nwb")
	stimsets = H5_ListGroupMembers(fileID, "/general/stimsets")
	H5_CloseFile(fileID)
	matches = GrepList(stimsets, X4_RECOVERY_STIMSET_REGEXP)
	CHECK_EMPTY_STR(matches)
	CHECK_EQUAL_VAR(ItemsInList(GrepList(stimsets, PULSETRAIN_STIMSET_REGEXP)), 3)
End

/// UTF_TD_GENERATOR HistoricDataHelpers#GetHistoricDataFilesNWB
static Function TestSweepBrowserExportToNWB([string str])

	string file, win, abWin, sweepBrowsers, fileType, dataFolder, nwbFileName

	file                   = "input:" + str
	[abWin, sweepBrowsers] = OpenAnalysisBrowser({file})
	win                    = StringFromList(0, sweepBrowsers)

	WAVE/T map = GetAnalysisBrowserMap()
	fileType = map[0][%FileType]
	if(CmpStr(fileType, ANALYSISBROWSER_FILE_TYPE_NWBv1))
		SKIP_TESTCASE()
	endif

	MIES_AB#AB_ReExport(0, 0)
	CHECK_NO_RTE()

	dataFolder = map[0][%DataFolder]
	WAVE/T devices = ListToTextWave(MIES_AB#AB_GetAllDevicesForExperiment(dataFolder), ";")
	for(device : devices)
		nwbFileName = MIES_AB#AB_ReExportGetNewFullFilePath(map[0][%DiscLocation], DimSize(devices, ROWS), device)
		CHECK_EQUAL_VAR(FileExists(nwbFileName), 1)
	endfor
End
