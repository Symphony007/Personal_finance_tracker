import React, { useMemo } from 'react';
import { ScreenScaffold } from '../../components/ScreenScaffold';
import { Row } from '../../components/Row';
import { generateGalleryListItems } from '../../mocks/gallery';

export default function InsightsScreen({ isFocused = true }: { isFocused?: boolean } = {}) {
  const items = useMemo(() => {
    return generateGalleryListItems(40).filter((item) => !item.isHeader).slice(0, 30);
  }, []);

  return (
    <ScreenScaffold title="Insights" subtitle="Built in Stage 8">
      {items.map((item) => (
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
      ))}
    </ScreenScaffold>
  );
}
