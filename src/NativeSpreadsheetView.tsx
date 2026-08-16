import {useMemo} from 'react';
import type {ViewProps} from 'react-native';
import FabricSpreadsheetView, {
  type NativeCellPressEvent,
  type NativeSpreadsheetCell,
  type NativeSpreadsheetConfig,
} from '../specs/SpreadsheetViewNativeComponent';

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

function encodeCell(value: SpreadsheetCellValue): NativeSpreadsheetCell {
  if (value === null) {
    return {value: '', valueType: 'null'};
  }

  return {value: String(value), valueType: typeof value};
}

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

function NativeSpreadsheetView({
  data,
  config,
  onCellPress,
  ...viewProps
}: NativeSpreadsheetViewProps) {
  const nativeData = useMemo(
    () => data.map(row => row.map(encodeCell)),
    [data],
  );

  return (
    <FabricSpreadsheetView
      {...viewProps}
      data={nativeData}
      config={config as NativeSpreadsheetConfig}
      onCellPress={
        onCellPress
          ? event => {
              const nativeEvent = event.nativeEvent;
              onCellPress({
                nativeEvent: {
                  row: nativeEvent.row,
                  column: nativeEvent.column,
                  value: decodeCell(nativeEvent),
                },
              });
            }
          : undefined
      }
    />
  );
}

export default NativeSpreadsheetView;
