# React Native 原生 View：从旧架构迁移到 Fabric 新架构的完整指南

> 适用项目：`LegacyNativeViewDemo`
>
> React Native：0.80.3
>
> 当前实现平台：iOS
>
> 原生技术：Swift、Objective-C++、SpreadsheetView、SnapKit
>
> React Native 接口：`data`、`config`、`onCellPress`

本文以仓库中的 Swift 原生表格为实例，完整说明如何把使用 `RCTViewManager` 和旧 Bridge 的 React Native 原生 View 迁移为 Fabric Native Component。

本文会明确区分手写代码、Codegen 自动生成代码和构建产物，并说明生成命令、Props 和事件链路、迁移顺序、性能问题与常见错误。迁移前的方案讨论保存在 [legacy-to-new-architecture-overview.md](legacy-to-new-architecture-overview.md)。当前实施采用方案 A：继续使用一个完整 `config` 对象，并保留 `onCellPress`。

## 目录

- [一、迁移结果](#一迁移结果)
- [二、旧架构与新架构对照](#二旧架构与新架构对照)
- [三、哪些文件手写，哪些自动生成](#三哪些文件手写哪些自动生成)
- [四、开启新架构与配置 Codegen](#四开启新架构与配置-codegen)
- [五、手写 TypeScript Spec](#五手写-typescript-spec)
- [六、运行 Codegen 并理解生成代码](#六运行-codegen-并理解生成代码)
- [七、保持原有 RN 公共 API](#七保持原有-rn-公共-api)
- [八、把 Swift View 改成纯原生组件](#八把-swift-view-改成纯原生组件)
- [九、手写 Objective-C++ Fabric 适配层](#九手写-objective-c-fabric-适配层)
- [十、onCellPress 的完整链路](#十oncellpress-的完整链路)
- [十一、Xcode 工程与旧文件清理](#十一xcode-工程与旧文件清理)
- [十二、推荐迁移顺序](#十二推荐迁移顺序)
- [十三、构建与验证](#十三构建与验证)
- [十四、大 data/config 的更新与性能](#十四大-dataconfig-的更新与性能)
- [十五、首次渲染横向偏移 Bug](#十五首次渲染横向偏移-bug)
- [十六、常见错误与排查](#十六常见错误与排查)
- [十七、Android 如何复用 Spec](#十七android-如何复用-spec)
- [十八、迁移检查清单](#十八迁移检查清单)
- [十九、常见问题](#十九常见问题)

## 一、迁移结果

迁移后：

- 不再使用 `requireNativeComponent`；
- 不再使用 `RCTViewManager`；
- 不再使用 `RCT_EXTERN_MODULE` 和 `RCT_EXPORT_VIEW_PROPERTY`；
- 不再使用 `RCTBubblingEventBlock`；
- Props 和事件由 TypeScript Spec 声明；
- Codegen 根据 Spec 自动生成 C++ Props、EventEmitter 和 Descriptor；
- 手写 Objective-C++ View 接收生成的类型，并调用纯 Swift View；
- Swift 通过普通 delegate 报告点击，Objective-C++ 再调用 EventEmitter；
- RN 业务侧仍只使用 `data`、`config` 和 `onCellPress`。

```mermaid
flowchart TD
  A["App.tsx：data / config"] --> B["NativeSpreadsheetView.tsx：公共 API 和数据编码"]
  B --> C["SpreadsheetViewNativeComponent.ts：Fabric Spec"]
  C --> D["Codegen：Props / EventEmitter / Descriptor"]
  D --> E["RCTSpreadsheetView.mm：C++ 与 Foundation 适配"]
  E --> F["SpreadsheetContentView.swift：表格业务"]
  F --> G["SpreadsheetView + SpreadsheetCell + SnapKit"]
```

## 二、旧架构与新架构对照

旧架构由运行时名称和导出宏连接：

```text
requireNativeComponent("LegacySpreadsheetView")
    ↓
LegacySpreadsheetViewManager.m
    ↓ RCT_EXPORT_VIEW_PROPERTY
LegacySpreadsheetViewManager.swift
    ↓
LegacySpreadsheetView.swift
```

新架构由 Spec 和生成类型连接：

```text
codegenNativeComponent("RNSpreadsheetView")
    ↓
TypeScript Spec
    ↓ Codegen
C++ Props / EventEmitter / ComponentDescriptor
    ↓
RCTSpreadsheetView.mm
    ↓
SpreadsheetContentView.swift
```

| 功能             | 旧架构                     | 新架构                          |
| ---------------- | -------------------------- | ------------------------------- |
| JS 创建原生 View | `requireNativeComponent`   | `codegenNativeComponent`        |
| 接口来源         | TS 类型 + 导出宏           | Codegen Spec                    |
| iOS View 管理    | `RCTViewManager`           | `RCTViewComponentView`          |
| Props 导出       | `RCT_EXPORT_VIEW_PROPERTY` | `updateProps` + 生成 Props      |
| 原生事件         | `RCTBubblingEventBlock`    | 生成 EventEmitter               |
| 注册方式         | Manager 名称               | Component Provider + Descriptor |
| View 主动命令    | UIManager command          | Fabric Native Commands          |
| 非 UI 原生方法   | Native Module              | Turbo Native Module             |

表格是一个 `UIView`，迁移目标是 Fabric Native Component，而不是 TurboModule。

## 三、哪些文件手写，哪些自动生成

### 3.1 必须手写并提交

| 文件                                                    | 职责                                  |
| ------------------------------------------------------- | ------------------------------------- |
| `specs/SpreadsheetViewNativeComponent.ts`               | 声明 Fabric 表格 Props 和事件         |
| `specs/GreetingViewNativeComponent.ts`                  | 声明 Greeting View Props 和事件       |
| `src/NativeSpreadsheetView.tsx`                         | 保持业务 API，编码/解码 Cell 值       |
| `ios/LegacyNativeViewDemo/RCTSpreadsheetView.h`         | 声明 Fabric ComponentView             |
| `ios/LegacyNativeViewDemo/RCTSpreadsheetView.mm`        | Props 转换、Swift View 创建、事件发送 |
| `ios/LegacyNativeViewDemo/SpreadsheetContentView.swift` | 纯 Swift 表格业务                     |
| `ios/LegacyNativeViewDemo/SpreadsheetCell.swift`        | SpreadsheetView Cell 和 SnapKit 布局  |
| `package.json`                                          | `codegenConfig` 和组件映射            |
| `ios/Podfile`                                           | 开启 iOS 新架构                       |
| `android/gradle.properties`                             | 开启 Android 新架构                   |
| `ios/LegacyNativeViewDemo.xcodeproj/project.pbxproj`    | 把手写原生文件加入 Target             |
| `ios/LegacyNativeViewDemo/Info.plist`                   | 本工程的新架构运行配置                |
| `ios/Podfile.lock`                                      | CocoaPods 依赖锁文件                  |

**`RCTSpreadsheetView.h` 和 `RCTSpreadsheetView.mm` 不是自动生成的。**

它们引用 Codegen 生成类型，但转换逻辑必须手写。Codegen 不知道怎样把 C++ 二维数组转换成 Swift 数据，也不知道如何创建 SpreadsheetView、应用 SnapKit 或处理业务点击。

### 3.2 Codegen 自动生成，禁止手改

本项目生成目录：

```text
ios/build/generated/ios/
├── RCTAppDependencyProvider.h/.mm
├── RCTThirdPartyComponentsProvider.h/.mm
├── ReactAppDependencyProvider.podspec
├── ReactCodegen.podspec
└── react/renderer/components/LegacyNativeViewDemoSpec/
    ├── ComponentDescriptors.cpp/.h
    ├── EventEmitters.cpp/.h
    ├── Props.cpp/.h
    ├── RCTComponentViewHelpers.h
    ├── ShadowNodes.cpp/.h
    └── States.cpp/.h
```

这些文件含有 `@generated` 注释。不要修改或提交，因为它们会在下一次 Codegen/`pod install` 时被覆盖，而且 `ios/build/` 已被 `.gitignore` 忽略。生成结果不正确时，应修改 Spec 或 `package.json` 后重新生成。

### 3.3 Swift 编译器自动生成

`RCTSpreadsheetView.mm` 导入：

```objc
#import "LegacyNativeViewDemo-Swift.h"
```

这个兼容头由 Xcode 根据 Target 内的 Swift 代码自动生成，不需要在仓库创建，也不要提交。Swift 类、协议和方法需要用 `@objc` 暴露，并加入同一个 Target，才会出现在这个头中。

### 3.4 依赖与构建产物

| 路径                                    | 生成者              | 是否提交                    |
| --------------------------------------- | ------------------- | --------------------------- |
| `ios/Pods/`                             | CocoaPods           | 否                          |
| `ios/build/generated/`                  | Codegen             | 否                          |
| `DerivedData/`                          | Xcode               | 否                          |
| `node_modules/`                         | npm                 | 否                          |
| `ios/Podfile.lock`                      | CocoaPods           | 是                          |
| `ios/LegacyNativeViewDemo.xcworkspace/` | CocoaPods Workspace | 本项目已跟踪 workspace 配置 |

## 四、开启新架构与配置 Codegen

### 4.1 iOS 开关

`ios/Podfile`：

```ruby
ENV['RCT_NEW_ARCH_ENABLED'] = '1'
```

`ios/LegacyNativeViewDemo/Info.plist`：

```xml
<key>RCTNewArchEnabled</key>
<true/>
```

修改后执行：

```sh
cd ios
bundle exec pod install
cd ..
```

### 4.2 Android 开关

`android/gradle.properties`：

```properties
newArchEnabled=true
```

开关为 `true` 不代表 Android 已经实现了自定义表格。当前仓库只有 iOS 原生实现。

### 4.3 `package.json` Codegen 配置

```json
{
  "codegenConfig": {
    "name": "LegacyNativeViewDemoSpec",
    "type": "components",
    "jsSrcsDir": "specs",
    "ios": {
      "componentProvider": {
        "RNSpreadsheetView": "RCTSpreadsheetView",
        "RNGreetingView": "RCTGreetingView"
      }
    }
  }
}
```

| 字段                | 作用                          |
| ------------------- | ----------------------------- |
| `name`              | 生成命名空间和 include 目录名 |
| `type: components`  | 生成 Fabric Components        |
| `jsSrcsDir`         | Codegen 扫描 Spec 的目录      |
| `componentProvider` | JS 组件名映射到 iOS 类名      |

三处名称必须一致：

```text
codegenNativeComponent("RNSpreadsheetView")
             ↕
componentProvider 的 RNSpreadsheetView key
             ↓
RCTSpreadsheetView Objective-C class
```

Codegen 会据此在 `RCTThirdPartyComponentsProvider.mm` 生成注册映射。

## 五、手写 TypeScript Spec

Spec 是新架构接口的唯一事实来源，必须使用 Codegen 支持的确定类型。

### 5.1 config

```ts
export type NativeSpreadsheetConfig = Readonly<{
  rowCount: CodegenTypes.Int32;
  columnCount: CodegenTypes.Int32;
  defaultRowHeight?: CodegenTypes.WithDefault<CodegenTypes.Float, 52>;
  defaultColumnWidth?: CodegenTypes.WithDefault<CodegenTypes.Float, 120>;
  rowHeights?: ReadonlyArray<CodegenTypes.Float>;
  columnWidths?: ReadonlyArray<CodegenTypes.Float>;
  frozenRows?: CodegenTypes.WithDefault<CodegenTypes.Int32, 1>;
  frozenColumns?: CodegenTypes.WithDefault<CodegenTypes.Int32, 0>;
  headerRows?: CodegenTypes.WithDefault<CodegenTypes.Int32, 1>;
  headerColumns?: CodegenTypes.WithDefault<CodegenTypes.Int32, 0>;
  allowsSelection?: CodegenTypes.WithDefault<boolean, true>;
  fontSize?: CodegenTypes.WithDefault<CodegenTypes.Float, 15>;
  gridWidth?: CodegenTypes.WithDefault<CodegenTypes.Float, 1>;
  textColor?: CodegenTypes.WithDefault<string, '#172033'>;
  cellBackgroundColor?: CodegenTypes.WithDefault<string, '#FFFFFF'>;
  headerBackgroundColor?: CodegenTypes.WithDefault<string, '#E8EEFF'>;
  selectedBackgroundColor?: CodegenTypes.WithDefault<string, '#C9D7FF'>;
  gridColor?: CodegenTypes.WithDefault<string, '#D7DCE5'>;
}>;
```

不能只写 `object` 或 `NSDictionary`。Codegen 需要预先知道每个字段和类型，才能生成 `RNSpreadsheetViewConfigStruct`。

### 5.2 二维 data

业务 API 接受 `string | number | boolean | null`。为稳定支持二维数组，Spec 最内层使用固定对象：

```ts
export type NativeSpreadsheetCell = Readonly<{
  value: string;
  valueType: string;
}>;

data: ReadonlyArray<ReadonlyArray<NativeSpreadsheetCell>>;
```

| 业务值   | `value`  | `valueType` |
| -------- | -------- | ----------- |
| `'文字'` | `'文字'` | `string`    |
| `42`     | `'42'`   | `number`    |
| `true`   | `'true'` | `boolean`   |
| `null`   | `''`     | `null`      |

### 5.3 onCellPress

```ts
export type NativeCellPressEvent = Readonly<{
  row: CodegenTypes.Int32;
  column: CodegenTypes.Int32;
  value: string;
  valueType: string;
}>;

export interface NativeProps extends ViewProps {
  data: ReadonlyArray<ReadonlyArray<NativeSpreadsheetCell>>;
  config: NativeSpreadsheetConfig;
  onCellPress?: CodegenTypes.BubblingEventHandler<NativeCellPressEvent> | null;
}
```

继承 `ViewProps` 后，组件才能正常接收 `style` 等 View 属性。

### 5.4 声明组件

```ts
export default codegenNativeComponent<NativeProps>(
  'RNSpreadsheetView',
) as HostComponent<NativeProps>;
```

## 六、运行 Codegen 并理解生成代码

### 6.1 自动生成

通常通过 CocoaPods 触发：

```sh
cd ios
bundle exec pod install
cd ..
```

Pod 脚本读取 `package.json.codegenConfig`、扫描 `specs`、生成 C++/Objective-C++ 接口和 Provider，并让产物参与 Pods 编译。

### 6.2 手动生成和检查

```sh
npx react-native codegen --platform ios
```

详细日志：

```sh
npx react-native codegen --platform ios --verbose
```

显式指定路径：

```sh
npx react-native codegen \
  --path . \
  --platform ios \
  --outputPath ios/build/generated
```

手动命令适合验证 Spec；更新 CocoaPods 集成时仍需执行 `pod install`。

### 6.3 Spec 与生成类型的对应关系

| Spec                      | 生成类型                               | 用途                     |
| ------------------------- | -------------------------------------- | ------------------------ |
| `NativeSpreadsheetCell`   | `RNSpreadsheetViewDataStruct`          | 读取 Cell 数据           |
| `NativeSpreadsheetConfig` | `RNSpreadsheetViewConfigStruct`        | 读取表格配置             |
| `NativeProps`             | `RNSpreadsheetViewProps`               | `updateProps` 获取 Props |
| `onCellPress`             | `RNSpreadsheetViewEventEmitter`        | 发送 Cell 点击           |
| 组件声明                  | `RNSpreadsheetViewComponentDescriptor` | 注册 Fabric 组件         |
| 组件 Spec                 | `RCTRNSpreadsheetViewViewProtocol`     | iOS View Protocol        |

因为 Codegen name 是 `LegacyNativeViewDemoSpec`，`.mm` 使用：

```objc
#import <react/renderer/components/LegacyNativeViewDemoSpec/ComponentDescriptors.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/EventEmitters.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/Props.h>
#import <react/renderer/components/LegacyNativeViewDemoSpec/RCTComponentViewHelpers.h>
```

修改 Codegen name 后，这些 include 路径也要同步修改。

## 七、保持原有 RN 公共 API

不要让业务页面感知 Codegen 内部限制。`src/NativeSpreadsheetView.tsx` 继续暴露：

```ts
export interface NativeSpreadsheetViewProps extends ViewProps {
  data: SpreadsheetCellValue[][];
  config: SpreadsheetConfig;
  onCellPress?: (event: { nativeEvent: SpreadsheetCellPressEvent }) => void;
}
```

### 7.1 编码 Cell

```ts
function encodeCell(value: SpreadsheetCellValue): NativeSpreadsheetCell {
  if (value === null) {
    return { value: '', valueType: 'null' };
  }
  return { value: String(value), valueType: typeof value };
}

const nativeData = useMemo(() => data.map(row => row.map(encodeCell)), [data]);
```

只要调用方保持 `data` 引用稳定，普通 React 重渲染就不会反复编码整个二维数组。

### 7.2 解码点击值

```ts
function decodeCell(event: NativeCellPressEvent): SpreadsheetCellValue {
  switch (event.valueType) {
    case 'null':
      return null;
    case 'number':
      return Number(event.value);
    case 'boolean':
      return event.value === 'true';
    default:
      return event.value;
  }
}
```

业务页面最终仍收到 `string | number | boolean | null`。

## 八、把 Swift View 改成纯原生组件

旧 Swift View 同时处理 React Props、事件和 SpreadsheetView。迁移后拆成：

1. `SpreadsheetContentView.swift`：表格业务；
2. `RCTSpreadsheetView.mm`：Fabric 与类型转换；
3. `NativeSpreadsheetView.tsx`：RN 公共 API。

Swift 不再 `import React`，只提供 Foundation 更新入口：

```swift
@objc(updateWithData:config:)
func update(data: NSArray, config: NSDictionary) {
  // 保存数据和配置，安排刷新
}
```

以下业务逻辑可直接保留：

- SpreadsheetView DataSource/Delegate；
- 行数、列数、行高、列宽；
- 冻结行列；
- 表头样式和选中样式；
- Cell 注册与复用；
- SnapKit 约束。

Cell 仍用 SnapKit：

```swift
titleLabel.snp.makeConstraints { make in
  make.edges.equalToSuperview().inset(8)
}
```

点击不再直接调用 `RCTBubblingEventBlock`，而是普通 Swift delegate：

```swift
@objc protocol SpreadsheetContentViewDelegate: AnyObject {
  func spreadsheetContentView(
    _ view: SpreadsheetContentView,
    didPressRow row: Int,
    column: Int,
    value: String,
    valueType: String
  )
}
```

## 九、手写 Objective-C++ Fabric 适配层

### 9.1 为什么是 `.mm`

生成 Props/EventEmitter 是 C++ 类型，而 Swift 暴露的是 Objective-C 接口。适配文件要同时使用两种语言，所以必须是 Objective-C++ 的 `.mm`，不能是 `.m`。

### 9.2 Header

```objc
#import <React/RCTViewComponentView.h>

@interface RCTSpreadsheetView : RCTViewComponentView
@end
```

Header 和实现都必须手写。

### 9.3 实现生成 Protocol

```objc
@interface RCTSpreadsheetView ()
    <RCTRNSpreadsheetViewViewProtocol, SpreadsheetContentViewDelegate>
@end
```

- `RCTRNSpreadsheetViewViewProtocol`：Codegen 自动生成；
- `SpreadsheetContentViewDelegate`：Swift 手写。

### 9.4 创建 Swift View 与布局

```objc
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
```

Yoga/Fabric 决定外层尺寸；包装层让 Swift View 填满 bounds；Swift 内部再用 SnapKit 布局 SpreadsheetView。

### 9.5 接收 Props

```objc
- (void)updateProps:(Props::Shared const &)props
           oldProps:(Props::Shared const &)oldProps
{
  const auto &newViewProps =
      *std::static_pointer_cast<RNSpreadsheetViewProps const>(props);

  [_spreadsheetView updateWithData:DataFromProps(newViewProps.data)
                            config:ConfigFromProps(newViewProps.config)];

  [super updateProps:props oldProps:oldProps];
}
```

`RNSpreadsheetViewProps` 自动生成；`DataFromProps`、`ConfigFromProps` 和 `updateProps` 实现均为手写。

### 9.6 数据转换

二维 C++ vector 转成 Swift 可读的 `NSArray`：

```objc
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
```

Config Struct 转成 `NSDictionary`：

```objc
return @{
  @"rowCount" : @(config.rowCount),
  @"columnCount" : @(config.columnCount),
  @"rowHeights" : NumbersFromCpp(config.rowHeights),
  @"columnWidths" : NumbersFromCpp(config.columnWidths),
  @"frozenRows" : @(config.frozenRows),
  @"frozenColumns" : @(config.frozenColumns),
  // 其余字段同理
};
```

大型项目也可以在该层构造专门的 Swift Model，而不是继续使用 `NSDictionary`。

### 9.7 注册 Descriptor

```objc
+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<
      RNSpreadsheetViewComponentDescriptor>();
}
```

## 十、onCellPress 的完整链路

```text
SpreadsheetView Cell 点击
    ↓ didSelectItemAt
SpreadsheetContentView
    ↓ Swift delegate
RCTSpreadsheetView.mm
    ↓ RNSpreadsheetViewEventEmitter.onCellPress
Fabric / JSI
    ↓
NativeSpreadsheetView.tsx
    ↓ valueType 解码
App.tsx onCellPress
```

Objective-C++ 发送生成事件：

```objc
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
```

最终 RN 收到：

```ts
{
  row: number;
  column: number;
  value: string | number | boolean | null;
}
```

迁移没有遗漏 `onCellPress`，也没有把所有点击值永久变成字符串。

## 十一、Xcode 工程与旧文件清理

必须加入 `LegacyNativeViewDemo` Target Membership：

```text
GreetingContentView.swift
RCTGreetingView.mm
SpreadsheetCell.swift
SpreadsheetContentView.swift
RCTSpreadsheetView.mm
```

Header 只需文件引用，不进入 Compile Sources。

只复制文件但不加入 Target 会导致 Swift 类型不进入 `*-Swift.h`、`.mm` 不参与编译或链接时找不到 ComponentView。

迁移后删除旧桥接：

```text
LegacyGreetingViewManager.m
LegacyGreetingViewManager.swift
LegacySpreadsheetViewManager.m
LegacySpreadsheetViewManager.swift
```

旧 Swift 文件替换关系：

```text
LegacyGreetingView.swift       → GreetingContentView.swift
LegacySpreadsheetView.swift    → SpreadsheetContentView.swift
LegacySpreadsheetCell.swift    → SpreadsheetCell.swift
```

还要从 Xcode File Reference 和 Compile Sources 中删除旧引用。

## 十二、推荐迁移顺序

1. 记录旧组件名、Props、事件、命令和默认值；
2. 为旧行为增加基本测试或截图基线；
3. 把 Swift 业务从 React 类型和 Manager 中剥离；
4. 开启新架构开关；
5. 添加 `codegenConfig`；
6. 创建 `*NativeComponent.ts` Spec；
7. 用确定类型表达 `data`、`config` 和事件；
8. 运行 Codegen，检查生成类型名称；
9. 手写 `RCT...View.h/.mm`；
10. 在 `.mm` 完成 C++ 到 Swift/Foundation 转换；
11. 使用生成 EventEmitter 回传事件；
12. 将源文件加入 Xcode Target；
13. 执行 `pod install`；
14. 使用 RN 包装层保持旧业务 API；
15. 删除旧 Manager 和导出宏；
16. 运行 TypeScript、Lint、Jest 和 iOS 构建；
17. 验证首屏、滚动、冻结行列和 Cell 点击；
18. 最后再做增量更新等性能优化。

建议第一版只改变桥接方式，不重写 SpreadsheetView 业务，这样问题更容易定位。

## 十三、构建与验证

### 13.1 安装与生成

```sh
npm install
cd ios
bundle install
bundle exec pod install
cd ..
```

### 13.2 静态检查和测试

```sh
npx tsc --noEmit
npm run lint
npm test -- --runInBand --no-watchman
```

`NativeSpreadsheetView.test.tsx` 验证混合 Cell 值的编码，以及 `onCellPress` 对 string/number/boolean/null 的恢复。

### 13.3 iOS 构建

```sh
xcodebuild \
  -workspace ios/LegacyNativeViewDemo.xcworkspace \
  -scheme LegacyNativeViewDemo \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

也可以执行 `npm run ios`，或使用 Xcode 打开 `.xcworkspace`。不要用 `.xcodeproj` 运行包含 CocoaPods 的工程。

### 13.4 功能检查

- 首帧是否从最左侧显示；
- 横向和纵向滚动是否正常；
- 冻结行列是否正常；
- 行列数、行高、列宽是否生效；
- 配色、字号、选中状态是否正确；
- 点击不同类型 Cell 是否正确回传；
- RN 更新 `data/config` 后是否刷新；
- 页面重新进入后是否正常。

## 十四、大 data/config 的更新与性能

Fabric 能形成新的 Props，但不会自动理解业务语义。它不知道字号变化只需刷新 Cell，或行高变化必须重算布局，这些策略仍需业务代码实现。

当前方案的更新过程：

1. RN 创建新的 `data/config`；
2. Fabric 解析成 C++ Props；
3. `.mm` 转换成 `NSArray/NSDictionary`；
4. Swift 保存数据并 `reloadData()`；
5. SpreadsheetView 重新计算行列。

这与旧架构中属性 `didSet` 后全量解析和 reload 的行为接近。新架构多了强类型 C++ 到 Foundation 转换，但不表示一定会明显变慢。真正可能耗时的是大二维数组编码、深层转换、行列重算和全量 Cell 刷新。

推荐先保证兼容，再根据 Instruments 和真实数据优化：

- RN 使用 `useMemo` 保持 data/config 引用稳定；
- `.mm` 比较 `newProps` 与 `oldProps`，未变化时跳过转换；
- 内部把 config 转成 layout/style/interaction Model；
- Swift 做配置 diff，仅行高/列宽变化时重建布局；
- 字号和颜色变化只刷新可见 Cell；
- 必要时增加 `dataVersion`、局部更新命令或原生缓存。

iOS 和 Android 共用一个 Spec，不妨碍两端内部采用不同 Model。通常无需为了拆 config 再增加一个可见 RN View；在原生更新入口内部拆分即可。

## 十五、首次渲染横向偏移 Bug

迁移后曾出现：App 首次打开时表格自动偏到右侧，冻结的“姓名”列仍在，但“部门”列只剩窄缝，无法向左恢复。

原因是 Fabric 可能先下发 Props，再给 View 最终尺寸。如果尺寸仍为零或未稳定时立即 `reloadData()`，SpreadsheetView 会用错误 frame 计算滚动内容，Auto Layout 后又保留错误 `contentOffset`。

修复方式是收到 Props 后只标记刷新：

```swift
self.reloadPending = true
self.setNeedsLayout()
```

等 `layoutSubviews` 中尺寸有效后再 reload：

```swift
guard reloadPending,
      bounds.width > 0,
      bounds.height > 0,
      table.bounds.width > 0,
      table.bounds.height > 0 else {
  return
}

reloadPending = false
table.reloadData()
```

仅首次有效刷新归零：

```swift
if !hasCompletedInitialReload {
  hasCompletedInitialReload = true
  table.contentOffset = .zero
}
```

后续数据更新不会强制重置用户当前滚动位置。这个问题说明 Fabric 迁移还要关注 Props 下发与原生布局的时序。

## 十六、常见错误与排查

### 找不到生成 Header

例如：

```text
'react/renderer/components/LegacyNativeViewDemoSpec/Props.h' file not found
```

检查 Codegen name、Spec 目录、`pod install` 是否执行、是否打开 `.xcworkspace`；必要时清理 DerivedData。

### Codegen 没扫描到组件

确认 Spec 文件名包含 `NativeComponent`，位于 `jsSrcsDir`，并调用 `codegenNativeComponent`。

### 运行时找不到 RNSpreadsheetView

检查 Spec 组件名、`componentProvider` key、`RCTSpreadsheetView` class 三者是否一致，并检查生成的 `RCTThirdPartyComponentsProvider.mm`。

### Objective-C++ 找不到 Swift 类型

检查 Swift 类/方法是否有 `@objc`，Swift 文件是否加入同一 Target，import 是否为正确的 `ProductModuleName-Swift.h`。

### `.m` 出现 C++ 语法错误

实现文件必须改成 `.mm`，并确认 Xcode File Type 为 Objective-C++ Source。

### 修改生成文件后丢失

这是正常行为。把修改移到 Spec 或手写 `.mm`，然后重新 Codegen。

### Spec 变更后原生类型没更新

```sh
npx react-native codegen --platform ios
cd ios
bundle exec pod install
cd ..
```

仍异常时清理 DerivedData。

### 表格显示但点击不回传

依次检查 SpreadsheetView delegate、Swift View delegate、Spec 的 `onCellPress`、`.mm` 的 `_eventEmitter` 调用，以及 RN 包装层是否传入 handler。

## 十七、Android 如何复用 Spec

相同的 `SpreadsheetViewNativeComponent.ts` 可以同时服务 iOS 和 Android，RN 对外继续保持 `data + config + onCellPress`。

Android 仍需实现 Fabric ViewManager/原生 View，在 Kotlin/Java 层接收生成 Props、转换 Model、发送生成事件，并保持与 iOS 一致的默认值和下标约定。

接口合同跨平台共用，不要求内部实现相同。iOS 可以使用 Swift Model，Android 可以使用 Kotlin data class。当前仓库没有 Android 自定义表格实现，在 Android 页面渲染该组件仍会失败。

## 十八、迁移检查清单

### 配置与 Codegen

- [ ] iOS 新架构已开启；
- [ ] `package.json` 已配置 `codegenConfig`；
- [ ] Component Provider 名称与 Spec 一致；
- [ ] Spec 文件名符合 `*NativeComponent.ts`；
- [ ] Props 使用 Codegen 支持的类型；
- [ ] 默认值使用 `WithDefault`；
- [ ] 生成目录存在 Props/EventEmitter/Descriptor；
- [ ] 没有手改或提交 `ios/build/generated`。

### iOS 手写实现

- [ ] `RCTSpreadsheetView.h/.mm` 已手写；
- [ ] `.mm` 继承 `RCTViewComponentView`；
- [ ] `.mm` 实现生成 View Protocol；
- [ ] `updateProps` 使用生成 Props；
- [ ] Swift View 不再依赖 React；
- [ ] 点击通过 delegate 传到 EventEmitter；
- [ ] Component Descriptor 已注册；
- [ ] 原生文件已加入 Xcode Target。

### 清理与验证

- [ ] 已删除旧 `RCTViewManager` 和导出宏；
- [ ] RN 不再使用 `requireNativeComponent`；
- [ ] TypeScript、Lint、Jest 通过；
- [ ] iOS 新架构构建通过；
- [ ] 首屏、滚动、冻结行列和 Cell 点击已验证。

## 十九、常见问题

### `RCTSpreadsheetView.h/.mm` 是自动生成的吗？

不是。它们是必须手写和维护的 Fabric 到 Swift 适配层。自动生成的是它们引用的 Props、EventEmitter、Descriptor 和 View Protocol。

### 为什么看起来比旧架构代码多？

旧架构用宏和运行时行为隐藏了连接过程；新架构把接口合同、类型转换和事件发送显式化。初始样板更多，但接口可在编译期检查。

### 一个大 config 必须拆成很多 Props 吗？

不必须。本项目的强类型嵌套 `config` 可以正常 Codegen。是否拆分应由更新频率、性能测量和跨平台 API 稳定性决定。

### 每次创建新 data 都会重新解析吗？

按当前实现会。RN 编码 data、Fabric 形成 Props、`.mm` 转换、Swift reload，这与旧实现每次 data 变化后全量 reload 接近。

### 新架构一定比旧架构慢吗？

不一定。当前业务仍有二维转换和全量刷新，必须用真实大数据和 Instruments 测量，不能仅按代码层数判断。

### iOS 是否要额外套一层 View 拆 config？

通常不用。保留一个 RN config，在 Objective-C++ 或 Swift 更新入口转换成 `LayoutConfig`、`StyleConfig`、`InteractionConfig` 等内部 Model，然后按 diff 刷新即可。

### 普通 native 方法也用 Fabric 吗？

和 UIView 绑定的属性、事件、命令使用 Fabric；与 View 无关的普通原生能力应迁移为 Turbo Native Module。

### RN 主动滚动到某个 Cell 怎么实现？

在 Spec 增加 Fabric Native Commands，让 `RCTSpreadsheetView` 把命令转给 Swift View，不再使用旧 UIManager command。
