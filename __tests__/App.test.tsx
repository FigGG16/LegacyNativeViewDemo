/**
 * @format
 */

import React from 'react';
import ReactTestRenderer from 'react-test-renderer';
import App from '../App';

jest.mock('../src/NativeSpreadsheetView', () => {
  const ReactModule = require('react');
  const {View} = require('react-native');
  return (props: object) => ReactModule.createElement(View, props);
});

test('renders correctly', async () => {
  await ReactTestRenderer.act(() => {
    ReactTestRenderer.create(<App />);
  });
});
