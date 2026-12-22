#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
#pragma ModuleName       = ConfigurationTest

/// @file UTF_ConfigurationTest.ipf
/// @brief __CONFIG_Test__ This file holds the tests for the Configuration saving/loading

static StrConstant REF_CONFIG_FILE          = "input:ConfigurationTest.json"
static StrConstant REF_CONFIG_FILE_RELEVANT = "input:ConfigurationTest_Relevant.json"
static StrConstant REF_TMP1_CONFIG_FILE     = "ConfigurationTest_temp1.json"
static StrConstant REF_TMP2_CONFIG_FILE     = "ConfigurationTest_temp2.json"
static StrConstant REF_DUP1_CONFIG_FILE     = "input:ConfigurationTest_DupCheck1.json"
static StrConstant REF_DUP2_CONFIG_FILE     = "input:ConfigurationTest_DupCheck2.json"
static Constant    CHECKBOX_CLICKED         = 1
static Constant    RADIO3_CLICKED           = 2

/// @brief Open a fresh template panel
static Function TEST_CASE_BEGIN_OVERRIDE(string testCase)

	TestCaseBeginCommon(testCase)

	Execute "MainPanel()"
	variable/G priorityFlag = 0
End

/// @brief Cleans up failing tests
static Function TEST_CASE_END_OVERRIDE(string testCase)

	KillWindow/Z MainPanel
	KillVariables/Z priorityFlag

	TestCaseEndCommon(testCase)
End

