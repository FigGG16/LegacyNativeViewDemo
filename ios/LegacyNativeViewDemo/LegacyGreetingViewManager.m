#import <React/RCTViewManager.h>

// Swift cannot expand React Native's export macros, so this small Objective-C
// file exposes the Swift manager, its property, and its event to the old bridge.
@interface RCT_EXTERN_MODULE(LegacyGreetingViewManager, RCTViewManager)

RCT_EXPORT_VIEW_PROPERTY(title, NSString)
RCT_EXPORT_VIEW_PROPERTY(onPress, RCTBubblingEventBlock)

@end
