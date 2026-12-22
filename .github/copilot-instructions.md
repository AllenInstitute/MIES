# Copilot Instructions for MIES

## Project Overview

MIES (Multichannel Igor Electrophysiology Suite) is a sweep-based data acquisition software package for intracellular electrophysiology (patch clamp). It runs on Igor Pro 9 (nightly) or later and supports Windows 11 64-bit for data acquisition and Windows/macOS for analysis.

## Repository Structure

- `Packages/MIES/` - Main Igor Pro procedure files (.ipf) containing the core MIES functionality
- `Packages/tests/` - Test files organized by category (Basic, HardwareBasic, HardwareAnalysisFunctions, etc.)
- `Packages/IPNWB/` - NWB (Neurodata Without Borders) support
- `Packages/ITCXOP2/` - ITC hardware XOP support
- `Packages/doc/` - Documentation source files
- `tools/` - Build, test, and utility scripts
- `HelpFiles/`, `HelpFiles-IP9/`, `HelpFiles-IP10/` - Igor Pro help files for different versions

## Coding Conventions for Igor Pro (.ipf files)

### File Header

Every IPF file must start with:

```igor
#pragma TextEncoding     = "UTF-8"
#pragma rtGlobals        = 3 // Use modern global access method and strict wave access.
#pragma rtFunctionErrors = 1
```

For files used in automated testing, also include:

```igor
#ifdef AUTOMATED_TESTING
#pragma ModuleName = MIES_MODULENAME
#endif // AUTOMATED_TESTING
```

### Documentation

- Use Doxygen-style documentation with `///` comments
- Document files with `/// @file FILENAME.ipf` followed by `/// @brief Description`
- Document functions with `/// @brief` and `/// @param` tags
- Use `///@{` and `///@}` to group related constants or functions

### Naming Conventions

- Constants: `UPPER_SNAKE_CASE` (e.g., `NUM_HEADSTAGES`, `DA_EPHYS_PANEL_VERSION`)
- String constants: `StrConstant NAME = "value"` with `UPPER_SNAKE_CASE`
- Functions: `PascalCase` with prefixes indicating the module (e.g., `SF_` for SweepFormula, `PSQ_` for PatchSeq)
- Variables: `camelCase`
- Structures: `PascalCase`

### Code Style

- Use tabs for indentation (tab width: 4 spaces)
- Use UTF-8 encoding
- Unix-style line endings (LF)
- Trim trailing whitespace
- Insert final newline
- The code style must follow the Igor Pro Coding Conventions defined in https://github.com/byte-physics/igor-pro-coding-conventions and specifically from https://github.com/byte-physics/igor-pro-coding-conventions/blob/main/coding_conventions.rst and https://github.com/byte-physics/igor-pro-coding-conventions/blob/main/coding_bestpractices.rst
- Global constants must be defined in MIES_Constants.ipf
- Global structures must be defined in MIES_Structures.ipf
- Functions that are called from the same procedure file only must be static.
- Extend an existing utility function, with tests for the new behaviour, instead of adding a
  module-local helper for the same task, e.g. the `regExp` option of `RemoveTextWaveEntry1D()`
  instead of an own regular expression removal in the overlay sweeps code

### Structure Patterns

When functions modify structures, pass them by reference:

```igor
Function InitMyStruct(STRUCT MyStruct &s)
    s.field = value
End
```

### Wave Handling

- Use `WAVE/Z` for optional waves that may not exist
- Use `MakeWaveFree()` to convert persistent waves to free waves
- Always validate wave references before use
- Create numeric waves in double precision, e.g. `Make/FREE/D wv = {1, 2}` or `Make/D/N=(5) wv`. Without
  `/D` (or another type flag) `Make` creates single precision waves, which silently lose precision for
  values like timestamps, amplifier gains or large integers

### Error Handling

