rem %1 - $(SolutionDir)
rem %2 - $(Configuration)

@echo off
rem setlocal
setlocal enabledelayedexpansion

set "INC_PATHS="
set "EXT_INC_PATHS="
set "LIB_PATHS="
set "LIBS_D="
set "LIBS_R="

@echo Prebuild start - %1 %2

cd %1

rem Optional per-project configuration: 3rd_party\.refresh_prebuild.cfg
rem   MSVC_RUNTIME=MT   - build CMake-based deps with static runtime (/MT, /MTd); default: MD
set "MSVC_RUNTIME=MD"
if exist .refresh_prebuild.cfg (
	for /f "tokens=2 delims==" %%A in ('findstr /C:"MSVC_RUNTIME" .refresh_prebuild.cfg') do set "MSVC_RUNTIME=%%A"
)
set "CMAKE_RT_FLAGS="
set "RT_SUFFIX="
if /I "%MSVC_RUNTIME%"=="MT" (
	rem expand only with !CMAKE_RT_FLAGS! (delayed), so that < > are not treated as redirections
	set "CMAKE_RT_FLAGS=-DCMAKE_POLICY_DEFAULT_CMP0091=NEW -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded$<$<CONFIG:Debug>:Debug>"
	set "RT_SUFFIX=_mt"
)
@echo MSVC runtime: %MSVC_RUNTIME%

call :kmc_core %2
call :CLI11 %2
call :chemfiles %2
call :hwloc %2
call :igraph %2
call :isa-l
call :libdeflate %2
call :lz4 %2
call :mimalloc %2
call :ncbi-vdb %2
call :oneTBB %2
call :refresh %2
call :zlib-ng %2
call :zlib-ng-compat %2
call :rapidgzip %2
call :zstd %2
call :raduls %2
call :agc %2

call :generate_props

goto :eof


rem **************************************************************************
:kmc_core
	if not exist kmc (
		goto :eof
	)

	@echo "*** Building kmc"
	cd kmc
	MSBuild.exe kmc.sln /t:kmc_core /property:Configuration=%1 /property:Platform=x64
	cd ..


rem **************************************************************************
:CLI11
	if not exist CLI11 (
		goto :eof
	)

	@echo "*** Preparing CLI11"

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\CLI11\include;"

	goto :eof


rem **************************************************************************
:chemfiles
	if not exist chemfiles (
		goto :eof
	)

	@echo "*** Building chemfiles"
	cd chemfiles
	cmake -DCHEMFILES_BUILD_MMTF=ON -B build_vs
	cmake --build build_vs --config %1 -- /m
	cd ..

	goto :eof


rem **************************************************************************
:isa-l
	if not exist isa-l (
		goto :eof
	)

    @echo "*** Building isa-l"
	if exist nasm-win/nasm.exe (
		@echo "nasm.exe already exists"
		cd nasm-win
	) else (
		rmdir /S /Q nasm-win
		mkdir nasm-win
		cd nasm-win
		curl -L --ssl-no-revoke https://github.com/refresh-bio-dependencies/nasm/releases/download/v2.16.01/nasm-2.16.01-win64.zip --output nasm-2.16.01-win64.zip
		tar -xf nasm-2.16.01-win64.zip --strip-components 1
	)
	set "PATH=%PATH%;%cd%"
	cd ..

	cd isa-l
	nmake -f Makefile.nmake
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\isa-l;$(SolutionDir)3rd_party\isa-l\include;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\isa-l;"
    set "LIBS_D=!LIBS_D!isa-l_static.lib;"
    set "LIBS_R=!LIBS_R!isa-l_static.lib;"
	
	goto :eof


rem **************************************************************************
:hwloc
	if not exist hwloc (
		goto :eof
	)

	@echo "*** Building hwloc"
	if not exist hwloc_vs mkdir hwloc_vs
	cd hwloc_vs
	
	cmake ../hwloc/contrib/windows-cmake -DHWLOC_ENABLE_STATIC=ON -DBUILD_SHARED_LIBS=OFF -DHWLOC_WITH_LIBXML2=OFF -DCMAKE_INSTALL_PREFIX="../hwloc_vs/build"
	cmake --build . --config Release --target install
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\hwloc_vs\build\include;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\hwloc_vs\build\lib;"
    set "LIBS_D=!LIBS_D!hwloc.lib;"
    set "LIBS_R=!LIBS_R!hwloc.lib;"
	goto :eof


