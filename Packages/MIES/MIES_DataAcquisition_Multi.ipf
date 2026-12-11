#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1

#ifdef AUTOMATED_TESTING
#pragma ModuleName = MIES_DAQ_MD
#endif // AUTOMATED_TESTING

/// @file MIES_DataAcquisition_Multi.ipf
/// @brief __DQM__ Routines for Multi Device Data acquisition

/// @brief Fifo monitor for DAQ Multi Device
///
/// @ingroup BackgroundFunctions
Function DQM_FIFOMonitor(STRUCT BackgroundStruct &s)

	variable deviceID, isFinished, hardwareType
	variable i, j, err, fifoLatest, result, channel, lastTP, gotTPChannels, newSamplesCount
	variable bufferSize
	string device, fifoChannelName, fifoName, errMsg
	WAVE ActiveDeviceList = GetDQMActiveDeviceList()

	if(s.wmbs.started)
		s.wmbs.started             = 0
		s.threadDeadCount          = 0
		s.ticksLastReceivedFifoPos = ticks
		s.lastReceivedFifoPos      = HARDWARE_ITC_FIFO_ERROR
	endif

	for(i = 0; i < DimSize(ActiveDeviceList, ROWS); i += 1) // NOLINT
		deviceID     = ActiveDeviceList[i][%DeviceID]
		hardwareType = ActiveDeviceList[i][%HardwareType]
		device       = HW_GetMainDeviceName(hardwareType, deviceID, flags = HARDWARE_ABORT_ON_ERROR)
		isFinished   = 0

		WAVE TPSettingsCalc = GetTPSettingsCalculated(device)

		switch(hardwareType)
			case HARDWARE_SUTTER_DAC:
				if(ROVar(GetSU_AcquisitionError(device)))
					LOG_AddEntry(PACKAGE_MIES, "hardware error", stacktrace = 1)
					DQ_StopOngoingDAQ(device, DQ_STOP_REASON_HW_ERROR, startTPAfterDAQ = 0)
					continue
				endif

				fifoLatest = HW_SU_GetADCSamplePosition()
				isFinished = HW_GetEffectiveADCWaveLength(device, DATA_ACQUISITION_MODE) == fifoLatest
				break
			case HARDWARE_NI_DAC:

				AssertOnAndClearRTError()
				try
					NVAR fifoPosGlobal = $GetFifoPosition(device)
					fifoName = GetNIFIFOName(deviceID)
					FIFOStatus/Q $fifoName
					ASSERT(V_Flag != 0, "FIFO does not exist!")
					newSamplesCount = V_FIFOChunks - fifoPosGlobal
					if(newSamplesCount < 2)
						// workaround for Igor Pro bug 5092
						continue // no new data -> next device
					endif

					Make/FREE/N=(0) wNIReadOut
					WAVE/WAVE NIDataWave = GetDAQDataWave(device, DATA_ACQUISITION_MODE)
					for(j = 0; j < V_FIFOnchans; j += 1)

						fifoChannelName = StringByKey("NAME" + num2str(j), S_Info)
						channel         = str2num(fifoChannelName)
						WAVE NIChannel = NIDataWave[channel]
						FIFO2WAVE/R=[fifoPosGlobal, fifoPosGlobal + newSamplesCount - 1] $fifoName, $fifoChannelName, wNIReadOut; AbortOnRTE

						bufferSize = DimSize(NIChannel, ROWS)
						fifoLatest = min(V_FIFOChunks, bufferSize)
						isFinished = (fifoLatest == bufferSize) ? 1 : isFinished
						multithread NIChannel[fifoPosGlobal, fifoLatest - 1] = wNIReadOut[p - fifoPosGlobal]
						SetScale/P x, 0, DimDelta(wNIReadOut, ROWS) * ONE_TO_MILLI, "ms", NIChannel

					endfor
				catch
					errMsg = GetRTErrMessage()
					err    = ClearRTError()
					LOG_AddEntry(PACKAGE_MIES, "hardware error", stacktrace = 1)
					DQ_StopOngoingDAQ(device, DQ_STOP_REASON_HW_ERROR, startTPAfterDAQ = 0)
					if(err == 18)
						FATAL_ERROR("Acquisition FIFO overflow, data lost. This may happen if the computer is too slow.")
					endif

					FATAL_ERROR("Error reading data from NI device: code " + num2str(err) + "\r" + errMsg)
				endtry
				break
			case HARDWARE_ITC_DAC:
				fifoLatest = HW_ITC_ReadFifoPos(device, timeout_default = HARDWARE_ITC_FIFO_ERROR, timeout_tries = THREAD_QUEUE_TRIES)

				if(fifoLatest != s.lastReceivedFifoPos)
					s.ticksLastReceivedFifoPos = ticks
					s.lastReceivedFifoPos      = fifoLatest
				endif

				if(fifoLatest == HARDWARE_ITC_FIFO_ERROR)
					DQ_StopOngoingDAQ(device, DQ_STOP_REASON_FIFO_TIMEOUT, startTPAfterDAQ = 0)

					if(s.threadDeadCount < DAQ_MD_THREAD_DEAD_MAX_RETRIES)
						s.threadDeadCount += 1
						printf "Trying to restart data acquisition to cope with FIFO timeout issues, keep fingers crossed (%d/%d)\r", s.threadDeadCount, DAQ_MD_THREAD_DEAD_MAX_RETRIES
						ControlWindowToFront()

						LOG_AddEntry(PACKAGE_MIES, "begin restart DAQ", stacktrace = 1, keys = {"device", "reason"}, values = {device, "FIFO timeout"})
						DQ_RestartDAQ(device, DAQ_BG_MULTI_DEVICE)
						LOG_AddEntry(PACKAGE_MIES, "end restart DAQ", stacktrace = 1, keys = {"device", "reason"}, values = {device, "FIFO timeout"})
					endif

					continue
				elseif((ticks - s.ticksLastReceivedFifoPos) > HARDWARE_ITC_STUCK_FIFO_TICKS)
					DQ_StopOngoingDAQ(device, DQ_STOP_REASON_STUCK_FIFO, startTPAfterDAQ = 0)

					if(s.threadDeadCount < DAQ_MD_THREAD_DEAD_MAX_RETRIES)
						s.threadDeadCount += 1
						printf "Trying to restart data acquisition to cope with stuck FIFO, keep fingers crossed (%d/%d)\r", s.threadDeadCount, DAQ_MD_THREAD_DEAD_MAX_RETRIES
						ControlWindowToFront()

						LOG_AddEntry(PACKAGE_MIES, "begin restart DAQ", stacktrace = 1, keys = {"device", "reason"}, values = {device, "stuck FIFO"})
						DQ_RestartDAQ(device, DAQ_BG_MULTI_DEVICE)
						LOG_AddEntry(PACKAGE_MIES, "end restart DAQ", stacktrace = 1, keys = {"device", "reason"}, values = {device, "stuck FIFO"})
					endif

					continue
				endif

				// once TFH_FifoLoop is finished the thread is done as well and
				// therefore we get NaN from HW_ITC_ReadFifoPos
				isFinished = IsNaN(fifoLatest)

				// Update ActiveChunk Entry for ITC, not used in DAQ mode
				gotTPChannels = GotTPChannelsOnADCs(device)
				if(gotTPChannels)
					lastTP = trunc(fifoLatest / TPSettingsCalc[%totalLengthPointsDAQ]) - 1
					if(lastTP >= 0 && lastTP != ActiveDeviceList[i][%ActiveChunk])
						ActiveDeviceList[i][%ActiveChunk] = lastTP
					endif
				endif

				break
			default:
				FATAL_ERROR("Invalid hardware mode")
				break
		endswitch

		SCOPE_UpdateOscilloscopeData(device, DATA_ACQUISITION_MODE, deviceID = deviceID, fifoPos = fifoLatest)

		result = AS_HandlePossibleTransition(device, AS_MID_SWEEP)

		if(result == ANALYSIS_FUNC_RET_REPURP_TIME)
			UpdateLeftOverSweepTime(device, fifoLatest)
			isFinished = 1
		elseif(result == ANALYSIS_FUNC_RET_EARLY_STOP)
			isFinished = 1
		endif

		SCOPE_UpdateGraph(device, DATA_ACQUISITION_MODE)

		if(isFinished)
			DQM_RemoveDevice(device)
			DQM_StopDataAcq(device, deviceID)
			// the next device moved into this row
			i -= 1
			continue
		endif

		if(GetKeyState(0) & ESCAPE_KEY)
			Make/FREE/T/N=(DimSize(ActiveDeviceList, ROWS)) devices = HW_GetMainDeviceName(ActiveDeviceList[p][%HardwareType], ActiveDeviceList[p][%DeviceID], flags = HARDWARE_ABORT_ON_ERROR)
			for(device : devices)
				DQ_StopOngoingDAQ(device, DQ_STOP_REASON_ESCAPE_KEY, startTPAfterDAQ = 0)
			endfor

			return 1
		endif
	endfor

	if(DimSize(ActiveDeviceList, ROWS) == 0)
		return 1
	endif

	return 0