Window MainPanel() : Panel
	PauseUpdate; Silent 1 // building window...
	NewPanel/W=(1113, 368, 1711, 766)
	ShowTools/A
	SetDrawLayer UserBack
	Button button, pos={0.00, 0.00}, size={50.00, 20.00}, title="button"
	Button button, userdata(Config_PushButtonOnRestore)="1"
	CheckBox CheckBox, pos={60.00, 0.00}, size={68.00, 15.00}, title="CheckBox", value=1
	CheckBox CheckBox, userdata(Config_RestorePriority)="10"
	CheckBox CheckBox, userdata(Config_NiceName)="Check Me"
	CheckBox CheckBox, userdata(Config_JSONPath)="The real important controls"
	CheckBox CheckBox, proc=TCONF_CheckProc
	PopupMenu popup, pos={138.00, 0.00}, size={77.00, 19.00}, title="popup"
	PopupMenu popup, mode=1, popvalue="Yes", value=#"\"Yes;No;Maybe\""
	ValDisplay valdisp, pos={225.00, 0.00}, size={93.00, 17.00}, title="valdisp"
	ValDisplay valdisp, limits={0, 0, 0}, barmisc={0, 1000}, value=1337
	ValDisplay valdisp, userdata(Config_RestorePriority)="10"
	SetVariable setvar, pos={328.00, 0.00}, size={137.00, 18.00}, title="setvar"
	Slider slider, pos={0.00, 25.00}, size={589.00, 56.00}, labelBack=(65535, 49151, 55704)
	Slider slider, fColor=(19729, 1, 39321)
	Slider slider, userdata(Config_GroupPath)="level1;level2;"
	Slider slider, limits={0, 100, 1}, value=25, side=2, vert=0, ticks=7, thumbColor=(65535, 0, 0)
	TabControl tab, pos={1.00, 86.00}, size={266.00, 25.00}
	TabControl tab, labelBack=(49151, 65535, 49151), fColor=(1, 3, 39321)
	TabControl tab, tabLabel(0)="Tab 0", tabLabel(1)="Tab 1", tabLabel(2)="Tab 2"
	TabControl tab, tabLabel(3)="Tab 3", tabLabel(4)="Tab 4", value=3
	TitleBox titlebox, pos={4.00, 113.00}, size={47.00, 23.00}, title="titlebox"
	TitleBox titlebox, labelBack=(49151, 65535, 49151)
	GroupBox groupbox, pos={61.00, 113.00}, size={131.00, 73.00}, title="groupbox"
	GroupBox groupbox, labelBack=(65535, 65534, 49151)
	ListBox listbox, pos={202.00, 113.00}, size={159.00, 73.00}
	Chart chart, pos={371.00, 113.00}, size={108.00, 74.00}
	CustomControl customcontrol, pos={489.00, 113.00}, size={102.00, 74.00}
	CheckBox Radio1, pos={288.00, 206.00}, size={52.00, 15.00}, title="Radio1"
	CheckBox Radio1, value=0, mode=1
	CheckBox Radio2, pos={290.00, 232.00}, size={52.00, 15.00}, title="Radio2"
	CheckBox Radio2, value=0, mode=1
	CheckBox Radio3, pos={290.00, 259.00}, size={52.00, 15.00}, title="Radio3"
	CheckBox Radio3, value=1, mode=1
	CheckBox Radio3, proc=TCONF_CheckProc
	NewPanel/W=(11, 203, 273, 387)/HOST=#
	ModifyPanel cbRGB=(32768, 40777, 65535)
	CheckBox checkbox1, pos={10.00, 10.00}, size={70.00, 15.00}, title="TrueColor"
	CheckBox checkbox1, userdata(ControlArray)="ctrlArray"
	CheckBox checkbox1, userdata(ControlArrayIndex)="0", fStyle=1, fColor=(1, 3, 39321)
	CheckBox checkbox1, value=0
	CheckBox checkbox2, pos={10.00, 36.00}, size={81.00, 15.00}, title="Accelerator"
	CheckBox checkbox2, userdata(ControlArray)="ctrlArray"
	CheckBox checkbox2, userdata(ControlArrayIndex)="1", fStyle=1, fColor=(1, 3, 39321)
	CheckBox checkbox2, value=0
	CheckBox checkbox3, pos={11.00, 63.00}, size={78.00, 15.00}, title="superscalar"
	CheckBox checkbox3, userdata(ControlArray)="ctrlArray"
	CheckBox checkbox3, userdata(ControlArrayIndex)="2", fStyle=1, fColor=(1, 3, 39321)
	CheckBox checkbox3, value=0
	CheckBox checkbox4, pos={11.00, 91.00}, size={106.00, 15.00}, title="next generation"
	CheckBox checkbox4, userdata(ControlArray)="ctrlArray"
	CheckBox checkbox4, userdata(ControlArrayIndex)="3", fStyle=1, fColor=(1, 3, 39321)
	CheckBox checkbox4, value=0
	Button button1, pos={18.00, 125.00}, size={104.00, 55.00}, title="Select Best"
	Button button1, userdata(ControlArray)="ctrlArray"
	Button button1, userdata(ControlArrayIndex)="4", labelBack=(65535, 0, 0)
	Button button1, font="Trebuchet MS", fSize=18, fStyle=1, fColor=(65535, 0, 0)
	Button button1, valueColor=(65535, 65535, 0)
	PopupMenu popup, pos={135.00, 14.00}, size={116.00, 19.00}, title="Computer"
	PopupMenu popup, userdata(ControlArray)="ctrlArray"
	PopupMenu popup, userdata(ControlArrayIndex)="6", fStyle=1, fColor=(1, 3, 39321)
	PopupMenu popup, mode=1, popvalue="Amiga", value=#"\"Amiga;Atari ST\""
	RenameWindow #, SubPanel
	SetActiveSubwindow ##
	SetWindow kwTopWin, userdata(Config_RadioCouplingFunc)="ConfigurationTest#TCONF_RadioCoupling"
EndMacro

/// @brief RadioCoupling function for MainPanel, referred checkboxes are not actually implemented coupled.
Function/WAVE TCONF_RadioCoupling()

	Make/FREE/T/N=1 w
	w[0] = "Radio1;Radio2;Radio3;"
	return w
End

/// @brief CheckBox proc helper to check Config_RestorePriority
Function TCONF_CheckProc(STRUCT WMCheckboxAction &cba) : CheckBoxControl

	string ctrlName

	switch(cba.eventCode)
		case 2: // mouse up
			NVAR priorityFlag
			ctrlName = cba.ctrlName
			if(!CmpStr(ctrlName, "CheckBox"))
				priorityFlag = CHECKBOX_CLICKED
			elseif(!CmpStr(ctrlName, "Radio3"))
				priorityFlag = RADIO3_CLICKED
			endif
			break
		default:
			break
	endswitch

	return 0
