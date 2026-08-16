#import "RCTGreetingView.h"

#import <React-RCTAppDelegate/RCTDefaultReactNativeFactoryDelegate.h>
#import "LegacyNativeViewDemo-Swift.h"

#import <react/renderer/components/LegacyNativeViewDemoSpec/ComponentDescriptors.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/EventEmitters.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/Props.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/RCTComponentViewHelpers.h>

using namespace facebook::react;

@interface RCTGreetingView () <RCTRNGreetingViewViewProtocol,
                               GreetingContentViewDelegate>
@end

@implementation RCTGreetingView {
  GreetingContentView *_greetingView;
}

- (instancetype)init
{
  if (self = [super init]) {
    _greetingView = [GreetingContentView new];
    _greetingView.delegate = self;
    [self addSubview:_greetingView];
  }
  return self;
}

- (void)layoutSubviews
{
  [super layoutSubviews];
  _greetingView.frame = self.bounds;
}

- (void)updateProps:(Props::Shared const &)props
           oldProps:(Props::Shared const &)oldProps
{
  const auto &newViewProps =
      *std::static_pointer_cast<RNGreetingViewProps const>(props);
  NSString *title = [NSString stringWithUTF8String:newViewProps.title.c_str()] ?: @"";
  [_greetingView updateTitle:title];
  [super updateProps:props oldProps:oldProps];
}

- (void)greetingContentView:(GreetingContentView *)view
          didPressWithCount:(NSInteger)count
{
  if (!_eventEmitter) {
    return;
  }

  const auto &eventEmitter =
      static_cast<const RNGreetingViewEventEmitter &>(*_eventEmitter);
  eventEmitter.onPress({.count = static_cast<int>(count)});
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<RNGreetingViewComponentDescriptor>();
}

@end
