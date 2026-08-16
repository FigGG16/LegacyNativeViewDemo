# React Native 原生表格组件迁移新架构概览

> 文档状态：迁移前设计说明
> 当前项目：React Native 0.80.3，使用旧架构
> 原生平台：iOS
> 原生实现：Swift、SpreadsheetView、SnapKit

本文记录当前 `LegacySpreadsheetView` 从 React Native 旧架构迁移到新架构的大致方案。本文只描述架构和改造方向，暂不包含具体实现代码。完成新架构迁移后，将另外编写一篇实施文档，不覆盖本文。

React Native 0.76 起默认启用新架构；React Native 0.80 已正式冻结旧架构。因此，本项目后续需要将自定义原生表格组件迁移为 Fabric Native Component。

参考资料：

- [React Native 0.80 发布说明](https://reactnative.dev/blog/2025/06/12/react-native-0.80)
- [Fabric Native Component 官方文档](https://reactnative.dev/docs/0.80/fabric-native-components-introduction)
- [Codegen 官方说明](https://reactnative.dev/docs/the-new-architecture/what-is-codegen)

## 一、整体结构如何变化

当前旧架构的调用链如下：

```text
React Native JSX
    ↓ requireNativeComponent
LegacySpreadsheetViewManager.m
    ↓ RCT_EXPORT_VIEW_PROPERTY
LegacySpreadsheetViewManager.swift
    ↓ 创建 UIView
LegacySpreadsheetView.swift
    ↓
SpreadsheetView + SnapKit
```

迁移到新架构后的调用链如下：

```text
React Native JSX
    ↓ codegenNativeComponent
TypeScript 组件规范 Spec
    ↓ Codegen 自动生成
C++ Props / EventEmitter / ComponentDescriptor
    ↓
Objective-C++ Fabric 适配层（.mm）
    ↓
Swift 表格 UIView
    ↓
SpreadsheetView + SnapKit
```

核心变化如下：

- Swift 表格业务代码大部分可以保留。
- SpreadsheetView 和 SnapKit 不需要因为 React Native 新架构而重写。
- 原来的 Objective-C `.m` 加 Swift `RCTViewManager` 桥接层将被替换。
- 项目会增加 TypeScript Codegen Spec。
- iOS 会增加一个 Objective-C++ Fabric 组件包装层。

官方 Fabric 组件采用同样的基本流程：先定义 TypeScript 或 Flow Spec，再由 Codegen 生成 C++ 和 Objective-C++ 接口，最后由原生组件实现 `RCTViewComponentView`。

## 二、JavaScript/TypeScript 层的变化

当前旧架构使用：

```ts
requireNativeComponent<NativeSpreadsheetViewProps>(
  'LegacySpreadsheetView',
);
```

新架构会改成类似：

```ts
codegenNativeComponent<NativeProps>(
  'NativeSpreadsheetView',
);
```

Spec 文件名必须符合 Codegen 约定，例如：

```text
specs/SpreadsheetViewNativeComponent.ts
```

这个文件不只是普通的 TypeScript 类型声明，而是 React Native 与原生实现之间的接口合同。它会正式声明：

- 表格数据；
- 行数和列数；
- 行高和列宽；
- 冻结行和冻结列；
- 颜色和字号；
- `onCellPress` 点击事件；
- 后续可能增加的原生组件命令。

Codegen 根据 Spec 自动生成：

- C++ Props 类型；
- Objective-C++ 接口；
- EventEmitter；
- ComponentDescriptor；
- Props 更新所需的类型和辅助代码。

因此，新架构的数据接口比旧架构更加明确，类型约束也更强。

## 三、现有数据结构需要调整

当前单元格数据类型为：

```ts
type SpreadsheetCellValue =
  string | number | boolean | null;
```

旧架构可以比较宽松地接收这种数据，但 Codegen 支持的类型范围更严格。迁移时建议将单元格改成固定结构，例如：

```ts
type CellData = {
  text: string;
  value?: string;
};
```

学习阶段也可以先规定所有表格内容都是字符串：

```ts
data: ReadonlyArray<ReadonlyArray<string>>;
```

这样设计的原因是：

- Codegen 不适合过于动态的混合类型；
- `string | number | boolean | null` 会让生成的 C++ 数据结构和转换代码更复杂；
- 原生表格最终展示的内容本身就是字符串；
- 如果业务需要保留原始值，可以额外传递 `value`、`type` 或 `id`。

对于当前的 `config`，可以采用下面两种方案。

### 方案 A：继续传递 config 对象

React Native 调用方式与现在接近：

```tsx
<SpreadsheetView
  data={data}
  config={config}
/>
```

优点是调用简单；缺点是 Objective-C++ 解析 Codegen 生成的嵌套结构相对复杂。

### 方案 B：将配置拆成独立 Props

例如：

```tsx
<SpreadsheetView
  data={data}
  rowCount={10}
  columnCount={5}
  rowHeights={[50, 40]}
  frozenRows={1}
  headerRows={1}
  gridWidth={1}
/>
```

学习阶段建议采用方案 B。Fabric 的 `updateProps` 可以清楚地比较每个属性是否发生变化，也更容易理解 Codegen 生成的类型。

颜色建议使用 Fabric 支持的颜色类型，而不是全部由 Swift 自行解析十六进制字符串。

## 四、Swift 表格代码如何调整

当前 `LegacySpreadsheetView.swift` 同时承担了两类职责：

1. 实现 SpreadsheetView 表格；
2. 直接处理 React Native 旧架构类型。

例如：

```swift
import React

@objc var data: NSArray
@objc var config: NSDictionary
@objc var onCellPress: RCTBubblingEventBlock?
```

迁移时建议将其改造成纯 Swift UIView，例如：

```text
SpreadsheetContentView.swift
```

这个 Swift View 只负责：

- 保存表格数据；
- 配置 SpreadsheetView；
- 创建和渲染 Cell；
- 使用 SnapKit 布局；
- 响应 Cell 点击；
- 通过普通 Swift closure 报告点击事件。

概念上会变成：

```swift
final class SpreadsheetContentView: UIView {
    var onCellPress: ((Int, Int, String) -> Void)?

    func update(data: ..., configuration: ...) {
        // 更新表格
    }
}
```

这样 Swift 表格本身完全不需要知道 React Native 的存在。

当前以下代码大部分可以保留：

- `SpreadsheetViewDataSource`；
- `SpreadsheetViewDelegate`；
- `numberOfRows`；
- `numberOfColumns`；
- `widthForColumn`；
- `heightForRow`；
- 冻结行和冻结列；
- Cell 注册与复用；
- `LegacySpreadsheetCell`；
- SnapKit 约束；
- 表头样式和选中样式。

主要变化是输入数据模型，以及点击事件不再直接调用 `RCTBubblingEventBlock`。

## 五、Objective-C++ Fabric 适配层

新架构下，iOS 会增加类似下面的文件：

```text
RCTSpreadsheetView.h
RCTSpreadsheetView.mm
```

这个类继承：

```objc
RCTViewComponentView
```

它主要负责以下三项工作。

### 1. 创建并嵌入 Swift View

Fabric 包装层内部创建 `SpreadsheetContentView`，然后将 Swift View 放进 Fabric 组件自己的 `contentView` 中。

### 2. 接收 Props

Fabric 不再通过下面的宏逐个动态设置 Swift 属性：

```objc
RCT_EXPORT_VIEW_PROPERTY
```

Fabric 组件会收到：

```objc
updateProps:oldProps:
```

Objective-C++ 代码从这里取得 Codegen 生成的强类型 C++ Props，将它们转换成 Swift 可以使用的数据，然后调用 Swift View 的更新方法：

```swift
spreadsheetView.update(data: configuration:)
```

### 3. 发送点击事件

Swift 表格中的 Cell 被点击后，事件链路会变成：

```text
Swift Cell 点击
    ↓
Objective-C++ 包装层收到 row、column、value
    ↓
Codegen 生成的 EventEmitter
    ↓
React Native 的 onCellPress
```

因此，原来的 `RCTBubblingEventBlock` 会改成 Codegen 生成的强类型 EventEmitter。

事件结构仍然可以保持为：

```ts
{
  row: number;
  column: number;
  value: string;
}
```

## 六、哪些旧文件会被移除

以下两个旧架构桥接文件不再需要：

```text
LegacySpreadsheetViewManager.swift
LegacySpreadsheetViewManager.m
```

新架构不再依赖这些旧接口：

- `RCTViewManager`；
- `RCT_EXTERN_MODULE`；
- `RCT_EXPORT_VIEW_PROPERTY`；
- `requireNativeComponent`；
- `RCTBubblingEventBlock`。

当前 Swift 表格类不会直接删除，而是会被“去 React Native 化”，成为一个纯 Swift 内容组件。

## 七、项目配置需要调整

当前项目为了强制使用旧架构，在 iOS Podfile 中配置了：

```ruby
ENV['RCT_NEW_ARCH_ENABLED'] = '0'
```

迁移时需要：

- 删除这个关闭配置，或者显式设置为 `1`；
- 将 Android 的 `newArchEnabled` 改成 `true`；
- 在 `package.json` 中添加 `codegenConfig`；
- 在 `codegenConfig.ios.componentProvider` 中注册 Fabric 类；
- 重新执行 `pod install`，触发 Codegen；
- 检查生成的 Props、EventEmitter 和 ComponentDescriptor；
- 编译 Objective-C++ Fabric 包装层。

目前只实现了 iOS 表格，因此可以暂时不实现 Android 原生组件。但是，如果 JavaScript 在 Android 上渲染这个组件，运行时会报告找不到对应的原生组件。

## 八、普通原生方法与原生 View 的区别

迁移时需要区分原生 UI 组件和普通原生方法：

| 需求 | 旧架构 | 新架构 |
| --- | --- | --- |
| 展示原生 UIView | Native Component + ViewManager | Fabric Native Component |
| React Native 调用普通原生方法 | Native Module | Turbo Native Module |
| UIView 点击事件 | `RCTBubblingEventBlock` | Codegen EventEmitter |
| React Native 主动命令 UIView | `UIManager.dispatchViewManagerCommand` | Fabric Native Commands |

SpreadsheetView 是一个原生 UI，因此主要迁移到 Fabric，而不是 TurboModule。

如果之前的 greeting 示例只是一个 Swift UIView，也应该迁移成 Fabric Native Component。如果它还包含类似下面这种与 View 无关的调用：

```ts
NativeModules.SomeModule.doSomething();
```

那么这一部分才需要迁移成 Turbo Native Module。

## 九、推荐迁移顺序

实际开始写代码时，建议分为四步：

1. 开启新架构，确认普通 React Native 页面和第三方 Swift 库可以正常编译；
2. 建立最简单的 Fabric View，先只显示一个 Swift `UILabel`；
3. 将 SpreadsheetView 放进 Fabric View，先使用固定数据；
4. 最后接入 Codegen Props、配置数据和 `onCellPress` 事件。

采用这个顺序，每一步的错误范围都比较小，也方便理解各层分别解决什么问题。

预计 Swift 表格主体可以保留约 70%～85%。真正变化最大的部分是 React Native 桥接层以及 JavaScript、C++、Objective-C++、Swift 之间的数据类型边界。