End

static Function TCONF_ChangeGUIValues_IGNORE()

	CheckBox CheckBox, value=0
	PopupMenu popup, popvalue="Maybe"
	ValDisplay valdisp, value=_NUM:0
	TabControl tab, value=1
	CheckBox Radio3, value=0
	SetVariable setvar, value=setvarTest
	CheckBox checkbox3, win=#SubPanel, value=0
	PopupMenu popup, win=#SubPanel, popvalue="Atari ST"
End

/// @brief Saves a json to a text file in home path
static Function TCONF_SaveJSON(variable jsonID, string fName)

	string   out
	variable fnum

	out = JSON_Dump(jsonID, indent = 2)
	SaveTextFile(out, PrependExperimentFolder_IGNORE(fName))
End

/// @brief Normalize a JSON encoded string
static Function/S TCONF_NormalizeJSON(string s)

	variable jsonID = JSON_Parse(s)
	s = JSON_Dump(jsonID)
	JSON_Release(jsonID)

	return s
End

/// @brief helper function to compare two text files
static Function TCONF_CompareTextFiles(string fName1, string fName2)

	string s1, s2

	s1 = LoadTextFile(PrependExperimentFolder_IGNORE(fName1))
	s2 = LoadTextFile(PrependExperimentFolder_IGNORE(fName2))

	CHECK_EQUAL_STR(TCONF_NormalizeJSON(s1), TCONF_NormalizeJSON(s2))
End

/// @brief Save Test Panel and check against reference template
static Function TCONF_Save()

	string fName1 = "ConfigurationTest_compare1.txt"

	CONF_SaveWindow(PrependExperimentFolder_IGNORE(fName1))

	TCONF_CompareTextFiles(fName1, REF_CONFIG_FILE)
End

/// @brief Change Test Panel and Load, then save and check against reference template
static Function TCONF_Load()

	variable jsonID
	string actual, expected

	PrepareForPublishTest()

	string fName1 = "ConfigurationTest_compare1.txt"

	variable/G setvarTest

	TCONF_ChangeGUIValues_IGNORE()

	CONF_RestoreWindow(PrependExperimentFolder_IGNORE(REF_CONFIG_FILE))

	NVAR priorityFlag
	CHECK_EQUAL_VAR(priorityFlag, RADIO3_CLICKED)

	CONF_SaveWindow(PrependExperimentFolder_IGNORE(fName1))

	TCONF_CompareTextFiles(fName1, REF_CONFIG_FILE)

	jsonID   = FetchAndParseMessage(CONFIG_FINISHED_FILTER)
	expected = "MainPanel"
	actual   = JSON_GetString(jsonID, "window")
	CHECK_EQUAL_STR(actual, expected)

	KillVariables setvarTest
End

/// @brief Save Window with all relevant mask bits - Change Window - Restore it, compare to initial state
static Function TCONF_AllStates()

	string wName
	variable jsonID, jsonID2, saveMask

	wName    = GetMainWindow(GetCurrentWindow())
	saveMask = EXPCONFIG_SAVE_VALUE | EXPCONFIG_SAVE_POSITION | EXPCONFIG_SAVE_USERDATA | EXPCONFIG_SAVE_DISABLED | EXPCONFIG_SAVE_CTRLTYPE
	ModifyControl valdisp, win=$wName, userdata(testdata)="testdata"
	ModifyControl valdisp, win=$wName, userdata(testdatabase64)="\u0000"
	jsonID = CONF_AllWindowsToJSON(wName, saveMask)

	ModifyControl valdisp, win=$wName, align=1, size={100, 100}, pos={10, 10}
	DisableControl(wName, "valdisp")
	CONF_JSONToWindow(wName, saveMask, jsonID)
	jsonID2 = CONF_AllWindowsToJSON(wName, saveMask)
	TCONF_SaveJSON(jsonID, REF_TMP1_CONFIG_FILE)
	TCONF_SaveJSON(jsonID2, REF_TMP2_CONFIG_FILE)
	TCONF_CompareTextFiles(REF_TMP2_CONFIG_FILE, REF_TMP1_CONFIG_FILE)
