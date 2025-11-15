// !$*UTF8*$!
{
    archiveVersion = 1;
    classes = {
    };
    objectVersion = 70;
    objects = {

/* Begin PBXBuildFile section */
        4F1AFF942B02DA5D00DCF197 /* Alamofire in Frameworks */ = {isa = PBXBuildFile; productRef = 4F1AFF932B02DA5D00DCF197 /* Alamofire */; };
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
        4FC89D572EC8F5D400101605 /* PBXContainerItemProxy */ = {
            isa = PBXContainerItemProxy;
            containerPortal = 4F7362BE2AE86AF0005D7397 /* Project object */;
            proxyType = 1;
            remoteGlobalIDString = 4F7362C52AE86AF0005D7397;
            remoteInfo = carbure;
        };
/* End PBXContainerItemProxy section */

/* Begin PBXFileReference section */
        4F7362C62AE86AF0005D7397 /* carbure.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = carbure.app; sourceTree = BUILT_PRODUCTS_DIR; };
        4FC89D532EC8F5D400101605 /* carbureTests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = carbureTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };
/* End PBXFileReference section */

/* Begin PBXFileSystemSynchronizedBuildFileExceptionSet section */
        4FC89D5C2EC8F5DE00101605 /* PBXFileSystemSynchronizedBuildFileExceptionSet */ = {
            isa = PBXFileSystemSynchronizedBuildFileExceptionSet;
            membershipExceptions = (
                UnitTests/Models/BudgetModelTests.swift,
                UnitTests/ViewModels/BudgetViewModelTests.swift,
                UnitTests/ViewModels/CategoryViewModelTests.swift,
                UnitTests/ViewModels/InsightViewModelTests.swift,
                UnitTests/ViewModels/LoginViewModelTests.swift,
                UnitTests/ViewModels/TransactionViewModelTests.swift,
            );
            target = 4F7362C52AE86AF0005D7397 /* carbure */;
        };
        4FC89D5D2EC8F5DE00101605 /* PBXFileSystemSynchronizedBuildFileExceptionSet */ = {
            isa = PBXFileSystemSynchronizedBuildFileExceptionSet;
            membershipExceptions = (
                UnitTests/Models/BudgetModelTests.swift,
                UnitTests/ViewModels/BudgetViewModelTests.swift,
                UnitTests/ViewModels/CategoryViewModelTests.swift,
                UnitTests/ViewModels/InsightViewModelTests.swift,
                UnitTests/ViewModels/LoginViewModelTests.swift,
                UnitTests/ViewModels/TransactionViewModelTests.swift,
            );
            target = 4FC89D522EC8F5D400101605 /* carbureTests */;
        };
/* End PBXFileSystemSynchronizedBuildFileExceptionSet section */

/* Begin PBXFileSystemSynchronizedRootGroup section */
        4FC89AFB2EC8CC4100101605 /* .github */ = {isa = PBXFileSystemSynchronizedRootGroup; explicitFileTypes = {}; explicitFolders = (); path = .github; sourceTree = "<group>"; };
        4FC89C632EC8F27300101605 /* carbure */ = {isa = PBXFileSystemSynchronizedRootGroup; explicitFileTypes = {}; explicitFolders = (); path = carbure; sourceTree = "<group>"; };
        4FC89D542EC8F5D400101605 /* carbureTests */ = {isa = PBXFileSystemSynchronizedRootGroup; explicitFileTypes = {}; explicitFolders = (); path = carbureTests; sourceTree = "<group>"; };
/* End PBXFileSystemSynchronizedRootGroup section */

/* Begin PBXFrameworksBuildPhase section */
        4F7362C32AE86AF0005D7397 /* Frameworks */ = {
            isa = PBXFrameworksBuildPhase;
            buildActionMask = 2147483647;
            files = (
                4F1AFF942B02DA5D00DCF197 /* Alamofire in Frameworks */,
            );
            runOnlyForDeploymentPostprocessing = 0;
        };
        4FC89D502EC8F5D400101605 /* Frameworks */ = {
            isa = PBXFrameworksBuildPhase;
            buildActionMask = 2147483647;
            files = (
            );
            runOnlyForDeploymentPostprocessing = 0;
        };
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
        4F7362BD2AE86AF0005D7397 = {
            isa = PBXGroup;
            children = (
                4FC89C632EC8F27300101605 /* carbure */,
                4FC89AFB2EC8CC4100101605 /* .github */,
                4FC89D542EC8F5D400101605 /* carbureTests */,
                4F7362C72AE86AF0005D7397 /* Products */,
            );
            sourceTree = "<group>";
        };
        4F7362C72AE86AF0005D7397 /* Products */ = {
            isa = PBXGroup;
            children = (
                4F7362C62AE86AF0005D7397 /* carbure.app */,
                4FC89D532EC8F5D400101605 /* carbureTests.xctest */,
            );
            name = Products;
            sourceTree = "<group>";
        };
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
        4F7362C52AE86AF0005D7397 /* carbure */ = {
            isa = PBXNativeTarget;
            buildConfigurationList = 4F7362D42AE86AF2005D7397 /* Build configuration list for PBXNativeTarget "carbure" */;
            buildPhases = (
                4F7362C22AE86AF0005D7397 /* Sources */,
                4F7362C32AE86AF0005D7397 /* Frameworks */,
                4F7362C42AE86AF0005D7397 /* Resources */,
            );
            buildRules = (
            );
            dependencies = (
            );
            fileSystemSynchronizedGroups = (
                4FC89AFB2EC8CC4100101605 /* .github */,
                4FC89C632EC8F27300101605 /* carbure */,
            );
            name = carbure;
            packageProductDependencies = (
                4F1AFF932B02DA5D00DCF197 /* Alamofire */,
            );
            productName = carbure;
            productReference = 4F7362C62AE86AF0005D7397 /* carbure.app */;
            productType = "com.apple.product-type.application";
        };
        4FC89D522EC8F5D400101605 /* carbureTests */ = {
            isa = PBXNativeTarget;
            buildConfigurationList = 4FC89D592EC8F5D400101605 /* Build configuration list for PBXNativeTarget "carbureTests" */;
            buildPhases = (
                4FC89D4F2EC8F5D400101605 /* Sources */,
                4FC89D502EC8F5D400101605 /* Frameworks */,
                4FC89D512EC8F5D400101605 /* Resources */,
            );
            buildRules = (
            );
            dependencies = (
                4FC89D582EC8F5D400101605 /* PBXTargetDependency */,
            );
            fileSystemSynchronizedGroups = (
                4FC89D542EC8F5D400101605 /* carbureTests */,
            );
            name = carbureTests;
            packageProductDependencies = (
            );
            productName = carbureTests;
            productReference = 4FC89D532EC8F5D400101605 /* carbureTests.xctest */;
            productType = "com.apple.product-type.bundle.unit-test";
        };
/* End PBXNativeTarget section */

/* Begin PBXProject section */
        4F7362BE2AE86AF0005D7397 /* Project object */ = {
            isa = PBXProject;
            attributes = {
                BuildIndependentTargetsInParallel = 1;
                LastSwiftUpdateCheck = 2610;
                LastUpgradeCheck = 2600;
                TargetAttributes = {
                    4F7362C52AE86AF0005D7397 = {
                        CreatedOnToolsVersion = 15.0;
                    };
                    4FC89D522EC8F5D400101605 = {
                        CreatedOnToolsVersion = 26.1.1;
                        TestTargetID = 4F7362C52AE86AF0005D7397;
                    };
                };
            };
            buildConfigurationList = 4F7362C12AE86AF0005D7397 /* Build configuration list for PBXProject "carbure" */;
            compatibilityVersion = "Xcode 14.0";
            developmentRegion = en;
            hasScannedForEncodings = 0;
            knownRegions = (
                en,
                Base,
            );
            mainGroup = 4F7362BD2AE86AF0005D7397;
            packageReferences = (
                4F1AFF922B02DA5D00DCF197 /* XCRemoteSwiftPackageReference "Alamofire" */,
            );
            productRefGroup = 4F7362C72AE86AF0005D7397 /* Products */;
            projectDirPath = "";
            projectRoot = "";
            targets = (
                4F7362C52AE86AF0005D7397 /* carbure */,
                4FC89D522EC8F5D400101605 /* carbureTests */,
            );
        };
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
        4F7362C42AE86AF0005D7397 /* Resources */ = {
            isa = PBXResourcesBuildPhase;
            buildActionMask = 2147483647;
            files = (
            );
            runOnlyForDeploymentPostprocessing = 0;
        };
        4FC89D512EC8F5D400101605 /* Resources */ = {
            isa = PBXResourcesBuildPhase;
            buildActionMask = 2147483647;
            files = (
            );
            runOnlyForDeploymentPostprocessing = 0;
        };
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
        4F7362C22AE86AF0005D7397 /* Sources */ = {
            isa = PBXSourcesBuildPhase;
            buildActionMask = 2147483647;
            files = (
            );
            runOnlyForDeploymentPostprocessing = 0;
        };
        4FC89D4F2EC8F5D400101605 /* Sources */ = {
            isa = PBXSourcesBuildPhase;
            buildActionMask = 2147483647;
            files = (
            );
            runOnlyForDeploymentPostprocessing = 0;
        };
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
        4FC89D582EC8F5D400101605 /* PBXTargetDependency */ = {
            isa = PBXTargetDependency;
            target = 4F7362C52AE86AF0005D7397 /* carbure */;
            targetProxy = 4FC89D572EC8F5D400101605 /* PBXContainerItemProxy */;
        };
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
        4F7362D22AE86AF2005D7397 /* Debug */ = {
            isa = XCBuildConfiguration;
            buildSettings = {
                ALWAYS_SEARCH_USER_PATHS = NO;
                ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
                CLANG_ANALYZER_NONNULL = YES;
                CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
                CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
                CLANG_ENABLE_MODULES = YES;
                CLANG_ENABLE_OBJC_ARC = YES;
                CLANG_ENABLE_OBJC_WEAK = YES;
                CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
                CLANG_WARN_BOOL_CONVERSION = YES;
                CLANG_WARN_COMMA = YES;
                CLANG_WARN_CONSTANT_CONVERSION = YES;
                CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
                CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
                CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
                CLANG_WARN_EMPTY_BODY = YES;
                CLANG_WARN_ENUM_CONVERSION = YES;
                CLANG_WARN_INFINITE_RECURSION = YES;
                CLANG_WARN_INT_CONVERSION = YES;
                CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
                CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
                CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
                CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
                CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
                CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
                CLANG_WARN_STRICT_PROTOTYPES = YES;
                CLANG_WARN_SUSPICIOUS_MOVE = YES;
                CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
                CLANG_WARN_UNREACHABLE_CODE = YES;
                CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
                COPY_PHASE_STRIP = NO;
                DEBUG_INFORMATION_FORMAT = dwarf;
                DEVELOPMENT_TEAM = M5QBT9H9V7;
                ENABLE_STRICT_OBJC_MSGSEND = YES;
                ENABLE_TESTABILITY = YES;
                ENABLE_USER_SCRIPT_SANDBOXING = YES;
                GCC_C_LANGUAGE_STANDARD = gnu17;
                GCC_DYNAMIC_NO_PIC = NO;
                GCC_NO_COMMON_BLOCKS = YES;
                GCC_OPTIMIZATION_LEVEL = 0;
                GCC_PREPROCESSOR_DEFINITIONS = (
                    "DEBUG=1",
                    "$(inherited)",
                );
                GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
                GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
                GCC_WARN_UNDECLARED_SELECTOR = YES;
                GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
                GCC_WARN_UNUSED_FUNCTION = YES;
                GCC_WARN_UNUSED_VARIABLE = YES;
                IPHONEOS_DEPLOYMENT_TARGET = 17.0;
                LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
                MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
                MTL_FAST_MATH = YES;
                ONLY_ACTIVE_ARCH = YES;
                SDKROOT = iphoneos;
                STRING_CATALOG_GENERATE_SYMBOLS = YES;
                SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
                SWIFT_OPTIMIZATION_LEVEL = "-Onone";
            };
            name = Debug;
        };
        4F7362D32AE86AF2005D7397 /* Release */ = {
            isa = XCBuildConfiguration;
            buildSettings = {
                ALWAYS_SEARCH_USER_PATHS = NO;
                ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
                CLANG_ANALYZER_NONNULL = YES;
                CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
                CLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
                CLANG_ENABLE_MODULES = YES;
                CLANG_ENABLE_OBJC_ARC = YES;
                CLANG_ENABLE_OBJC_WEAK = YES;
                CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
                CLANG_WARN_BOOL_CONVERSION = YES;
                CLANG_WARN_COMMA = YES;
                CLANG_WARN_CONSTANT_CONVERSION = YES;
                CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
                CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
                CLANG_WARN_DOCUMENTATION_COMMENTS = YES;
                CLANG_WARN_EMPTY_BODY = YES;
                CLANG_WARN_ENUM_CONVERSION = YES;
                CLANG_WARN_INFINITE_RECURSION = YES;
                CLANG_WARN_INT_CONVERSION = YES;
                CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
                CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
                CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
                CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
                CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
                CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
                CLANG_WARN_STRICT_PROTOTYPES = YES;
                CLANG_WARN_SUSPICIOUS_MOVE = YES;
                CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
                CLANG_WARN_UNREACHABLE_CODE = YES;
                CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
                COPY_PHASE_STRIP = NO;
                DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
                DEVELOPMENT_TEAM = M5QBT9H9V7;
                ENABLE_NS_ASSERTIONS = NO;
                ENABLE_STRICT_OBJC_MSGSEND = YES;
                ENABLE_USER_SCRIPT_SANDBOXING = YES;
                GCC_C_LANGUAGE_STANDARD = gnu17;
                GCC_NO_COMMON_BLOCKS = YES;
                GCC_WARN_64_TO_32_BIT_CONVERSION = YES;
                GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
                GCC_WARN_UNDECLARED_SELECTOR = YES;
                GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
                GCC_WARN_UNUSED_FUNCTION = YES;
                GCC_WARN_UNUSED_VARIABLE = YES;
                IPHONEOS_DEPLOYMENT_TARGET = 17.0;
                LOCALIZATION_PREFERS_STRING_CATALOGS = YES;
                MTL_ENABLE_DEBUG_INFO = NO;
                MTL_FAST_MATH = YES;
                SDKROOT = iphoneos;
                STRING_CATALOG_GENERATE_SYMBOLS = YES;
                SWIFT_COMPILATION_MODE = wholemodule;
                VALIDATE_PRODUCT = YES;
            };
            name = Release;
        };
        4F7362D52AE86AF2005D7397 /* Debug */ = {
            isa = XCBuildConfiguration;
            buildSettings = {
                ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
                ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
                ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = NO;
                CODE_SIGN_STYLE = Automatic;
                CURRENT_PROJECT_VERSION = 1;
                DEVELOPMENT_ASSET_PATHS = "\"carbure/Preview Content\"";
                ENABLE_PREVIEWS = YES;
                INFOPLIST_FILE = carbure/Info.plist;
                INFOPLIST_KEY_CFBundleDisplayName = Carbure;
                INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.finance";
                INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
                INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
                INFOPLIST_KEY_UILaunchScreen_Generation = YES;
                INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
                IPHONEOS_DEPLOYMENT_TARGET = 26.0;
                LD_RUNPATH_SEARCH_PATHS = (
                    "$(inherited)",
                    "@executable_path/Frameworks",
                );
                MARKETING_VERSION = 1.1;
                PRODUCT_BUNDLE_IDENTIFIER = io.carbure.app;
                PRODUCT_NAME = "$(TARGET_NAME)";
                SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
                SUPPORTS_MACCATALYST = NO;
                SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;
                SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
                SWIFT_EMIT_LOC_STRINGS = YES;
                SWIFT_VERSION = 5.0;
                TARGETED_DEVICE_FAMILY = 1;
            };
            name = Debug;
        };
        4F7362D62AE86AF2005D7397 /* Release */ = {
            isa = XCBuildConfiguration;
            buildSettings = {
                ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
                ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
                ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = NO;
                CODE_SIGN_STYLE = Automatic;
                CURRENT_PROJECT_VERSION = 1;
                DEVELOPMENT_ASSET_PATHS = "\"carbure/Preview Content\"";
                ENABLE_PREVIEWS = YES;
                INFOPLIST_FILE = carbure/Info.plist;
                INFOPLIST_KEY_CFBundleDisplayName = Carbure;
                INFOPLIST_KEY_LSApplicationCategoryType = "public.app-category.finance";
                INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
                INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
                INFOPLIST_KEY_UILaunchScreen_Generation = YES;
                INFOPLIST_KEY_UISupportedInterfaceOrientations = UIInterfaceOrientationPortrait;
                IPHONEOS_DEPLOYMENT_TARGET = 26.0;
                LD_RUNPATH_SEARCH_PATHS = (
                    "$(inherited)",
                    "@executable_path/Frameworks",
                );
                MARKETING_VERSION = 1.1;
                PRODUCT_BUNDLE_IDENTIFIER = io.carbure.app;
                PRODUCT_NAME = "$(TARGET_NAME)";
                SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
                SUPPORTS_MACCATALYST = NO;
                SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;
                SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
                SWIFT_EMIT_LOC_STRINGS = YES;
                SWIFT_VERSION = 5.0;
                TARGETED_DEVICE_FAMILY = 1;
            };
            name = Release;
        };
        4FC89D5A2EC8F5D400101605 /* Debug */ = {
            isa = XCBuildConfiguration;
            buildSettings = {
                BUNDLE_LOADER = "$(TEST_HOST)";
                CODE_SIGN_STYLE = Automatic;
                CURRENT_PROJECT_VERSION = 1;
                DEVELOPMENT_TEAM = M5QBT9H9V7;
                GENERATE_INFOPLIST_FILE = YES;
                IPHONEOS_DEPLOYMENT_TARGET = 26.1;
                MARKETING_VERSION = 1.0;
                PRODUCT_BUNDLE_IDENTIFIER = io.carbure.app.tests;
                PRODUCT_NAME = "$(TARGET_NAME)";
                STRING_CATALOG_GENERATE_SYMBOLS = NO;
                SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
                SUPPORTS_MACCATALYST = NO;
                SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;
                SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
                SWIFT_APPROACHABLE_CONCURRENCY = YES;
                SWIFT_EMIT_LOC_STRINGS = NO;
                SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES;
                SWIFT_VERSION = 5.0;
                TARGETED_DEVICE_FAMILY = 1;
                TEST_HOST = "$(BUILT_PRODUCTS_DIR)/carbure.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/carbure";
            };
            name = Debug;
        };
        4FC89D5B2EC8F5D400101605 /* Release */ = {
            isa = XCBuildConfiguration;
            buildSettings = {
                BUNDLE_LOADER = "$(TEST_HOST)";
                CODE_SIGN_STYLE = Automatic;
                CURRENT_PROJECT_VERSION = 1;
                DEVELOPMENT_TEAM = M5QBT9H9V7;
                GENERATE_INFOPLIST_FILE = YES;
                IPHONEOS_DEPLOYMENT_TARGET = 26.1;
                MARKETING_VERSION = 1.0;
                PRODUCT_BUNDLE_IDENTIFIER = io.carbure.app.tests;
                PRODUCT_NAME = "$(TARGET_NAME)";
                STRING_CATALOG_GENERATE_SYMBOLS = NO;
                SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
                SUPPORTS_MACCATALYST = NO;
                SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD = NO;
                SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD = NO;
                SWIFT_APPROACHABLE_CONCURRENCY = YES;
                SWIFT_EMIT_LOC_STRINGS = NO;
                SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES;
                SWIFT_VERSION = 5.0;
                TARGETED_DEVICE_FAMILY = 1;
                TEST_HOST = "$(BUILT_PRODUCTS_DIR)/carbure.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/carbure";
            };
            name = Release;
        };
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
        4F7362C12AE86AF0005D7397 /* Build configuration list for PBXProject "carbure" */ = {
            isa = XCConfigurationList;
            buildConfigurations = (
                4F7362D22AE86AF2005D7397 /* Debug */,
                4F7362D32AE86AF2005D7397 /* Release */,
            );
            defaultConfigurationIsVisible = 0;
            defaultConfigurationName = Release;
        };
        4F7362D42AE86AF2005D7397 /* Build configuration list for PBXNativeTarget "carbure" */ = {
            isa = XCConfigurationList;
            buildConfigurations = (
                4F7362D52AE86AF2005D7397 /* Debug */,
                4F7362D62AE86AF2005D7397 /* Release */,
            );
            defaultConfigurationIsVisible = 0;
            defaultConfigurationName = Release;
        };
        4FC89D592EC8F5D400101605 /* Build configuration list for PBXNativeTarget "carbureTests" */ = {
            isa = XCConfigurationList;
            buildConfigurations = (
                4FC89D5A2EC8F5D400101605 /* Debug */,
                4FC89D5B2EC8F5D400101605 /* Release */,
            );
            defaultConfigurationIsVisible = 0;
            defaultConfigurationName = Release;
        };
/* End XCConfigurationList section */

/* Begin XCRemoteSwiftPackageReference section */
        4F1AFF922B02DA5D00DCF197 /* XCRemoteSwiftPackageReference "Alamofire" */ = {
            isa = XCRemoteSwiftPackageReference;
            repositoryURL = "https://github.com/Alamofire/Alamofire";
            requirement = {
                kind = upToNextMajorVersion;
                minimumVersion = 5.8.1;
            };
        };
/* End XCRemoteSwiftPackageReference section */

/* Begin XCSwiftPackageProductDependency section */
        4F1AFF932B02DA5D00DCF197 /* Alamofire */ = {
            isa = XCSwiftPackageProductDependency;
            package = 4F1AFF922B02DA5D00DCF197 /* XCRemoteSwiftPackageReference "Alamofire" */;
            productName = Alamofire;
        };
/* End XCSwiftPackageProductDependency section */
    };
    rootObject = 4F7362BE2AE86AF0005D7397 /* Project object */;
}