End

/// @brief Stop ongoing multi device DAQ
Function DQM_TerminateOngoingDAQHelper(string device)

	variable returnedHardwareType

	NVAR deviceID         = $GetDAQDeviceID(device)
	WAVE ActiveDeviceList = GetDQMActiveDeviceList()

	variable hardwareType = GetHardwareType(device)
	if(hardwareType == HARDWARE_ITC_DAC)
		TFH_StopFIFODaemon(HARDWARE_ITC_DAC, deviceID)
	endif

	try
		HW_StopAcq(hardwareType, deviceID, zeroDAC = 1, flags = HARDWARE_ABORT_ON_ERROR)
	catch
		if(hardwareType == HARDWARE_ITC_DAC)
			print "Stopping data acquisition was not successfull, trying to close and reopen the device"
			LOG_AddEntry(PACKAGE_MIES, "begin closing/opening device", stacktrace = 1, keys = {"device", "reason"}, values = {device, "stopping DAQ failed"})
			HW_CloseDevice(HARDWARE_ITC_DAC, deviceID)
			HW_OpenDevice(device, returnedHardwareType)
			ASSERT(returnedHardwareType == HARDWARE_ITC_DAC, "Error opening the device again")
			LOG_AddEntry(PACKAGE_MIES, "end closing/opening device", stacktrace = 1, keys = {"device", "reason"}, values = {device, "stopping DAQ failed"})
		endif
	endtry

	// remove device passed in from active device lists
	DQM_RemoveDevice(device)

	// determine if device removed was the last device on the list, if yes stop the background function
	if(DimSize(ActiveDeviceList, ROWS) == 0)
		CtrlNamedBackground $TASKNAME_FIFOMONMD, stop
	endif