End

static Function TCONF_RestoresAllBase64UserData()

	string   wName
	variable jsonID

	wName = GetMainWindow(GetCurrentWindow())
	ModifyControl valdisp, win=$wName, userdata(a)="\u0000a", userdata(b)="\u0000b"
	jsonID = CONF_AllWindowsToJSON(wName, EXPCONFIG_SAVE_USERDATA)

	ModifyControl valdisp, win=$wName, userdata(a)="", userdata(b)=""
	CONF_JSONToWindow(wName, EXPCONFIG_SAVE_USERDATA, jsonID)
	JSON_Release(jsonID)

	CHECK_EQUAL_STR(Base64Encode(GetUserData(wName, "valdisp", "a")), Base64Encode("\u0000a"))
	CHECK_EQUAL_STR(Base64Encode(GetUserData(wName, "valdisp", "b")), Base64Encode("\u0000b"))

	ControlInfo/W=$wName valdisp
	WAVE/T keys = GetUserDataKeys(S_recreation)
	CHECK_EQUAL_VAR(IsNaN(GetRowIndex(keys, str = "Base64 a")), 1)
	CHECK_EQUAL_VAR(IsNaN(GetRowIndex(keys, str = "Base64 b")), 1)
End

/// @brief RoundTrip with Save Only Relevant, compared to initial template file
static Function TCONF_RelevantValues()

	string wName
	variable jsonID, jsonID2, saveMask

	wName    = GetMainWindow(GetCurrentWindow())
	saveMask = EXPCONFIG_SAVE_ONLY_RELEVANT | EXPCONFIG_SAVE_VALUE
	jsonID   = CONF_AllWindowsToJSON(wName, saveMask)

	TCONF_ChangeGUIValues_IGNORE()

	CONF_JSONToWindow(wName, saveMask, jsonID)
	jsonID2 = CONF_AllWindowsToJSON(wName, saveMask)
	TCONF_SaveJSON(jsonID, REF_TMP1_CONFIG_FILE)
	TCONF_SaveJSON(jsonID2, REF_TMP2_CONFIG_FILE)
	TCONF_CompareTextFiles(REF_TMP2_CONFIG_FILE, REF_CONFIG_FILE_RELEVANT)
End

/// @brief Check for Duplicate NiceNames on Save
static Function TCONF_DupNiceName()

	string wName

	wName = GetMainWindow(GetCurrentWindow())
	CheckBox CheckBox, win=$wName, userdata(Config_NiceName)="BUTTON"
	try
		CONF_SaveWindow(PrependExperimentFolder_IGNORE(REF_TMP1_CONFIG_FILE))
		FAIL()
	catch
		PASS()
	endtry
End

/// @brief Check for Reserved NiceNames - CtrlGroup Suffix on Save
static Function TCONF_ReservedNiceName()

	string wName

	wName = GetMainWindow(GetCurrentWindow())
	CheckBox CheckBox, win=$wName, userdata(Config_NiceName)="BUTTON ControlGroup"
	try
		CONF_SaveWindow(PrependExperimentFolder_IGNORE(REF_TMP1_CONFIG_FILE))
		FAIL()
	catch
		PASS()
	endtry
End

/// @brief Check for Duplicate CtrlArrayNames on Save
static Function TCONF_DupCtrlArrayName()

	string wName

	wName = GetMainWindow(GetCurrentWindow())
	CheckBox CheckBox, win=$wName, userdata(ControlArray)="BUTTON"
	try
		CONF_SaveWindow(PrependExperimentFolder_IGNORE(REF_TMP1_CONFIG_FILE))
		FAIL()
	catch
		PASS()
	endtry
End

