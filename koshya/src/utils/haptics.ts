import * as ExpoHaptics from 'expo-haptics';

let hapticsEnabled = true;
let lastHapticTimestamp = 0;

export function setHapticsEnabled(enabled: boolean) {
  hapticsEnabled = enabled;
}

export function isHapticsEnabled(): boolean {
  return hapticsEnabled;
}

/**
 * Throttle haptic triggers to at most one every 40 ms.
 * Rate-limiting avoids haptic thread congestion and dropped frames.
 */
function shouldTrigger(): boolean {
  if (!hapticsEnabled) return false;
  const now = Date.now();
  if (now - lastHapticTimestamp < 40) return false;
  lastHapticTimestamp = now;
  return true;
}

export async function selectionAsync(): Promise<void> {
  if (!shouldTrigger()) return;
  try {
    await ExpoHaptics.selectionAsync();
  } catch {}
}

export async function impactAsync(
  style: ExpoHaptics.ImpactFeedbackStyle = ExpoHaptics.ImpactFeedbackStyle.Light
): Promise<void> {
  if (!shouldTrigger()) return;
  try {
    await ExpoHaptics.impactAsync(style);
  } catch {}
}

export async function notificationAsync(
  type: ExpoHaptics.NotificationFeedbackType = ExpoHaptics.NotificationFeedbackType.Success
): Promise<void> {
  if (!shouldTrigger()) return;
  try {
    await ExpoHaptics.notificationAsync(type);
  } catch {}
}

export async function notificationSuccess(): Promise<void> {
  return notificationAsync(ExpoHaptics.NotificationFeedbackType.Success);
}

export const ImpactFeedbackStyle = ExpoHaptics.ImpactFeedbackStyle;
export const NotificationFeedbackType = ExpoHaptics.NotificationFeedbackType;
