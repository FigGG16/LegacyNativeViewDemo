import type {HostComponent, ViewProps} from 'react-native';
import {requireNativeComponent} from 'react-native';

export type SpreadsheetCellValue = string | number | boolean | null;

export interface SpreadsheetConfig {
  rowCount: number;
  columnCount: number;
  defaultRowHeight?: number;
  defaultColumnWidth?: number;
  rowHeights?: number[];
  columnWidths?: number[];
  frozenRows?: number;
  frozenColumns?: number;
  headerRows?: number;
  headerColumns?: number;
  allowsSelection?: boolean;
  fontSize?: number;
  gridWidth?: number;
  textColor?: string;
  cellBackgroundColor?: string;
  headerBackgroundColor?: string;
  selectedBackgroundColor?: string;
  gridColor?: string;
}

export interface SpreadsheetCellPressEvent {
  row: number;
  column: number;
  value: SpreadsheetCellValue;
}

export interface NativeSpreadsheetViewProps extends ViewProps {
  data: SpreadsheetCellValue[][];
  config: SpreadsheetConfig;
  onCellPress?: (event: {nativeEvent: SpreadsheetCellPressEvent}) => void;
}

const NativeSpreadsheetView = requireNativeComponent<NativeSpreadsheetViewProps>(
  'LegacySpreadsheetView',
) as HostComponent<NativeSpreadsheetViewProps>;

export default NativeSpreadsheetView;