- Use `ASSERT()` for internal consistency checks
- Use `ASSERT_TS()` for internal consistency checks in threadsafe functions
- Use `FATAL_ERROR()` for code paths that unconditionally create an error
- Use `SFH_ASSERT()` in SweepFormula operations for user-facing errors
- Use `SFH_FATAL_ERROR(message, [jsonId])` instead of `SFH_ASSERT(0, message)` for SweepFormula
  code paths that unconditionally abort -- the dedicated name makes "this always aborts" explicit
  at the call site
- Use `DEBUGPRINT()` for debug output (only active when `DEBUGGING_ENABLED` is defined)
- Messages printed from code which runs repeatedly, e.g. on every sweep plot update, are only
  printed once per session via `AlreadyCalledOnce()` with a `CO_*` constant from
  `MIES_Constants.ipf`, so that they don't flood the history

### Return Values

- Functions returning a variable return `NaN` by default when no `return` statement is reached
- If a function has no defined return values and no caller evaluates its result, early returns use
  `return NaN` (the same as the default) and the regular path needs no `return` statement. Do not
  invent return values like `return 0` or `return 1` for such functions, and do not check them in tests;
  test the effect of the function instead
- If a function defines specific return values which callers evaluate, e.g. `0`/`1` for false/true or
  `0`/`NaN` for success/error, all return paths must return one of the defined values and the values
  are documented with `@returns`

### Analysis Function Versions

- Raise the version constant of an analysis function (e.g. `PSQ_DA_SCALE_VERSION` in
  `MIES_Constants.ipf`) in the same PR when a change alters its behaviour or results, as the
  version stored in the labnotebook tells which behaviour produced the data. Changes without effect
  on the results, like documentation or refactorings, don't raise it
- If another PR raised the same version in the meantime, raise it again when rebasing, as both
  changes alter the behaviour

### Constants

- Constants must be `static` whenever not needed cross-file, and declared at the top of the
  procedure file in a dedicated block, not inline near their first use
- Non-static/global constants belong only in `MIES_Constants.ipf` -- a new global constant
  introduced elsewhere is a convention violation, with one existing exception:
  `MIES_ConversionConstants.ipf` (decimal-multiplier constants such as `ONE_TO_MILLI`,
  generated by `GenerateMultiplierConstants()`) is its own dedicated, non-static global
  constants file by established convention -- do not flag additions there

### Entry Guard: `PerformSubsystemEntry()`

Public (non-`static`) functions in MIES generally start with `PerformSubsystemEntry()`
(defined in `MIES_Utilities_ProgramFlow.ipf`) as their first executable statement.
`PerformSubsystemEntry()` itself is **not** `threadsafe` -- it has its own inline
`GetAndClearRTError()`/`BUG()` logic. The `threadsafe` equivalent, for `threadsafe`
functions, is the separate `PerformSubsystemEntry_TS()`, which does wrap
`AssertOnAndClearRTError()`/`BUG_TS()`. Use `PerformSubsystemEntry_TS()` -- not
`PerformSubsystemEntry()` -- as the entry guard for `threadsafe` public functions:

- Insert it as the literal first executable statement after only plain `variable`/`string`/
  `STRUCT` declarations with non-function-call initializers (or as the very first line if there
  are none)
- Split a declaration whose initializer is a scalar/string function call into a bare declaration
  plus a separate assignment placed after the guard; literal initializers don't need splitting
- `WAVE`/`DFREF`/`NVAR` declarations with function-call initializers are never split -- insert the
  guard immediately before such a line instead
- Do not add it to: `static` functions; pure public-to-public pass-throughs (the callee gets its
  own guard, though a pass-through to a `static` callee still needs it since it is the sole public
  entry point); empty prototype/`FUNCREF`-template functions; GUI control-event callbacks;
  `PopupMenu value=#` functions; `CtrlNamedBackground proc=` callbacks; `SetWindow
  hook(...)=`/`tooltipHook(...)=` functions; functions invoked only via `Menu`/`TablePopup`/
  `userdata(Items)=` popup-extension buttons (these start from interpreted Igor Pro mode, not a
  normal function-call chain)
