import type {
  CodegenTypes,
  HostComponent,
  ViewProps,
} from 'react-native';
import {codegenNativeComponent} from 'react-native';

type GreetingPressEvent = Readonly<{
  count: CodegenTypes.Int32;
}>;

export interface NativeProps extends ViewProps {
  title: string;
  onPress?: CodegenTypes.BubblingEventHandler<GreetingPressEvent> | null;
}

export default codegenNativeComponent<NativeProps>(
  'RNGreetingView',
) as HostComponent<NativeProps>;