End

/// @brief Handles function calls for data acquistion
///
/// Handles the calls to the data configurator (DC) functions and BackgroundMD
/// it is required because of the special handling syncronous ITC1600s require
///
/// @param device      device
/// @param initialSetupReq [optional, defaults to true] performs initialization routines
///                        at the very beginning of DAQ, turn off for RA
///
/// @return 0 on success, 1 if aborted
Function DQM_StartDAQMultiDevice(string device, [variable initialSetupReq])

	variable ADCConfig

	ASSERT(WhichListItem(GetRTStackInfo(2), DAQ_ALLOWED_FUNCTIONS) != -1,                          \
	       "Calling this function directly is not supported, please use PGC_SetAndActivateControl.")

	if(ParamIsDefault(initialSetupReq))
		initialSetupReq = 1
	else
		initialSetupReq = !!initialSetupReq
	endif

	try
		if(initialSetupReq)
			DAP_OneTimeCallBeforeDAQ(device, DAQ_BG_MULTI_DEVICE)
		endif

		DC_Configure(device, DATA_ACQUISITION_MODE)
		NVAR maxITI = $GetMaxIntertrialInterval(device)

#ifdef REPLAY_DATA
		if(RD_IsEnabled())
			maxITI = 0.5
		endif
#endif // REPLAY_DATA
	catch
		if(initialSetupReq)
			DAP_OneTimeCallAfterDAQ(device, DQ_STOP_REASON_CONFIG_FAILED, forcedStop = 1)
		endif

		return 1
	endtry

	// configure passed device
	NVAR deviceID = $GetDAQDeviceID(device)
	ADCConfig = ROVar(GetDeviceADCConfig(device))
	HW_PrepareAcq(GetHardwareType(device), deviceID, DATA_ACQUISITION_MODE, flags = HARDWARE_ABORT_ON_ERROR, ADCConfig = ADCConfig)

	DAP_UpdateITIAcrossSets(device, maxITI)
	DQM_BkrdDataAcq(device)

	return 0
