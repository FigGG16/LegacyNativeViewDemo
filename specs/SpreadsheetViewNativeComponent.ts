import type {
  CodegenTypes,
  HostComponent,
  ViewProps,
} from 'react-native';
import {codegenNativeComponent} from 'react-native';

export type NativeSpreadsheetCell = Readonly<{
  value: string;
  valueType: string;
}>;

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

export type NativeCellPressEvent = Readonly<{
  row: CodegenTypes.Int32;
  column: CodegenTypes.Int32;
  value: string;
  valueType: string;
}>;

export interface NativeProps extends ViewProps {
  data: ReadonlyArray<ReadonlyArray<NativeSpreadsheetCell>>;
  config: NativeSpreadsheetConfig;
  onCellPress?:
    | CodegenTypes.BubblingEventHandler<NativeCellPressEvent>
    | null;
}

export default codegenNativeComponent<NativeProps>(
  'RNSpreadsheetView',
) as HostComponent<NativeProps>;