- Do not add it to the public functions of the utility files (`MIES_Utilities_*.ipf`,
  `MIES_MiesUtilities_*.ipf`, `MIES_GlobalStringAndVariableAccess.ipf`), including replacements of
  XOP functions: the guard is meant for calls between MIES modules, and utilities are called from
  within them. The only guarded function there is the asynchronous readout callback
  `UploadJSONPayloadAsyncReadout`, which the async framework calls

### Conditional Compilation Branches (`#if exists(...) / #else`)

When a function is split into two independently-compiled real implementations behind
`#if exists(...) #define X_PRESENT #else ... #endif` (e.g. `AMPLIFIER_XOPS_PRESENT` in
`MIES_AmplifierInteraction.ipf`), both branches are real public functions with the same name and
must receive equal treatment (entry guards, doc comments, etc.) in any repo-wide rollout of a new
convention -- it is easy to update only the branch currently compiled in your own environment and
miss the other one.

### Scratch Code

`Packages/MIES/MIES_ClaudeScrapCode.ipf` (`#include`d from `Packages/MIES_Include.ipf`) is a
permanently-uncommitted scratch procedure file for throwaway helper/test code written during
interactive AI-assisted sessions. Neither the file's contents nor its `#include` line are ever
meant to be committed. Check and clean it up when switching branches -- scratch code calling
`static`/module-qualified functions from one branch's task may fail to compile, or silently do
something meaningless, on a different branch's code.

## Common Pitfalls

- `GetNotebookText(win, mode=N)`'s `mode` parameter is not interchangeable across call sites -- a
  mode value copied from an unrelated call site can silently return an empty string for real
  content. Check the specific mode the real code path you're touching actually uses (e.g.
  `SF_GetCode` uses `mode=2` for the SweepFormula notebook) rather than assuming a mode number
  transfers.
- `SF_SetFormula(win, formula)` (non-static, `MIES_SweepFormula.ipf`) is the documented public API
  for setting the SweepFormula notebook's contents (wraps `ReplaceNotebookText`) -- use it instead
  of manipulating the notebook directly; pass `""` to clear.
- `PGC_SetAndActivateControl` (`MIES_ProgrammaticGUIControl.ipf`) cannot drive row *selection* on a
  "mode=9" (treeview/checkbox-style) `ListBox` -- neither the PGC call nor a raw `ListBox
  ..., selRow=row` changes selection bits for this style. Selection must be set directly by
  writing the `LISTBOX_SELECT_OR_SHIFT_SELECTION` bit into the control's `selWave` (the mechanism
  the existing `ListBoxSelectAll`/Ctrl+A handler already uses). Not every GUI interaction has a
  PGC equivalent.
- Never end a `//` comment with a semicolon, regardless of indentation.
  `tools/check-code.sh`'s trailing-semicolon regex has a blind spot on indented comment lines
  (leading whitespace can be consumed by its backtracking match), so an indented `// comment;`
  can slip through locally but still trip the same check elsewhere (e.g. the pre-push hook) --
  treat the rule as absolute rather than relying on the local check catching every case.
- A hardware hook function referenced only by name string (e.g.
  `sprintf endFunc, "P_NI_StopDAQ(...)"` for a DAQmx `EOSH=` callback) is not caught by the
  compiler if that function is later made `static` or renamed -- this is a real runtime-only risk
  worth calling out explicitly during refactors rather than assuming the compiler would catch it.
- A duplicate function name across two independently-included copies of the same file is a real,
  specific compile error (`error: the name "X" already exists as a function`) -- relevant if a
  procedure file could ever be reachable both by direct load and via `#include` at the same time.
- `tools/check-code.sh` searches with `git grep`, which skips untracked files. A new file then
  passes the local run but fails the pre-push hook or CI; stage new files (`git add` or
  `git add -N`) before running it.