/// @brief Check for Duplicate NiceNames on Restore
static Function TCONF_DupNiceNameRestore()

	try
		CONF_RestoreWindow(PrependExperimentFolder_IGNORE(REF_DUP1_CONFIG_FILE))
		FAIL()
	catch
		PASS()
	endtry
End

/// @brief Check for Duplicate CtrlArrayNames on Restore
static Function TCONF_DupCtrlArrayNameRestore()

	try
		CONF_RestoreWindow(PrependExperimentFolder_IGNORE(REF_DUP2_CONFIG_FILE))
		FAIL()
	catch
		PASS()
	endtry
End

/// @brief Check for notebook window saving
static Function TCONF_SaveNotebookAndRestore()

	string wName      = "nbText"
	string fName      = "NotebookTest.json"
	string nbTextRef  = "This is fine."
	string nbTextRef2 = "This is not fine."
	string nbText, expected, actual
	variable jsonID

	PrepareForPublishTest()

	DoWindow/K $wName
	NewNotebook/N=$wName/F=0
	ReplaceNotebookText(wName, nbTextRef)
	CONF_SaveWindow(PrependExperimentFolder_IGNORE(fName))
	ReplaceNotebookText(wName, nbTextRef2)
	CONF_RestoreWindow(PrependExperimentFolder_IGNORE(fName))
	nbText = GetNotebookText(wName, mode = 2)
	CHECK_EQUAL_STR(nbTextRef, nbText)

	jsonID   = FetchAndParseMessage(CONFIG_FINISHED_FILTER)
	expected = wName
	actual   = JSON_GetString(jsonID, "window")
	CHECK_EQUAL_STR(actual, expected)

	ReplaceNotebookText(wName, nbTextRef)
	SetWindow $wName, userdata($EXPCONFIG_UDATA_EXCLUDE_RESTORE)="1"
	SetWindow $wName, userdata($EXPCONFIG_UDATA_EXCLUDE_SAVE)="1"
	CONF_SaveWindow(PrependExperimentFolder_IGNORE(fName))
	ReplaceNotebookText(wName, nbTextRef2)
	CONF_RestoreWindow(PrependExperimentFolder_IGNORE(fName))
	nbText = GetNotebookText(wName, mode = 2)
	CHECK_EQUAL_STR(nbTextRef2, nbText)

	jsonID   = FetchAndParseMessage(CONFIG_FINISHED_FILTER)
	expected = wName
	actual   = JSON_GetString(jsonID, "window")
	CHECK_EQUAL_STR(actual, expected)
End

/// @brief Checks if every (qualified) panel has a panel type set
///
/// UTF_TD_GENERATOR DataGenerators#GetMiesMacrosWithPanelType
static Function TCONF_CheckMacrosForPanelType([string str])

	string win, panelType

	Execute/Q str + "()"
	win       = WinName(0, -1)
	panelType = GetUserData(win, "", EXPCONFIG_UDATA_PANELTYPE)
	INFO("Panel: " + win)
	CHECK_PROPER_STR(panelType)
End

static Function TCONF_CheckHideState()

	string panel, subPanel
	variable jsonID
	variable saveRestoreMask = EXPCONFIG_SAVE_VALUE

	NewPanel
	panel = S_name

	NewPanel/EXT=1/HOST=#/N=sub
	subPanel = panel + "#sub"
	SetWindow $subPanel, hide=1
	// main panel is shown, subwindow is hidden

	jsonID = CONF_AllWindowsToJSON(panel, saveRestoreMask)

	CHECK_EQUAL_VAR(JSON_GetVariable(jsonID, "Panel0#sub/Window Properties/Hide"), 1)

	// all are shown again
	SetWindow $subPanel, hide=0
	CHECK_EQUAL_VAR(IsWindowHidden(subPanel), 0)

	CONF_JSONToWindow(panel, saveRestoreMask, jsonID)
	DoUpdate/W=$panel

	// and now the subwindow is hidden again
	CHECK_EQUAL_VAR(IsWindowHidden(subPanel), 1)
End

