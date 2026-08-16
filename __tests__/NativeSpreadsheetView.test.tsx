import React from 'react';
import ReactTestRenderer from 'react-test-renderer';
import NativeSpreadsheetView, {
  type SpreadsheetCellPressEvent,
  type SpreadsheetConfig,
} from '../src/NativeSpreadsheetView';

type MockNativeEvent = {
  row: number;
  column: number;
  value: string;
  valueType: string;
};

type MockNativeProps = {
  data?: ReadonlyArray<ReadonlyArray<{value: string; valueType: string}>>;
  onCellPress?: (event: {nativeEvent: MockNativeEvent}) => void;
};

let mockNativeProps: MockNativeProps = {};

jest.mock('../specs/SpreadsheetViewNativeComponent', () => {
  const ReactModule = require('react');
  const {View} = require('react-native');

  return function MockFabricSpreadsheetView(props: MockNativeProps) {
    mockNativeProps = props;
    return ReactModule.createElement(View, props);
  };
});

const config: SpreadsheetConfig = {
  rowCount: 1,
  columnCount: 4,
};

test('encodes mixed cell values and decodes onCellPress', async () => {
  let pressedCell: SpreadsheetCellPressEvent | null = null;

  await ReactTestRenderer.act(() => {
    ReactTestRenderer.create(
      <NativeSpreadsheetView
        data={[['文字', 42, true, null]]}
        config={config}
        onCellPress={event => {
          pressedCell = event.nativeEvent;
        }}
      />,
    );
  });

  expect(mockNativeProps.data).toEqual([
    [
      {value: '文字', valueType: 'string'},
      {value: '42', valueType: 'number'},
      {value: 'true', valueType: 'boolean'},
      {value: '', valueType: 'null'},
    ],
  ]);

  ReactTestRenderer.act(() => {
    mockNativeProps.onCellPress?.({
      nativeEvent: {
        row: 0,
        column: 1,
        value: '42',
        valueType: 'number',
      },
    });
  });

  expect(pressedCell).toEqual({row: 0, column: 1, value: 42});
});
