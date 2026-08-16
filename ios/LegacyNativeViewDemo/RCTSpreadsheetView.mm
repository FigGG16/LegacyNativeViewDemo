#import "RCTSpreadsheetView.h"

#import <React-RCTAppDelegate/RCTDefaultReactNativeFactoryDelegate.h>
#import "LegacyNativeViewDemo-Swift.h"

#import <react/renderer/components/LegacyNativeViewDemoSpec/ComponentDescriptors.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/EventEmitters.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/Props.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/RCTComponentViewHelpers.h>

using namespace facebook::react;

static NSString *StringFromCpp(const std::string &value)
{
  return [NSString stringWithUTF8String:value.c_str()] ?: @"";
}

static NSArray<NSNumber *> *NumbersFromCpp(const std::vector<Float> &values)
{
  NSMutableArray<NSNumber *> *result = [NSMutableArray arrayWithCapacity:values.size()];
  for (const auto value : values) {
    [result addObject:@(value)];
  }
  return result;
}

static NSArray<NSArray<NSDictionary<NSString *, NSString *> *> *> *DataFromProps(
    const std::vector<std::vector<RNSpreadsheetViewDataStruct>> &rows)
{
  NSMutableArray *result = [NSMutableArray arrayWithCapacity:rows.size()];
  for (const auto &row : rows) {
    NSMutableArray *nativeRow = [NSMutableArray arrayWithCapacity:row.size()];
    for (const auto &cell : row) {
      [nativeRow addObject:@{
        @"value" : StringFromCpp(cell.value),
        @"valueType" : StringFromCpp(cell.valueType),
      }];
    }
    [result addObject:nativeRow];
  }
  return result;
}

static NSDictionary<NSString *, id> *ConfigFromProps(
    const RNSpreadsheetViewConfigStruct &config)
{
  return @{
    @"rowCount" : @(config.rowCount),
    @"columnCount" : @(config.columnCount),
    @"defaultRowHeight" : @(config.defaultRowHeight),
    @"defaultColumnWidth" : @(config.defaultColumnWidth),
    @"rowHeights" : NumbersFromCpp(config.rowHeights),
    @"columnWidths" : NumbersFromCpp(config.columnWidths),
    @"frozenRows" : @(config.frozenRows),
    @"frozenColumns" : @(config.frozenColumns),
    @"headerRows" : @(config.headerRows),
    @"headerColumns" : @(config.headerColumns),
    @"allowsSelection" : @(config.allowsSelection),
    @"fontSize" : @(config.fontSize),
    @"gridWidth" : @(config.gridWidth),
    @"textColor" : StringFromCpp(config.textColor),
    @"cellBackgroundColor" : StringFromCpp(config.cellBackgroundColor),
    @"headerBackgroundColor" : StringFromCpp(config.headerBackgroundColor),
    @"selectedBackgroundColor" : StringFromCpp(config.selectedBackgroundColor),
    @"gridColor" : StringFromCpp(config.gridColor),
  };
}

@interface RCTSpreadsheetView () <RCTRNSpreadsheetViewViewProtocol,
                                  SpreadsheetContentViewDelegate>
@end

@implementation RCTSpreadsheetView {
  SpreadsheetContentView *_spreadsheetView;
}

- (instancetype)init
{
  if (self = [super init]) {
    _spreadsheetView = [SpreadsheetContentView new];
    _spreadsheetView.delegate = self;
    [self addSubview:_spreadsheetView];
  }
  return self;
}

- (void)layoutSubviews
{
  [super layoutSubviews];
  _spreadsheetView.frame = self.bounds;
}

- (void)updateProps:(Props::Shared const &)props
           oldProps:(Props::Shared const &)oldProps
{
  const auto &newViewProps =
      *std::static_pointer_cast<RNSpreadsheetViewProps const>(props);

  [_spreadsheetView updateWithData:DataFromProps(newViewProps.data)
                            config:ConfigFromProps(newViewProps.config)];

  [super updateProps:props oldProps:oldProps];
}

- (void)spreadsheetContentView:(SpreadsheetContentView *)spreadsheetContentView
                   didPressRow:(NSInteger)row
                        column:(NSInteger)column
                         value:(NSString *)value
                     valueType:(NSString *)valueType
{
  if (!_eventEmitter) {
    return;
  }

  const auto &eventEmitter =
      static_cast<const RNSpreadsheetViewEventEmitter &>(*_eventEmitter);
  eventEmitter.onCellPress({
      .row = static_cast<int>(row),
      .column = static_cast<int>(column),
      .value = value.UTF8String ?: "",
      .valueType = valueType.UTF8String ?: "",
  });
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<RNSpreadsheetViewComponentDescriptor>();
}

@end