static Function TCONF_DataBrowserAndHideState()

	variable mask, jsonID
	string win, bsPanel

	win     = DB_OpenDataBrowser()
	bsPanel = BSP_GetPanel(win)

	CHECK(IsControlHidden(win, BSP_SHOW_WIN_BUTTON))
	CHECK_EQUAL_VAR(IsWindowHidden(bsPanel), 0)
	KillWindow $bsPanel
	Sleep/S 0.1
	CHECK(IsControlEnabledAndVisible(win, BSP_SHOW_WIN_BUTTON))
	CHECK_EQUAL_VAR(IsWindowHidden(bsPanel), 1)

	mask = EXPCONFIG_SAVE_VALUE | EXPCONFIG_SAVE_POSITION | EXPCONFIG_SAVE_USERDATA | EXPCONFIG_SAVE_DISABLED | EXPCONFIG_SAVE_CTRLTYPE

	jsonID = CONF_AllWindowsToJSON(win, mask)
	KillWindow $win

	win = DB_OpenDataBrowser()
	CHECK(IsControlHidden(win, BSP_SHOW_WIN_BUTTON))
	CHECK_EQUAL_VAR(IsWindowHidden(bsPanel), 0)
	CONF_JSONToWindow(win, mask, jsonID)
	Sleep/S 0.1
	// the restore button is correctly displayed
	CHECK(IsControlEnabledAndVisible(win, BSP_SHOW_WIN_BUTTON))
	CHECK_EQUAL_VAR(IsWindowHidden(bsPanel), 1)
	JSON_Release(jsonID)
End

static Function AmplifierTypeConversionWorks()

	CHECK_EQUAL_STR(MIES_CONF#CONF_AmplifierTypeToString(AMPLIFIER_TYPE_MCC), "MCC")
	CHECK_EQUAL_STR(MIES_CONF#CONF_AmplifierTypeToString(AMPLIFIER_TYPE_SUTTER), "Sutter")

	CHECK_EQUAL_VAR(MIES_CONF#CONF_AmplifierTypeFromString("MCC"), AMPLIFIER_TYPE_MCC)
	CHECK_EQUAL_VAR(MIES_CONF#CONF_AmplifierTypeFromString("Sutter"), AMPLIFIER_TYPE_SUTTER)

	// no amplifier has no string representation
	try
		MIES_CONF#CONF_AmplifierTypeToString(AMPLIFIER_TYPE_NONE)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	try
		MIES_CONF#CONF_AmplifierTypeFromString("unknown")
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry
End

static Function AmplifierTypeFromConfigWorks()

	variable jsonID
	string path = "/Amplifier"

	jsonID = JSON_New()
	JSON_AddTreeObject(jsonID, path)

	JSON_SetString(jsonID, path + "/Type", "Sutter")
	CHECK_EQUAL_VAR(MIES_CONF#CONF_GetAmplifierTypeFromConfig(jsonID, path), AMPLIFIER_TYPE_SUTTER)

	// configurations without type only know MCC amplifiers
	JSON_Remove(jsonID, path + "/Type")
	JSON_SetVariable(jsonID, path + "/Serial", 1234)
	JSON_SetVariable(jsonID, path + "/Channel", 1)
	CHECK_EQUAL_VAR(MIES_CONF#CONF_GetAmplifierTypeFromConfig(jsonID, path), AMPLIFIER_TYPE_MCC)

	JSON_SetNull(jsonID, path + "/Serial")
	CHECK_EQUAL_VAR(MIES_CONF#CONF_GetAmplifierTypeFromConfig(jsonID, path), AMPLIFIER_TYPE_NONE)

	// invalid serial
	JSON_SetString(jsonID, path + "/Serial", "1234")
	try
		MIES_CONF#CONF_GetAmplifierTypeFromConfig(jsonID, path)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	// missing serial
	JSON_Remove(jsonID, path + "/Serial")
	try
		MIES_CONF#CONF_GetAmplifierTypeFromConfig(jsonID, path)
		FAIL()
	catch
		CHECK_NO_RTE()
	endtry

	JSON_Release(jsonID)
End
