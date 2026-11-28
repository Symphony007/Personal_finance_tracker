import React from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import { space } from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { Row } from '../../src/components/Row';

export default function GalleryHome() {
  const router = useRouter();

  return (
    <Screen scroll>
      <View style={styles.topNav}>
        <Button
          variant="ghost"
          label="Back"
          onPress={() => router.back()}
          style={styles.backButton}
        />
      </View>

      <View style={styles.header}>
        <Text variant="title" color="text1">
          Koshya
        </Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          Design system & gallery
        </Text>
      </View>

      <View style={styles.list}>
        <Row
          title="Tokens"
          subtitle="Colours, typography, spacing, radius"
          onPress={() => router.push('/gallery/tokens')}
        />
        <Row
          title="Components"
          subtitle="Buttons, pill, segmented, rows, money, sheet, keypad"
          onPress={() => router.push('/gallery/components')}
        />
        <Row
          title="Chart (Skia)"
          subtitle="Skia 14-day interactive bar chart smoke test"
          onPress={() => router.push('/gallery/chart')}
        />
        <Row
          title="List (FlashList)"
          subtitle="FlashList 300 rows smooth scrolling smoke test"
          onPress={() => router.push('/gallery/list')}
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
    paddingTop: space.md,
    paddingBottom: space.xl,
  },
  subtitle: {
    marginTop: space.xs,
  },
  list: {
    paddingTop: space.md,
  },
});
