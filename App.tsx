import {useState} from 'react';
import {SafeAreaView, StatusBar, StyleSheet, Text, View} from 'react-native';
import NativeSpreadsheetView, {
  type SpreadsheetCellPressEvent,
  type SpreadsheetCellValue,
  type SpreadsheetConfig,
} from './src/NativeSpreadsheetView';

const tableData: SpreadsheetCellValue[][] = [
  ['姓名', '部门', '城市', '本月业绩'],
  ['张伟', '产品', '上海', 128000],
  ['李娜', '设计', '深圳', 96000],
  ['王强', '研发', '北京', 156000],
  ['陈静', '市场', '杭州', 112000],
  ['刘洋', '研发', '成都', 143000],
  ['赵敏', '销售', '广州', 134000],
];

const tableConfig: SpreadsheetConfig = {
  rowCount: tableData.length,
  columnCount: 4,
  defaultRowHeight: 54,
  defaultColumnWidth: 120,
  rowHeights: [60],
  columnWidths: [100, 110, 110, 140],
  frozenRows: 1,
  frozenColumns: 1,
  headerRows: 1,
  headerColumns: 0,
  allowsSelection: true,
  fontSize: 15,
  gridWidth: 1,
  textColor: '#172033',
  cellBackgroundColor: '#FFFFFF',
  headerBackgroundColor: '#E8EEFF',
  selectedBackgroundColor: '#C9D7FF',
  gridColor: '#D7DCE5',
};

function App() {
  const [selectedCell, setSelectedCell] =
    useState<SpreadsheetCellPressEvent | null>(null);

  return (
    <SafeAreaView style={styles.safeArea}>
      <StatusBar barStyle="dark-content" backgroundColor="#f4f7fb" />
      <View style={styles.container}>
        <Text style={styles.heading}>Swift 原生表格</Text>
        <Text style={styles.description}>
          数据和配置来自 React Native，表格由 SpreadsheetView 渲染。
        </Text>

        <NativeSpreadsheetView
          style={styles.spreadsheet}
          data={tableData}
          config={tableConfig}
          onCellPress={event => setSelectedCell(event.nativeEvent)}
        />

        <Text testID="selected-cell" style={styles.result}>
          {selectedCell
            ? `RN 收到点击：第 ${selectedCell.row} 行，第 ${selectedCell.column} 列，值为 ${String(selectedCell.value)}`
            : '点击任意 Cell，事件会回传到 React Native'}
        </Text>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: '#f4f7fb',
  },
  container: {
    flex: 1,
    paddingHorizontal: 24,
    paddingTop: 40,
  },
  heading: {
    color: '#172033',
    fontSize: 28,
    fontWeight: '700',
  },
  description: {
    color: '#536078',
    fontSize: 16,
    lineHeight: 24,
    marginTop: 12,
  },
  spreadsheet: {
    flex: 1,
    marginTop: 28,
    borderRadius: 12,
    overflow: 'hidden',
  },
  result: {
    color: '#172033',
    fontSize: 16,
    marginVertical: 20,
  },
});

export default App;
