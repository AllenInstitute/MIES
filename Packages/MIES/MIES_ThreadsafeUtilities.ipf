#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1

#ifdef AUTOMATED_TESTING
#pragma ModuleName = MIES_TS
#endif // AUTOMATED_TESTING

static Constant TS_GET_REPEAT_TIMEOUT_IN_MS = 1
static Constant TS_ERROR_INVALID_TGID       = 980 // Invalid Thread Group ID or index.
static Constant TS_STOP_TIMEOUT_IN_MS       = 2000

/// @file MIES_ThreadsafeUtilities.ipf
/// @brief __TS__ Helper functions for threadsafe code and main/worker function interactions.

/// @brief Return the newest variable named `varName` from the thread queue
///
/// Return `NaN` if the thread is not running anymore.
///
/// Throws away anything else in the datafolder from the thread queue.
Function TS_GetNewestFromThreadQueue(variable tgID, string varName, [variable timeout_default, variable timeout_tries])

	variable var, err, i, timeout, readValidVar

	ASSERT_TS(!isEmpty(varName), "varName must not be empty")

	if(IsNaN(tgID))
		return NaN
	endif

	if(ParamIsDefault(timeout_default))
		timeout_default = NaN
	endif

	if(ParamIsDefault(timeout_tries))
		timeout_tries = Inf
	else
		ASSERT(IsInteger(timeout_tries) && timeout_tries > 0, "Invalid timeout_tries")
	endif

	for(i = 0; i < timeout_tries; i += 1)
		AssertOnAndClearRTError()
		DFREF dfr = ThreadGroupGetDFR(tgID, timeout); err = GetRTError(1)

		if(err)
			ASSERT(err == TS_ERROR_INVALID_TGID, "Unexpected error value of " + num2str(err))
			return NaN
		endif

		if(!DataFolderRefStatus(dfr))
			if(readValidVar)
				return var
			elseif(TS_ThreadGroupFinished(tgID))
				return NaN
			else
				timeout = TS_GET_REPEAT_TIMEOUT_IN_MS
				continue
			endif
		else
			timeout = 0
		endif

		NVAR/Z/SDFR=dfr var_thread = $varName

		ASSERT_TS(NVAR_Exists(var_thread), "Expected variable from thread does not exist: " + varName)

		// overwrite old values
		var          = var_thread
		readValidVar = 1
	endfor

	if(readValidVar)
		return var
	endif

	return timeout_default
End

/// @brief Return the newest variables from the thread queue
///
/// The function returns if it received at least one variable from the thread queue.
/// Return an invalid wave reference if the thread is not running anymore.
///
/// Throws away anything else in the datafolder from the thread queue.
Function/WAVE TS_GetNewestFromThreadQueueMult(variable tgID, WAVE/T varNames, [variable timeout_default, variable timeout_tries])

	variable numEntries, i, j, oneValidEntry, err, timeout
	string varName

	ASSERT_TS(GetWaveDimensionality(varNames) == ROWS, "Expected a 1D wave")
	ASSERT_TS(IsTextWave(varNames), "Expected a text wave")

	if(IsNaN(tgID))
		return $""
	endif

	if(ParamIsDefault(timeout_default))
		timeout_default = NaN
	endif

	if(ParamIsDefault(timeout_tries))
		timeout_tries = Inf
	else
		ASSERT(IsInf(timeout_tries) || (IsInteger(timeout_tries) && timeout_tries > 0), "Invalid timeout_tries")
	endif

	numEntries = DimSize(varNames, ROWS)
	Make/D/N=(numEntries)/FREE result = NaN

	for(i = 0; i < numEntries; i += 1)
		varName = varNames[i]
		ASSERT_TS(!isEmpty(varName), "varName must not be empty")
		SetDimLabel Rows, i, $varName, result
	endfor

	for(i = 0; i < timeout_tries; i += 1)
		AssertOnAndClearRTError()
		DFREF dfr = ThreadGroupGetDFR(tgID, timeout); err = GetRTError(1)

		if(err)
			ASSERT(err == TS_ERROR_INVALID_TGID, "Unexpected error value of " + num2str(err))
			return $""
		endif

		if(!DataFolderRefStatus(dfr))
			if(TS_ThreadGroupFinished(tgID))
				return $""
			elseif(!oneValidEntry)
				timeout = TS_GET_REPEAT_TIMEOUT_IN_MS
				continue
			endif

			return result
		endif

		timeout = 0

		for(j = 0; j < numEntries; j += 1)
			NVAR/Z/SDFR=dfr var = $GetDimLabel(result, ROWS, j)

			if(NVAR_Exists(var))
				oneValidEntry = 1
				result[j]     = var
			endif
		endfor
	endfor

	if(!oneValidEntry)
		result[] = timeout_default
	endif

	return result
