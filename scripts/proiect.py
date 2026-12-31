"""Scrie App/Asistent.xcodeproj. Dosarele sunt sincronizate: fișierele noi intră singure în țintă."""
import os
P = "App/Asistent.xcodeproj"
comun = """ALWAYS_SEARCH_USER_PATHS = NO; CLANG_ENABLE_MODULES = YES; CLANG_ENABLE_OBJC_ARC = YES; COPY_PHASE_STRIP = NO; ENABLE_USER_SCRIPT_SANDBOXING = YES; GCC_NO_COMMON_BLOCKS = YES;
				IPHONEOS_DEPLOYMENT_TARGET = 26.0; WATCHOS_DEPLOYMENT_TARGET = 26.0; MARKETING_VERSION = 0.1; CURRENT_PROJECT_VERSION = 1; SWIFT_VERSION = 5.0; CODE_SIGN_STYLE = Automatic; DEVELOPMENT_TEAM = "";
				ASISTENT_ID = ro.asistent.ceas;"""
dbg = comun + ' DEBUG_INFORMATION_FORMAT = dwarf; ENABLE_TESTABILITY = YES; GCC_OPTIMIZATION_LEVEL = 0; ONLY_ACTIVE_ARCH = YES; SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)"; SWIFT_OPTIMIZATION_LEVEL = "-Onone";'
rel = comun + ' DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym"; ENABLE_NS_ASSERTIONS = NO; SWIFT_COMPILATION_MODE = wholemodule; SWIFT_OPTIMIZATION_LEVEL = "-O"; VALIDATE_PRODUCT = YES;'
app = 'ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_CFBundleDisplayName = Asistent; LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks"); PRODUCT_NAME = "$(TARGET_NAME)";'
tel = app + ' INFOPLIST_KEY_UILaunchScreen_Generation = YES; INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = UIInterfaceOrientationPortrait; PRODUCT_BUNDLE_IDENTIFIER = "$(ASISTENT_ID)"; SDKROOT = iphoneos; SUPPORTED_PLATFORMS = "iphoneos iphonesimulator"; SUPPORTS_MACCATALYST = NO; TARGETED_DEVICE_FAMILY = 1;'
ceas = app + ' ARCHS = arm64; INFOPLIST_KEY_UISupportedInterfaceOrientations = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown"; INFOPLIST_KEY_WKCompanionAppBundleIdentifier = "$(ASISTENT_ID)"; INFOPLIST_KEY_WKRunsIndependentlyOfCompanionApp = YES; PRODUCT_BUNDLE_IDENTIFIER = "$(ASISTENT_ID).watchkitapp"; SDKROOT = watchos; SKIP_INSTALL = YES; TARGETED_DEVICE_FAMILY = 4;'
teste = 'ARCHS = arm64; GENERATE_INFOPLIST_FILE = YES; PRODUCT_NAME = "$(TARGET_NAME)"; PRODUCT_BUNDLE_IDENTIFIER = ro.asistent.teste; SDKROOT = watchos; TARGETED_DEVICE_FAMILY = 4; TEST_TARGET_NAME = AsistentWatch;'
I = lambda n: "A5" + format(n, "022X")
o = []
def obj(n, nume, corp): o.append(f"\t\t{I(n)} /* {nume} */ = {{{corp}}};")
def cfg(n, d, r):
    obj(n, "Debug", f"isa = XCBuildConfiguration; buildSettings = {{ {d} }}; name = Debug;"); obj(n + 1, "Release", f"isa = XCBuildConfiguration; buildSettings = {{ {r} }}; name = Release;")
    obj(n + 2, "configs", f"isa = XCConfigurationList; buildConfigurations = ({I(n)}, {I(n+1)}, ); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;")
cfg(10, dbg, rel); cfg(20, tel, tel); cfg(30, ceas, ceas); cfg(35, teste, teste)
obj(1, "Project", f'isa = PBXProject; attributes = {{BuildIndependentTargetsInParallel = 1; LastSwiftUpdateCheck = 2600; LastUpgradeCheck = 2600; TargetAttributes = {{{I(80)} = {{TestTargetID = {I(50)}; }}; }}; }}; buildConfigurationList = {I(12)}; developmentRegion = ro; hasScannedForEncodings = 0; knownRegions = (ro, en, Base, ); mainGroup = {I(2)}; minimizedProjectReferenceProxies = 1; packageReferences = ({I(3)}, ); preferredProjectObjectVersion = 77; productRefGroup = {I(4)}; projectDirPath = ""; projectRoot = ""; targets = ({I(40)}, {I(50)}, {I(80)}, );')
obj(2, "main", f'isa = PBXGroup; children = ({I(5)}, {I(6)}, {I(8)}, {I(7)}, {I(4)}, ); sourceTree = "<group>";')
obj(3, "AsistentKit", "isa = XCLocalSwiftPackageReference; relativePath = ../Packages/AsistentKit;")
obj(4, "Products", f'isa = PBXGroup; children = ({I(41)}, {I(51)}, {I(81)}, ); name = Products; sourceTree = "<group>";')
obj(5, "iPhone", 'isa = PBXFileSystemSynchronizedRootGroup; path = iPhone; sourceTree = "<group>";')
obj(6, "Watch", 'isa = PBXFileSystemSynchronizedRootGroup; path = Watch; sourceTree = "<group>";')
obj(7, "MotorLLM.xcframework", 'isa = PBXFileReference; lastKnownFileType = wrapper.xcframework; name = MotorLLM.xcframework; path = ../Vendor/MotorLLM.xcframework; sourceTree = "<group>";')
for t, nume, baza, grup in [(40, "Asistent", 22, 5), (50, "AsistentWatch", 32, 6)]:
    obj(t + 1, nume + ".app", f"isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {nume}.app; sourceTree = BUILT_PRODUCTS_DIR;")
    obj(t + 2, "Sources", "isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ( ); runOnlyForDeploymentPostprocessing = 0;")
    obj(t + 3, "Resources", "isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ( ); runOnlyForDeploymentPostprocessing = 0;")
    fr = f"{I(60)}, {I(61)}, " if t == 50 else ""
    obj(t + 4, "Frameworks", f"isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = ({fr}); runOnlyForDeploymentPostprocessing = 0;")
    faze = [I(t + 2), I(t + 4), I(t + 3)] + ([I(70)] if t == 40 else [])
    obj(t, nume, f'isa = PBXNativeTarget; buildConfigurationList = {I(baza)}; buildPhases = ({", ".join(faze)}, ); buildRules = ( ); dependencies = ({I(72) + ", " if t == 40 else ""}); fileSystemSynchronizedGroups = ({I(grup)}, ); name = {nume}; packageProductDependencies = ({I(62) + ", " if t == 50 else ""}); productName = {nume}; productReference = {I(t + 1)}; productType = "com.apple.product-type.application";')