- `tools/check-code.sh` flags literal decimal multipliers like `* 100` or `/ 1000`, also in test
  data. Use the `ONE_TO_*` constants of `MIES_ConversionConstants.ipf` for unit conversions, and
  other factors like `50` for test data.
- A running Igor Pro keeps the XOPs in `XOPs-64bit` locked. Switching to a branch with a different
  XOP version then fails partially and leaves the old XOP in the working tree, and a following
  rebase aborts after stashing the local changes. Close Igor Pro before switching between branches
  with different XOPs.

## Build and Test

### Pre-commit Hooks

The repository uses pre-commit hooks configured in `.pre-commit-config.yaml`:

- Run `./tools/run-ipt.sh lint -i --noreturn-func='FATAL_ERROR|SFH_FATAL_ERROR|FAIL'` for IPF formatting
- Custom code checks via `./tools/check-code.sh`

### Igor Programming Tool (`ipt`)

`tools/ipt`/`tools/ipt.exe` (invoke via `tools/run-ipt.sh`) parses real Igor Pro source into a
genuine AST/symbol table without needing a live Igor Pro instance. Reach for it proactively in any
Igor Pro code task, not only when explicitly asked for a parse/AST -- use it as a standing habit
alongside direct reading of the source, not as a replacement for it:

- `ipt check [--print-ast] <files>` -- confirm a file/edit actually parses, or get an authoritative
  AST (node types, precise line:column spans).
- `ipt lint <files>` -- catches known bug/style patterns (e.g.
  `BugproneReservedKeywordsAsIdentifier`, which flags a variable named after a reserved
  **keyword/type** like `variable wave`, but does **not** flag one named after a built-in
  **function** like `variable abs`/`string log` -- it has no symbol-resolution semantics for that
  case, so built-in-function-name shadowing still needs manual review).
- `ipt rename --print-symbol-table <files>` (with a full `-f`/`-l`/`-c`/`-n` target to avoid a
  known no-target crash) -- a genuine cross-referenced symbol table (every
  declaration/read/write/definition point with exact spans, function signatures); also usable for
  the rename itself.
- `ipt format` -- run this after every manual edit to a `.ipf` file, every time, not just when
  restructuring -- it reformats the whole file consistently (aligned `=` across consecutive
  assignment/declaration lines, a blank line separating local declarations from the first
  statement), matching this repo's canonical formatting.
- A clean `ipt check`/`ipt lint` pass only confirms syntax/style -- it does **not** confirm test
  assertions or logic are correct (e.g. a dimension-mismatched `Make/FREE` between two waves being
  compared can parse/lint cleanly and still fail at runtime). Always run new/changed tests live
  against Igor Pro, never rely on `ipt` alone as a substitute for that.
- `ipt` only knows about files explicitly passed via `files`/`-f` -- it does not resolve
  `#include`s itself, so pass every file actually relevant to the question at hand.

### Running Tests

Tests are run via Igor Pro experiments (.pxp files):

```bash
tools/autorun-test.sh -p Packages/tests/Basic/Basic.pxp -v IP_9_64
```

Test categories:

- `Basic` - Core functionality tests (no hardware required)
- `PAPlot` - Pulse averaging plot tests
- `HistoricData` - Historic data compatibility tests
- `HardwareBasic` - Hardware-dependent basic tests
- `HardwareAnalysisFunctions` - Hardware-dependent analysis function tests
- `Compilation` - Compilation verification tests

### Writing Tests