rem **************************************************************************
:igraph
	if not exist igraph (
		goto :eof
	)

    @echo "*** Building igraph"
	if exist winflexbison/win_bison.exe (
		@echo "win_bison.exe already exists"
		cd winflexbison
	) else (
		rmdir /S /Q winflexbison
		mkdir winflexbison
		cd winflexbison
		curl -L --ssl-no-revoke https://github.com/refresh-bio-dependencies/winflexbison/releases/download/v2.5.25/win_flex_bison-2.5.25.zip --output win_flex_bison-2.5.25.zip
		tar -xf win_flex_bison-2.5.25.zip
	)
	set "PATH=%cd%;%PATH%"
	cd ..
	
	cd igraph
	cmake -B build_vs_%1
	cmake --build build_vs_%1 --config %1
	cd ..
	
	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\igraph\include;$(SolutionDir)3rd_party\igraph\build_vs_%1\include;"
	set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\igraph\build_vs_%1/src/%1;"
	set "LIBS_D=!LIBS_D!igraph.lib;"
	set "LIBS_R=!LIBS_R!igraph.lib;"
	goto :eof


rem **************************************************************************
:libdeflate
	if not exist libdeflate (
		goto :eof
	)

    @echo "*** Building libdeflate"
	cd libdeflate
	cmake -B build_vs%RT_SUFFIX% !CMAKE_RT_FLAGS!
	cmake --build build_vs%RT_SUFFIX% --config %1 -- /m
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\libdeflate;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\libdeflate\build_vs%RT_SUFFIX%\$(Configuration);"
    set "LIBS_D=!LIBS_D!deflatestatic.lib;"
    set "LIBS_R=!LIBS_R!deflatestatic.lib;"
	
	goto :eof


rem **************************************************************************
:lz4
	if not exist lz4 (
		goto :eof		
	)

	@echo "*** Building lz4"
	cd lz4
	cmake -B build_vs -S build/cmake -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON -DLZ4_BUILD_CLI=OFF -DLZ4_BUILD_LEGACY_LZ4C=OFF
	cmake --build build_vs --config %1 -- /m
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\lz4\lib;"
	set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\lz4\build_vs\$(Configuration);"
	set "LIBS_D=!LIBS_D!lz4.lib;"
	set "LIBS_R=!LIBS_R!lz4.lib;"

	goto :eof


rem **************************************************************************
:mimalloc
	if not exist mimalloc (
		goto :eof		
	)

	@echo "*** Preparing mimalloc"

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\mimalloc\include;"

	goto :eof


rem **************************************************************************
:ncbi-vdb
	if not exist ncbi-vdb (
		goto :eof
	)

	@echo "*** Building ncbi-vdb (read-only library, static runtime /MT)"
	if /I not "%MSVC_RUNTIME%"=="MT" (
		@echo "WARNING: ncbi-vdb.lib is always built with /MT; set MSVC_RUNTIME=MT in 3rd_party\.refresh_prebuild.cfg"
	)
	cd ncbi-vdb
	rem ncbi-vdb forces CMAKE_BUILD_TYPE=Debug (-DDEBUG -D_DEBUGGING) when it is not given,
	rem also for multi-config generators, hence one build directory per configuration
	cmake -B build_vs_%1 -DLIBS_ONLY=ON -DCMAKE_BUILD_TYPE=%1
	cmake --build build_vs_%1 --config %1 --target ncbi-vdb -- /m
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\ncbi-vdb\interfaces;$(SolutionDir)3rd_party\ncbi-vdb\interfaces\os\win;$(SolutionDir)3rd_party\ncbi-vdb\interfaces\cc\vc++;$(SolutionDir)3rd_party\ncbi-vdb\interfaces\cc\vc++\x86_64;"
	set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\ncbi-vdb\build_vs_$(Configuration)\$(Configuration)\lib;"
	set "LIBS_D=!LIBS_D!ncbi-vdb.lib;Crypt32.lib;Ws2_32.lib;"
	set "LIBS_R=!LIBS_R!ncbi-vdb.lib;Crypt32.lib;Ws2_32.lib;"

	goto :eof


