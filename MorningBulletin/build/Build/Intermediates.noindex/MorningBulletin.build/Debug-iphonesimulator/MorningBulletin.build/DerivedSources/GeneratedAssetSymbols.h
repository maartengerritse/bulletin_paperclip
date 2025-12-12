#import <Foundation/Foundation.h>

#if __has_attribute(swift_private)
#define AC_SWIFT_PRIVATE __attribute__((swift_private))
#else
#define AC_SWIFT_PRIVATE
#endif

/// The resource bundle ID.
static NSString * const ACBundleID AC_SWIFT_PRIVATE = @"com.morningbulletin.app";

/// The "AccentColor" asset catalog color resource.
static NSString * const ACColorNameAccentColor AC_SWIFT_PRIVATE = @"AccentColor";

/// The "B" asset catalog image resource.
static NSString * const ACImageNameB AC_SWIFT_PRIVATE = @"B";

/// The "BULLETIN" asset catalog image resource.
static NSString * const ACImageNameBULLETIN AC_SWIFT_PRIVATE = @"BULLETIN";

/// The "appstore" asset catalog image resource.
static NSString * const ACImageNameAppstore AC_SWIFT_PRIVATE = @"appstore";

/// The "ic_launcher" asset catalog image resource.
static NSString * const ACImageNameIcLauncher AC_SWIFT_PRIVATE = @"ic_launcher";

/// The "playstore" asset catalog image resource.
static NSString * const ACImageNamePlaystore AC_SWIFT_PRIVATE = @"playstore";

#undef AC_SWIFT_PRIVATE