End

/// @brief Start the background timer for the inter trial interval (ITI)
///
/// Multi device variant
///
/// @param device device
/// @param runTime    left over time to wait in seconds
/// @param funcList   list of functions to execute at the end of the ITI
Function DQM_StartBackgroundTimer(string device, variable runTime, string funcList)

	ASSERT(!isEmpty(funcList), "Empty funcList does not makse sense")

	variable startTime    = RelativeNowHighPrec()
	variable durationTime = runTime
	variable endTime      = startTime + durationTime

	DQM_MakeOrUpdateTimerParamWave(device, funcList, startTime, durationTime, endTime, 1)
	if(!IsBackgroundTaskRunning(TASKNAME_TIMERMD))
		CtrlNamedBackground $TASKNAME_TIMERMD, start
	endif
End

/// @brief Stop the background timer used for ITI tracking
Function DQM_StopBackgroundTimer(string device)

	WAVE/SDFR=GetActiveDAQDevicesTimerFolder() ActiveDevTimeParam

	DQM_MakeOrUpdateTimerParamWave(device, "", 0, 0, 0, -1)
	variable DevicesWithActiveTimers = DimSize(ActiveDevTimeParam, 0)
	if(DevicesWithActiveTimers == 0) // stops background timer if no more devices are in the parameter waves
		CtrlNamedBackground $TASKNAME_TIMERMD, Stop
	endif
End

/// @brief Background function for tracking ITI
///
/// @ingroup BackgroundFunctions
Function DQM_Timer(STRUCT WMBackgroundStruct &s)

	WAVE/SDFR=GetActiveDAQDevicesTimerFolder() ActiveDevTimeParam
	// column 0 = deviceID; column 1 = Start time; column 2 = run time; column 3 = end time
	WAVE/T/SDFR=GetActiveDAQDevicesTimerFolder() TimerFunctionListWave
	// column 0 = panel title; column 1 = list of functions
	variable i
	string   device
	variable TimeLeft

	for(i = 0; i < DimSize(ActiveDevTimeParam, ROWS); i += 1) // NOLINT
		ActiveDevTimeParam[i][4] = (RelativeNowHighPrec() - ActiveDevTimeParam[i][1])
		timeLeft                 = max(ActiveDevTimeParam[i][2] - ActiveDevTimeParam[i][4], 0)
		device                   = TimerFunctionListWave[i][0]

		SetValDisplay(device, "valdisp_DataAcq_ITICountdown", var = timeLeft)

		if(timeLeft == 0)
			ExecuteListOfFunctions(TimerFunctionListWave[i][1])
			DQM_MakeOrUpdateTimerParamWave(device, "", 0, 0, 0, -1)

			// the next device moved into this row
			i -= 1
			continue
		endif
	endfor

	if(DimSize(ActiveDevTimeParam, ROWS) == 0)
		return 1
	endif

	return 0
End

static Function DQM_StartBckrdFIFOMonitor()

	CtrlNamedBackground $TASKNAME_FIFOMONMD, start
End

