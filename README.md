# LegacyNativeViewDemo

这是一个 React Native 0.80.3 **新架构** iOS 示例，演示如何使用 Fabric 和 Codegen 将 Swift `UIView` 暴露给 React Native。

项目包含两个 Fabric Native Component：

- `RNSpreadsheetView`：由 SpreadsheetView 渲染、使用 SnapKit 布局 Cell 的 Swift 原生表格；
- `RNGreetingView`：简单的 Swift 原生交互 View。

## 表格数据流

```text
React Native data + config
        ↓
SpreadsheetViewNativeComponent.ts
        ↓ Codegen
C++ Props / EventEmitter / ComponentDescriptor
        ↓
RCTSpreadsheetView.mm
        ↓
SpreadsheetContentView.swift
        ↓
SpreadsheetView + SnapKit
```

`config` 采用单一对象形式（方案 A），支持行列数、行列尺寸、冻结行列、表头范围、选择开关、字体、网格和配色。

点击 Cell 后，Swift 通过 Objective-C++ Fabric 包装层调用 Codegen 生成的 `onCellPress` EventEmitter，React Native 收到：

```ts
{
  row: number;
  column: number;
  value: string | number | boolean | null;
}
```

## 关键文件

- `specs/SpreadsheetViewNativeComponent.ts`：表格 Fabric Props 与事件 Spec；
- `specs/GreetingViewNativeComponent.ts`：Greeting Fabric Spec；
- `src/NativeSpreadsheetView.tsx`：保持原有公共 API，并适配 Codegen 数据类型；
- `ios/LegacyNativeViewDemo/RCTSpreadsheetView.mm`：C++ Props、Swift 数据与 Fabric EventEmitter 的适配层；
- `ios/LegacyNativeViewDemo/SpreadsheetContentView.swift`：纯 Swift 表格实现；
- `ios/LegacyNativeViewDemo/SpreadsheetCell.swift`：使用 SnapKit 布局的原生 Cell；
- `package.json`：`codegenConfig` 和 Fabric Component Provider 映射；
- `ios/Podfile`：通过 `RCT_NEW_ARCH_ENABLED=1` 开启 iOS 新架构。

完整迁移说明见：

- [迁移前设计说明](doc/legacy-to-new-architecture-overview.md)
- [新架构迁移实施说明](doc/new-architecture-implementation.md)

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

> 当前自定义 Fabric 组件实现仅包含 iOS。Android 已开启 React Native 新架构，但尚未实现对应的 Android 原生表格组件。
