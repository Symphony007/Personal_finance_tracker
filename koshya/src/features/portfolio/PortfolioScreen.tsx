import React, { useMemo } from 'react';
import Animated from 'react-native-reanimated';
import { ScreenScaffold } from '../../components/ScreenScaffold';
import { Row } from '../../components/Row';
import { generateGalleryListItems } from '../../mocks/gallery';
import { useFocusEntrance } from '../../design/motion';

export default function PortfolioScreen({ isFocused = true }: { isFocused?: boolean } = {}) {
  const { styles: entranceStyles } = useFocusEntrance(2, 5);
  const items = useMemo(() => {
    return generateGalleryListItems(40).filter((item) => !item.isHeader).slice(0, 30);
  }, []);

  return (
    <ScreenScaffold
      title="Portfolio"
      subtitle="Built in Stage 6"
      titleEntranceStyle={entranceStyles[0]}
    >
      {items.map((item, idx) => {
        const row = (
          <Row
            key={item.id}
            title={item.title}
            subtitle={item.subtitle}
            amountMinor={item.amountMinor}
            tone={item.tone}
            leadingDotColor={item.leadingDotColor}
            hideZeroFraction
            onPress={() => {}}
          />
        );
        if (idx < 4) {
          return (
            <Animated.View key={item.id} style={entranceStyles[idx + 1]}>
              {row}
            </Animated.View>
          );
        }
        return row;
      })}
    </ScreenScaffold>
  );
}