rem **************************************************************************
:oneTBB
	if not exist oneTBB (
		goto :eof		
	)

	@echo "*** Building oneTBB"
	cd oneTBB

	if not exist build_vs mkdir build_vs
	cd build_vs

	:: Clear cache
	if exist CMakeCache.txt del CMakeCache.txt

	cmake .. -DBUILD_SHARED_LIBS=OFF -DTBB_TEST=OFF -DTBB_HWLOC_CONFIG=ON -DHWLOC_ROOT="../../hwloc/hwloc_vs/build" -DCMAKE_INSTALL_PREFIX="../install_vs"
	cmake --build . --config Release --target install
	cd ..
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\oneTBB\install_vs\include;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\oneTBB\install_vs\lib;"
    set "LIBS_D=!LIBS_D!tbb.lib;"
    set "LIBS_R=!LIBS_R!tbb.lib;"
	
	goto :eof


rem **************************************************************************
:refresh
	if not exist refresh (
		goto :eof		
	)

	@echo "*** Preparing REFRESH"

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party;"

	goto :eof
	
	
rem **************************************************************************
:zlib-ng
	if not exist zlib-ng (
		goto :eof
	)

    @echo "*** Building zlib-ng"
	cd zlib-ng
	cmake -B build-vs -S . -DZLIB_COMPAT=OFF -DWITH_GZFILEOP=ON
	cmake --build build-vs --config %1 -- /m
	cd ..
	
	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\zlib-ng\build-vs;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\zlib-ng\build-vs\$(Configuration);"
    set "LIBS_D=!LIBS_D!zlibstatic-ngd.lib;"
    set "LIBS_R=!LIBS_R!zlibstatic-ng.lib;"
	
	goto :eof


rem **************************************************************************
:zlib-ng-compat
	if not exist zlib-ng-compat (
		goto :eof
	)

    @echo "*** Building zlib-ng in zlib-compatible mode"
	cd zlib-ng-compat
	cmake -B build-vs -S . -DZLIB_COMPAT=ON -DWITH_GZFILEOP=ON
	cmake --build build-vs --config %1 -- /m
	cd ..
	
	goto :eof


rem **************************************************************************
:rapidgzip
	if not exist librapidarchive (
		goto :eof
	)

    @echo "*** Building rapidgzip"
	
	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\librapidarchive\src;"
	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\refresh\compression\lib\zlib_wrapper;"
	
	goto :eof


rem **************************************************************************
:zstd
	if not exist zstd (
		goto :eof		
	)

	@echo "*** Building zstd"
	cd zstd
	cmake -B build_vs -S build/cmake
	cmake --build build_vs --config %1 -- /m
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\zstd\lib;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\zstd\build_vs\lib\$(Configuration);"

    set "LIBS_D=!LIBS_D!zstd_static.lib;"
    set "LIBS_R=!LIBS_R!zstd_static.lib;"

	goto :eof


rem **************************************************************************
:raduls
	if not exist raduls (
		goto :eof
	)

    @echo "*** Building raduls"
	cd raduls

	::via ..\.raduls_transfer.txt client side may configure desired record size for raduls
	set "TRANSFER_FILE=..\.raduls_transfer.txt"
	:: raduls_config.h is source ot truth - it contains info regarding record size in compiled lib
	set "RAD_CONFIG=Raduls\raduls_config.h"
	set "RAD_LIB=Raduls\x64\%1\Raduls.lib"
	set "DEFAULT_REC_SIZE=16"

	set "DESIRED_SIZE=%DEFAULT_REC_SIZE%"
	if exist "%TRANSFER_FILE%" (
		for /f "tokens=2 delims==" %%A in ('findstr /C:"RADULS_REC_SIZE" "%TRANSFER_FILE%"') do set "DESIRED_SIZE=%%A"
	)

	:: 2. Get Compiled Size - Changed to tokens=3 to get the value after the macro name
	set "COMPILED_SIZE=0"
	if exist "%RAD_CONFIG%" (
		for /f "tokens=3" %%A in ('findstr /C:"#define RADULS_MAX_REC_SIZE_IN_BYTES" "%RAD_CONFIG%"') do set "COMPILED_SIZE=%%A"
	)

	:: 3. Decision Logic
	set "DO_BUILD=false"
	if not exist "%RAD_LIB%" set "DO_BUILD=true"
	if %DESIRED_SIZE% GTR %COMPILED_SIZE% set "DO_BUILD=true"

	:: 4. Build execution (Linear style to avoid "unexpected ." errors)
	if "%DO_BUILD%"=="false" echo [Prebuild] Raduls satisfies requirement (Target: %DESIRED_SIZE%, Compiled: %COMPILED_SIZE%) & goto :raduls_skip

	call echo [Prebuild] Updating Raduls: Target=%%DESIRED_SIZE%% (Current=%%COMPILED_SIZE%%)...

	:: RuntimeLibrary Patch
	:: mkokot: this may be removed if we are able to compile all as \MT
	powershell -NoProfile -Command "$p='Raduls\Raduls.vcxproj'; $x=[xml](gc $p); $n=New-Object System.Xml.XmlNamespaceManager($x.NameTable); $n.AddNamespace('m','http://schemas.microsoft.com/developer/msbuild/2003'); foreach($node in $x.SelectNodes('//m:RuntimeLibrary',$n)){$node.InnerText='MultiThreadedDLL'}; $x.Save($p)"

	cd Raduls
	call msbuild Raduls.vcxproj /p:Configuration=%1 /p:Platform=x64 /p:PreprocessorDefinitions="RADULS_DISPATCH_ONLY_REC_SIZE;RADULS_MAX_REC_SIZE_IN_BYTES=%%DESIRED_SIZE%%;%%(PreprocessorDefinitions)"
	cd ..

	:raduls_skip
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\raduls\Raduls;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\raduls\Raduls\x64\$(Configuration);"

    set "LIBS_D=!LIBS_D!Raduls.lib;"
    set "LIBS_R=!LIBS_R!Raduls.lib;"

	goto :eof