End

/// @brief Return the variable named `varName` from the thread queue or `NaN`
///        if there is none.
///
/// Throws away anything else in the datafolder from the thread queue.
threadsafe Function TS_ThreadGroupGetVariable(variable tgID, string varName)

	variable err

	ASSERT_TS(!isEmpty(varName), "varName must not be empty")

	DFREF dfr = ThreadGroupGetDFR(tgID, 0); err = GetRTError(1)

	if(err)
		ASSERT_TS(err == TS_ERROR_INVALID_TGID, "Unexpected error value of " + num2str(err))
		return NaN
	endif

	if(!DataFolderExistsDFR(dfr))
		return NaN
	endif

	NVAR/Z/SDFR=dfr var = $varName

	if(!NVAR_Exists(var)) // we got something different
		return NaN
	endif

	return var
End

/// @brief Push a single variable named `varName` with value `varValue` to the
/// thread queue
threadsafe Function TS_ThreadGroupPutVariable(variable tgID, string varName, variable varValue)

	DFREF dfrSave = GetDataFolderDFR()
	SetDataFolder NewFreeDataFolder()
	variable/G $varName = varValue

	ThreadGroupPutDF tgID, :

	SetDataFolder dfrSave
End

/// @brief Push a datafolder to the thread queue
///
/// Works on a duplicate of the input DF to remove all references.
/// dfr can be a free DF
threadsafe Function TS_ThreadGroupPutDFR(variable tgID, DFREF dfr)

	string dfrName, errMsg, msg
	variable err

	ASSERT_TS(DataFolderExistsDFR(dfr), "dfr does not exist")

	DFREF dfrSave = GetDataFolderDFR()

	SetDataFolder NewFreeDataFolder()

	AssertOnAndClearRTError()
	try
		DuplicateDataFolder dfr, :; AbortOnRTE
	catch
		SetDatafolder dfrSave

		errMsg = GetRTErrMessage()
		err    = ClearRTError()
		sprintf msg, "Could not duplicate data folder due to error %s (%d)", errMsg, err
		FATAL_ERROR(msg)
	endtry

	dfrName = GetIndexedObjName(":", COUNTOBJECTS_DATAFOLDER, 0)

	ThreadGroupPutDF tgID, $dfrName

	SetDatafolder dfrSave
End

/// @brief Returns 1 if all worker threads have finished
Function TS_ThreadGroupFinished(variable tgID)

	variable err, ret

	AssertOnAndClearRTError()
	ret = !ThreadGroupWait(tgID, 0); err = GetRTError(1)

	return ret
End

/// @brief Stop the given thread group
///
/// Assumes that the running worker functions finish on getting the `abort`
/// variable sent. Worker functions which don't finish within #TS_STOP_TIMEOUT_IN_MS
/// are aborted, which is reported as bug.
Function TS_StopThreadGroup(variable tgID)

	if(!IsFinite(tgID) || TS_ThreadGroupFinished(tgID))
		// nothing to do
		return NaN
	endif

	TS_ThreadGroupPutVariable(tgID, "abort", 1)

	if(ThreadGroupWait(tgID, TS_STOP_TIMEOUT_IN_MS))
		BUG("The thread group " + num2istr(tgID) + " did not finish in time and is aborted.")
	endif

	if(ThreadGroupRelease(tgID) == -2)
		BUG("The thread group " + num2istr(tgID) + " had to be killed.")
	endif
End
