import type {HostComponent, ViewProps} from 'react-native';
import {requireNativeComponent} from 'react-native';

type NativePressEvent = {
  count: number;
};

export interface NativeGreetingViewProps extends ViewProps {
  title: string;
  onPress?: (event: {nativeEvent: NativePressEvent}) => void;
}

const NativeGreetingView = requireNativeComponent<NativeGreetingViewProps>(
  'LegacyGreetingView',
) as HostComponent<NativeGreetingViewProps>;

export default NativeGreetingView;