rem **************************************************************************
:agc
	if not exist agc (
		goto :eof
	)

	@echo "*** Building agc"
	cd agc

	set "AGC_TOOLSET=v143"
	if "%VisualStudioVersion%"=="18.0" set "AGC_TOOLSET=v145"

	MSBuild.exe agc-dev.sln /t:lib-cxx /property:Configuration=%1 /property:Platform=x64 /property:PlatformToolset=%AGC_TOOLSET%
	cd ..

	set "EXT_INC_PATHS=!EXT_INC_PATHS!$(SolutionDir)3rd_party\agc\src\lib-cxx;"
    set "LIB_PATHS=!LIB_PATHS!$(SolutionDir)3rd_party\agc\x64\$(Configuration);"

    set "LIBS_D=!LIBS_D!lib-cxx.lib;"
    set "LIBS_R=!LIBS_R!lib-cxx.lib;"

	goto :eof

rem **************************************************************************
:generate_props
set "P=Dependencies.props"
echo ^<?xml version="1.0" encoding="utf-8"?^> > %P%
echo ^<Project ToolsVersion="4.0" xmlns="http://schemas.microsoft.com/developer/msbuild/2003"^> >> %P%
echo   ^<PropertyGroup Condition="'$(Configuration)'=='Debug'"^> >> %P%
echo     ^<CustomLibs^>%LIBS_D%^</CustomLibs^> >> %P%
echo   ^</PropertyGroup^> >> %P%
echo   ^<PropertyGroup Condition="'$(Configuration)'=='Release'"^> >> %P%
echo     ^<CustomLibs^>%LIBS_R%^</CustomLibs^> >> %P%
echo   ^</PropertyGroup^> >> %P%
echo   ^<PropertyGroup^> >> %P%
echo     ^<ExternalIncludePath^>%EXT_INC_PATHS%$(ExternalIncludePath)^</ExternalIncludePath^> >> %P%
echo   ^</PropertyGroup^> >> %P%
echo   ^<ItemDefinitionGroup^> >> %P%
echo     ^<ClCompile^> >> %P%
echo       ^<AdditionalIncludeDirectories^>%INC_PATHS%%%^(AdditionalIncludeDirectories^)^</AdditionalIncludeDirectories^> >> %P%
echo       ^<ExternalWarningLevel^>TurnOffAllWarnings^</ExternalWarningLevel^> >> %P%
echo       ^<DisableAnalyzeExternal^>true^</DisableAnalyzeExternal^> >> %P%
echo     ^</ClCompile^> >> %P%
echo     ^<Link^> >> %P%
echo       ^<AdditionalLibraryDirectories^>%LIB_PATHS%%%^(AdditionalLibraryDirectories^)^</AdditionalLibraryDirectories^> >> %P%
echo       ^<AdditionalDependencies^>$(CustomLibs)%%^(AdditionalDependencies^)^</AdditionalDependencies^> >> %P%
echo     ^</Link^> >> %P%
echo   ^</ItemDefinitionGroup^> >> %P%
echo ^</Project^> >> %P%
echo [INFO] Dependencies.props updated.
goto :eof

:eof
endlocal
echo End of prebuild