static Function DQM_StopDataAcq(string device, variable deviceID)

	variable hardwareType = GetHardwareType(device)
	if(hardwareType == HARDWARE_ITC_DAC)
		TFH_StopFIFODaemon(hardwareType, deviceID)
	endif
	HW_StopAcq(hardwareType, deviceID, prepareForDAQ = 1, zeroDAC = 1, flags = HARDWARE_ABORT_ON_ERROR)

	SWS_SaveAcquiredData(device)
	RA_ContinueOrStop(device, multiDevice = 1)
End

static Function DQM_BkrdDataAcq(string device, [variable triggerMode])

	if(ParamIsDefault(triggerMode))
		triggerMode = HARDWARE_DAC_DEFAULT_TRIGGER
	endif

	NVAR deviceID = $GetDAQDeviceID(device)

	if(triggerMode == HARDWARE_DAC_DEFAULT_TRIGGER && DAG_GetNumericalValue(device, "Check_DataAcq1_RepeatAcq"))
		DQ_StartDAQDeviceTimer(device)
	endif

	variable hardwareType = GetHardwareType(device)
	HW_StartAcq(hardwareType, deviceID, triggerMode = triggerMode, flags = HARDWARE_ABORT_ON_ERROR)
	AS_HandlePossibleTransition(device, AS_MID_SWEEP)

	if(hardwareType == HARDWARE_ITC_DAC)
		TFH_StartFIFOStopDaemon(hardwareType, deviceID)
	endif

	DQM_AddDevice(device)

	if(!IsBackgroundTaskRunning(TASKNAME_FIFOMONMD))
		DQM_StartBckrdFIFOMonitor()
	endif
End

/// @brief Removes a device from the ActiveDeviceList
///
/// @param device panel title
static Function DQM_RemoveDevice(string device)

	variable row

	WAVE ActiveDeviceList = GetDQMActiveDeviceList()

	row = DQM_GetActiveDeviceRow(device)
	DeleteWavePoint(ActiveDeviceList, ROWS, index = row)
End

/// @brief Return the row of the device in `ActiveDeviceList`, or NaN if it is not registered
///
/// Device IDs are only unique per hardware type, so both have to match.
static Function DQM_GetActiveDeviceRow(string device)

	variable hardwareType, row

	WAVE ActiveDeviceList = GetDQMActiveDeviceList()
	NVAR deviceID         = $GetDAQDeviceID(device)

	WAVE/Z indizes = FindIndizes(ActiveDeviceList, colLabel = "DeviceID", var = deviceID)
	if(!WaveExists(indizes))
		return NaN
	endif

	hardwareType = GetHardwareType(device)
	for(row : indizes)
		if(ActiveDeviceList[row][%HardwareType] == hardwareType)
			return row
		endif
	endfor

	return NaN
End

/// @brief Adds a device to the ActiveDeviceList
///
/// @param device panel title
static Function DQM_AddDevice(string device)

	variable numberOfRows

	NVAR ADChannelToMonitor = $GetADChannelToMonitor(device)
	NVAR deviceID           = $GetDAQDeviceID(device)
	WAVE ActiveDeviceList   = GetDQMActiveDeviceList()

	numberOfRows = DimSize(ActiveDeviceList, ROWS)
	Redimension/N=(numberOfRows + 1, 4) ActiveDeviceList

	ActiveDeviceList[numberOfRows][%DeviceID]           = deviceID
	ActiveDeviceList[numberOfRows][%ADChannelToMonitor] = ADChannelToMonitor
	ActiveDeviceList[numberOfRows][%HardwareType]       = GetHardwareType(device)
	ActiveDeviceList[numberOfRows][%ActiveChunk]        = NaN
End

