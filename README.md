# LegacyNativeViewDemo

这是一个 React Native 0.80.3 **旧架构**示例，演示如何使用旧 Bridge 把 Swift `UIView` 暴露给 JavaScript。项目还包含一个由 `SpreadsheetView` 渲染、使用 SnapKit 布局 Cell 的原生表格。

## 示例的数据流

```text
JavaScript title prop
        ↓
requireNativeComponent("LegacyGreetingView")
        ↓
Objective-C RCT_EXPORT_VIEW_PROPERTY
        ↓
Swift LegacyGreetingView.title

Swift button tap
        ↓
RCTBubblingEventBlock onPress
        ↓
JavaScript event.nativeEvent.count
```

Swift 本身不能展开 React Native 的 Objective-C 导出宏，所以这里保留了一个很小的 `.m` 文件作为导出层；View 和 ViewManager 的实际实现仍然都是 Swift。

## 关键文件

- `src/NativeGreetingView.tsx`：JS/TS 原生组件声明。
- `ios/LegacyNativeViewDemo/LegacyGreetingView.swift`：普通 Swift `UIView`。
- `ios/LegacyNativeViewDemo/LegacyGreetingViewManager.swift`：旧架构 `RCTViewManager`。
- `ios/LegacyNativeViewDemo/LegacyGreetingViewManager.m`：向 Bridge 导出属性和事件。
- `src/NativeSpreadsheetView.tsx`：RN 表格数据、配置与点击事件类型。
- `ios/LegacyNativeViewDemo/LegacySpreadsheetView.swift`：SpreadsheetView 数据源、配置和点击回调。
- `ios/LegacyNativeViewDemo/LegacySpreadsheetCell.swift`：使用 SnapKit 布局文字的原生 Cell。
- `ios/LegacyNativeViewDemo/LegacySpreadsheetViewManager.m`：旧架构表格导出层。
- `ios/Podfile`：通过 `RCT_NEW_ARCH_ENABLED=0` 明确关闭 iOS 新架构。
- `android/gradle.properties`：通过 `newArchEnabled=false` 关闭 Android 新架构。

## 运行 iOS

```sh
npm install
cd ios
bundle exec pod install
cd ..
npm start
```

另开一个终端：

```sh
npm run ios
```

也可以使用 Xcode 打开 `ios/LegacyNativeViewDemo.xcworkspace` 后运行。

> 这个项目故意停留在旧架构，仅用于理解旧代码和练习迁移。生产项目应迁移到 Fabric、Codegen 和新架构。

## 表格 RN 接口

`data` 是二维数组；`config` 支持行列数、默认/单独行列尺寸、冻结行列、表头范围、选择开关、字体、网格和配色。点击 Cell 后，`onCellPress` 返回：

```ts
{
  row: number;
  column: number;
  value: string | number | boolean | null;
}
```