- The test framework used for MIES is [IgorTest](https://github.com/byte-physics/igortest) with documentation in the [IgorTest reference docs](../.claude/skills/igortest/) files.
- Procedures containing tests are located in Packages/tests with sub folders for specific test categories
- Tests must be part of one of the test categories
- Test case functions must be declared static
- Test cases must not have any wave leaks
- Test cases must not leave any new permanent objects in their data folder hierarchy
- If the same test is applied for different input data then a single test case has to be created and the input data provided through a data generator function
- Data generator functions must be in Packages/tests/UTF_DataGenerators.ipf and declared as static
- Test cases for specific hardware select it with a data generator like `DataGenerators#GetITCDevices`,
  which returns no devices for the other hardware types, instead of enclosing the test case in
  `#ifdef TESTS_WITH_*_HARDWARE`. So all hardware types have the same number of test cases, and some
  of them are just skipped
- Special cases for tests in production code, e.g. reading the override results with
  `TestOverrideActive()`/`GetOverrideResults()`, must be enclosed in `#ifdef AUTOMATED_TESTING` ...
  `#endif // AUTOMATED_TESTING`, which makes it much less likely that test code interferes with
  production code
- Any new utility function that is created for a generic task in either MIES_Utilities*.ipf or MIES_MiesUtilities*.ipf must have its own test cases
- Test cases may call static MIES functions by prefixing the ModuleName defined in the MIES procedure files when AUTOMATED_TESTING is defined
- Check for an empty string with `CHECK_EMPTY_STR(str)` instead of `CHECK_EQUAL_STR(str, "")`.
  `CHECK_EMPTY_STR` takes the string by reference, so the result of a function call goes into a
  local string variable first
- Tests must only rely on documented behaviour of XOPs. E.g. detecting leaked JSON documents via
  the IDs between two newly created documents assumes increasing, never reused IDs, which the JSON
  XOP does not document and a future version could change. If a fix like a JSON leak can't be
  tested with documented behaviour, test only its observable effect or add no test
- Write the settings of `ACD_InitDAQSettingsFromString()` either as one string literal or with one
  part per line and line continuation (`+ \`), not as several literals joined with ` + ` on a
  single line
- A new test procedure file must be included in the `UTF_*_Includes.ipf` of its test category and
  added to the test suite list of its category in `GetDefaultTestSuitesForExperiment()`
  (`Packages/tests/UTF_HelperFunctions.ipf`), otherwise CI doesn't run it
- Run a single test case via `RunWithOpts(testcase="TestName", testsuite="UTF_SomeFile.ipf")`
  (MIES's own wrapper, in `Packages/tests/UTF_HelperFunctions.ipf`, around IgorTest's `RunTest`) --
  never call the (`static`, module-scoped) test function directly. A direct call bypasses the
  framework's fixture setup/teardown (e.g. leftover windows from earlier manual work can cause
  spurious failures that `RunWithOpts` avoids via its normal per-test cleanup)
- `testsuite` defaults to `GetDefaultTestSuitesForExperiment()` if omitted; `testcase` defaults to
  every test case in the suite. `enableRegExp=1` matches both `testsuite`/`testcase` as anchored,
  case-insensitive regexes, but then `testsuite` must include the `.ipf` extension
- A test that deliberately triggers an internal `ASSERT`/prints `"!!! Assertion FAILED !!!"`
  inside its own `try`/`catch` (to verify a function correctly rejects bad input) is expected
  console output, not a real failure -- it will not appear in the suite's final failure list
- `TestEndCommon()` (`Packages/tests/UTF_HelperFunctions.ipf`) must never call the ZeroMQ XOP's
  raw `zeromq_stop()` unconditionally -- that operation tears down *every* ZeroMQ socket in the
  whole Igor Pro instance (not just test-related ones), which can kill an unrelated, live ZeroMQ
  connection (e.g. an interactive AI-assisted bridge session) process-wide. Any such cleanup call
  must be gated (e.g. behind `#ifndef IGOR_PRO_BRIDGE`) so it still runs in CI but can be excluded
  when something else in the same process depends on ZeroMQ staying up

### Building Documentation

```bash
tools/build-documentation.sh
```

### Creating Installer

```bash
tools/create-installer.sh unelevated
```

## Commits

- Refactorings or additions which a fix or its test needs, e.g. a new optional parameter, go into
  their own preceding commit with "No functional change." in the message, followed by the commit
  with the fix

## CI/CD Workflows

The repository uses GitHub Actions with these main workflows:

- [PR validation](workflows/build-pr.yml) (compilation, tests, documentation)
- [Release builds](workflows/build-release.yml) -  (deploys documentation, installer, reports)
- [Test Workflow](workflows/test-igor-workflow.yml) - Reusable test workflow for Igor Pro

CI runs tests on multiple Igor Pro versions (9 and 10) and hardware configurations (ITC18, ITC1600, NI).

## Key Modules

- **SweepFormula** (`MIES_SweepFormula*.ipf`) - Scripting language for data evaluation
- **AnalysisFunctions** (`MIES_AnalysisFunctions*.ipf`) - Automated analysis during acquisition
- **Configuration** (`MIES_Configuration.ipf`) - JSON-based configuration management
- **Cache** (`MIES_Cache.ipf`) - Wave caching with hashmap-based key storage
- **Labnotebook** (`MIES_Labnotebook.ipf`) - Experiment metadata storage
- **AnalysisBrowser** (`MIES_AnalysisBrowser*.ipf`) - GUI that allows loading of saved sweep and stimset data from *.pxp and *.nwb files
- **DAEphys** (`MIES_DAEphys*.ipf`) - GUI to setup and control data acquisition
- **DataBrowser** (`MIES_DataBrowser*.ipf`) - GUI to display and analyze data from current acquisition
- **Epochs** (`MIES_Epochs.ipf`) - Logic to create and read epoch information for sweep data
- **WaveBuilder** (`MIES_WaveBuilder*.ipf`) - GUI that allows the creation of user-defined stimsets

## Igor Pro

The language, commands and the environment within Igor Pro is described at https://docs.wavemetrics.com/

Some aspects of the Igor Pro programming language are different to other common programming languages:
- variables, strings, wave references, datafolder references, function references, constants, structure names and dimension labels are case-insensitive
- Object references can be redefined within the same function with a different name. If the object is a WAVE and the wave type (e.g. /T) is explicitly set at the first declaration then all following redeclarations must have the same type.

```igorpro
Function test()
    WAVE wv = WaveGetterFunctionOne()
    WAVE wv = WaveGetterFunctionTwo()
    WAVE/T wvt = WaveGetterFunctionThree()
    WAVE/T wvt = WaveGetterFunctionFour()
End
```

- Functions defined in Igor Pro procedure code can use also Multiple-Return-Syntax (MRS) that is documented at https://docs.wavemetrics.com/igorpro/programming/programming#multiple-return-syntax
- Igor Pro initializes variables in functions with zero
- Igor Pro initializes strings in function with null-strings
- Igor Pro initializes new numeric waves with zero when created
- Igor Pro initializes new text waves with empty strings
- Igor Pro initializes new wave-reference waves with null references
- Igor Pro initializes new data-folder-reference waves with null references
- Documentation for JSONXOP_* operations are at https://docs.byte-physics.de/json-xop/
- Documentation for TUFXOP_* operations are at https://docs.byte-physics.de/tuf-xop/
- Always use inline syntax in Function declaration
- At the end of a Function with multiple return syntax always put a `return [...]` statement.

- include all instructions for [Igor Pro 10](../.claude/skills/igor-10/SKILL.md)
- include all instructions for [Igor Pro commands](../.claude/skills/igor-commands/SKILL.md)
- include all instructions for [Igor Pro - Python interface](../.claude/skills/igor-python/SKILL.md)
- include all instructions for [Igor Pro Wave and Datafolder reference handling](../.claude/skills/igor-wave-dfref/SKILL.md)
- include all instructions for [Documentation](../.claude/skills/docu/SKILL.md)

## Important Notes

- The codebase maintains backward compatibility with all earlier MIES versions
- ZeroMQ is used for inter-process communication (use `ZEROMQ_PROT_AND_NETWORK` for TCP endpoints)
- NWBv2 format is used for data export
- Hardware support includes ITC (16/18/1600) and National Instruments DACs