static Function DQM_MakeOrUpdateTimerParamWave(string device, string listOfFunctions, variable startTime, variable RunTime, variable EndTime, variable addOrRemoveDevice)

	variable rowToRemove = NaN
	variable numberOfRows

	NVAR  deviceID = $GetDAQDeviceID(device)
	DFREF dfr      = GetActiveDAQDevicesTimerFolder()

	WAVE/Z/SDFR=dfr ActiveDevTimeParam
	if(addOrRemoveDevice == 1) // add a DAQ device
		if(!WaveExists(ActiveDevTimeParam))
			Make/N=(1, 5) dfr:ActiveDevTimeParam/WAVE=ActiveDevTimeParam
			ActiveDevTimeParam[0][0] = deviceID
			ActiveDevTimeParam[0][1] = startTime
			ActiveDevTimeParam[0][2] = RunTime
			ActiveDevTimeParam[0][3] = EndTime
			//ActiveDevTimeParam[0][4] = Elapsed time - calculated by background timer
		else
			numberOfRows = DimSize(ActiveDevTimeParam, ROWS)
			Redimension/N=(numberOfRows + 1, 5) ActiveDevTimeParam
			ActiveDevTimeParam[numberOfRows][0] = deviceID
			ActiveDevTimeParam[numberOfRows][1] = startTime
			ActiveDevTimeParam[numberOfRows][2] = RunTime
			ActiveDevTimeParam[numberOfRows][3] = EndTime
			//ActiveDevTimeParam[0][4] = Elapsed time - calculated by background timer
		endif
	elseif(addOrRemoveDevice == -1) // remove a DAQ device
		// ActiveDevTimeParam has no hardware type, and device IDs are only
		// unique per hardware type
		WAVE/Z/T/SDFR=dfr deviceNameList = TimerFunctionListWave
		ASSERT(WaveExists(deviceNameList), "Missing wave TimerFunctionListWave")
		WAVE/Z indizes = FindIndizes(deviceNameList, col = 0, str = device)
		ASSERT(WaveExists(indizes), "Trying to remove a non existing device")
		rowToRemove = indizes[0]
		DeletePoints/M=(ROWS) rowToRemove, 1, ActiveDevTimeParam
	else
		FATAL_ERROR("Invalid addOrRemoveDevice value")
	endif

	DQM_MakeOrUpdtDevTimerTxtWv(device, ListOfFunctions, rowToRemove, addOrRemoveDevice)

	WAVE/Z/SDFR=dfr ActiveDevTimeParam, TimerFunctionListWave
	ASSERT(WaveExists(ActiveDevTimeParam), "Missing wave ActiveDevTimeParam")
	ASSERT(WaveExists(TimerFunctionListWave), "Missing wave TimerFunctionListWave")
	ASSERT(DimSize(TimerFunctionListWave, ROWS) == DimSize(ActiveDevTimeParam, ROWS), "Number of rows in ActiveDevTimeParam and TimerFunctionListWave must be equal")
End

static Function DQM_MakeOrUpdtDevTimerTxtWv(string device, string listOfFunctions, variable rowToRemove, variable addOrRemoveDevice)

	variable numberOfRows

	DFREF dfr = GetActiveDAQDevicesTimerFolder()
	WAVE/Z/T/SDFR=dfr TimerFunctionListWave

	if(addOrRemoveDevice == 1) // Add a device
		if(!WaveExists(TimerFunctionListWave))
			Make/T/N=(1, 2) dfr:TimerFunctionListWave/WAVE=TimerFunctionListWave
			TimerFunctionListWave[0][0] = device
			TimerFunctionListWave[0][1] = listOfFunctions
		else
			numberOfRows = DimSize(TimerFunctionListWave, ROWS)
			Redimension/N=(numberOfRows + 1, 2) TimerFunctionListWave
			TimerFunctionListWave[numberOfRows][0] = device
			TimerFunctionListWave[numberOfRows][1] = listOfFunctions
		endif
	elseif(addOrRemoveDevice == -1) // remove a device
		ASSERT(rowToRemove >= 0 && rowToRemove < DimSize(TimerFunctionListWave, ROWS), "Trying to remove a non existing index")
		DeletePoints/M=(ROWS) rowToRemove, 1, TimerFunctionListWave
	else
		FATAL_ERROR("Invalid addOrRemoveDevice value")
	endif
End
