import type {ViewProps} from 'react-native';
import FabricGreetingView from '../specs/GreetingViewNativeComponent';

type NativePressEvent = {
  count: number;
};

export interface NativeGreetingViewProps extends ViewProps {
  title: string;
  onPress?: (event: {nativeEvent: NativePressEvent}) => void;
}

export default FabricGreetingView;
