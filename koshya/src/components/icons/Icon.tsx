import React from 'react';
import { StyleProp, ViewStyle } from 'react-native';
import Svg, { Path } from 'react-native-svg';
import { colors, ColorToken } from '@/design/colors';
import { componentSizes } from '@/design/spacing';
import { ICON_PATHS, ICON_VIEWBOX, IconName, IconWeight } from './paths';

export interface IconProps {
  name: IconName;
  size?: number;
  color?: ColorToken | string;
  weight?: IconWeight;
  style?: StyleProp<ViewStyle>;
}

export function Icon({
  name,
  size = componentSizes.iconSize.control,
  color = 'text1',
  weight = 'regular',
  style,
}: IconProps) {
  const resolvedColor =
    typeof color === 'string' && color in colors
      ? (colors as Record<string, unknown>)[color] as string
      : color;

  const iconVariants = ICON_PATHS[name];
  const paths = iconVariants?.[weight] ?? iconVariants?.['regular'] ?? [];

  return (
    <Svg
      width={size}
      height={size}
      viewBox={ICON_VIEWBOX}
      style={style}
      aria-hidden
    >
      {paths.map((d, index) => (
        <Path key={index} d={d} fill={resolvedColor} />
      ))}
    </Svg>
  );
}

export type { IconName, IconWeight };
