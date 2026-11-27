import React, { useMemo } from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import { FlashList } from '@shopify/flash-list';
import {
  colors,
  space,
  componentSizes,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { Row } from '../../src/components/Row';
import {
  GalleryListItem,
  generateGalleryListItems,
} from '../../src/mocks/gallery';

export default function ListGallery() {
  const router = useRouter();
  const data = useMemo(() => generateGalleryListItems(300), []);

  const renderItem = ({ item }: { item: GalleryListItem }) => {
    if (item.isHeader) {
      return (
        <View style={styles.sectionHeader}>
          <Text variant="label" color="text2">
            {item.title}
          </Text>
        </View>
      );
    }

    return (
      <Row
        title={item.title}
        subtitle={item.subtitle}
        amountMinor={item.amountMinor}
        tone={item.tone}
        leadingDotColor={item.leadingDotColor}
        onPress={() => {}}
      />
    );
  };

  return (
    <Screen scroll={false}>
      <View style={styles.topNav}>
        <Button
          variant="ghost"
          label="Back"
          onPress={() => router.back()}
          style={styles.backButton}
        />
      </View>

      <View style={styles.header}>
        <Text variant="title">List (FlashList)</Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          300 recycled items with day headers for 60 fps verification
        </Text>
      </View>

      <View style={styles.listContainer}>
        <FlashList
          data={data}
          renderItem={renderItem}
          getItemType={(item) => (item.isHeader ? 'header' : 'row')}
          keyExtractor={(item) => item.id}
          showsVerticalScrollIndicator={false}
        />
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  topNav: {
    paddingTop: space.sm,
    paddingBottom: space.xs,
  },
  backButton: {
    alignSelf: 'flex-start',
    paddingHorizontal: 0,
  },
  header: {
    paddingBottom: space.md,
  },
  subtitle: {
    marginTop: space.xs,
  },
  listContainer: {
    flex: 1,
  },
  sectionHeader: {
    backgroundColor: colors.bg,
    paddingTop: space.lg,
    paddingBottom: space.xs,
  },
});