# testele de interfață: nu intră în IPA
obj(8, "Teste", 'isa = PBXFileSystemSynchronizedRootGroup; path = Teste; sourceTree = "<group>";')
obj(81, "AsistentTeste.xctest", 'isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = AsistentTeste.xctest; sourceTree = BUILT_PRODUCTS_DIR;')
for n, f in [(82, "Sources"), (83, "Resources"), (84, "Frameworks")]: obj(n, f, f"isa = PBX{f}BuildPhase; buildActionMask = 2147483647; files = ( ); runOnlyForDeploymentPostprocessing = 0;")
obj(80, "AsistentTeste", f'isa = PBXNativeTarget; buildConfigurationList = {I(37)}; buildPhases = ({I(82)}, {I(84)}, {I(83)}, ); buildRules = ( ); dependencies = ({I(85)}, ); fileSystemSynchronizedGroups = ({I(8)}, ); name = AsistentTeste; productName = AsistentTeste; productReference = {I(81)}; productType = "com.apple.product-type.bundle.ui-testing";')
obj(85, "dep", f"isa = PBXTargetDependency; target = {I(50)}; targetProxy = {I(86)};")
obj(86, "proxy", f"isa = PBXContainerItemProxy; containerPortal = {I(1)}; proxyType = 1; remoteGlobalIDString = {I(50)}; remoteInfo = AsistentWatch;")
obj(60, "AsistentCore in Frameworks", f"isa = PBXBuildFile; productRef = {I(62)};")
obj(61, "MotorLLM in Frameworks", f"isa = PBXBuildFile; fileRef = {I(7)};")
obj(62, "AsistentCore", f"isa = XCSwiftPackageProductDependency; package = {I(3)}; productName = AsistentCore;")
obj(70, "Embed Watch Content", f'isa = PBXCopyFilesBuildPhase; buildActionMask = 2147483647; dstPath = "$(CONTENTS_FOLDER_PATH)/Watch"; dstSubfolderSpec = 16; files = ({I(71)}, ); name = "Embed Watch Content"; runOnlyForDeploymentPostprocessing = 0;')
obj(71, "AsistentWatch.app in Embed", f"isa = PBXBuildFile; fileRef = {I(51)}; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }};")
obj(72, "dep", f"isa = PBXTargetDependency; target = {I(50)}; targetProxy = {I(73)};")
obj(73, "proxy", f"isa = PBXContainerItemProxy; containerPortal = {I(1)}; proxyType = 1; remoteGlobalIDString = {I(50)}; remoteInfo = AsistentWatch;")
os.makedirs(P + "/xcshareddata/xcschemes", exist_ok=True)
open(P + "/project.pbxproj", "w").write("// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 77;\n\tobjects = {\n" + "\n".join(o) + f"\n\t}};\n\trootObject = {I(1)};\n}}\n")
for t, nume in [(40, "Asistent"), (50, "AsistentWatch")]:
    r = f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{I(t)}" BuildableName="{nume}.app" BlueprintName="{nume}" ReferencedContainer="container:Asistent.xcodeproj"/>'
    t_actiune = f'''  <TestAction buildConfiguration="Release" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES"><Testables>
    <TestableReference skipped="NO"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{I(80)}" BuildableName="AsistentTeste.xctest" BlueprintName="AsistentTeste" ReferencedContainer="container:Asistent.xcodeproj"/></TestableReference>
  </Testables></TestAction>\n''' if t == 50 else ""
    open(f"{P}/xcshareddata/xcschemes/{nume}.xcscheme", "w").write(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2600" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
    <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{r}</BuildActionEntry>
  </BuildActionEntries></BuildAction>
{t_actiune}  <LaunchAction buildConfiguration="Release" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES">
    <BuildableProductRunnable runnableDebuggingMode="0">{r}</BuildableProductRunnable>
  </LaunchAction>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
