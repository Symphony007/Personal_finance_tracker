import React, { useMemo } from 'react';
import { ScreenScaffold } from '../../../src/components/ScreenScaffold';
import { Row } from '../../../src/components/Row';
import { generateGalleryListItems } from '../../../src/mocks/gallery';

export default function InsightsScreen() {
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
