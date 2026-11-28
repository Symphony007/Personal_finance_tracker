// Stage 13 replaces this with an opt-in cloud call through an Edge Function; only the note text is ever sent

interface AiRule {
  category: string;
  keywords: string[];
}

const AI_RULES: AiRule[] = [
  { category: 'Personal Care', keywords: ['haircut', 'salon'] },
  { category: 'Education', keywords: ['books', 'course'] },
  { category: 'Gifts and Donations', keywords: ['donation', 'charity'] },
  { category: 'Travel', keywords: ['flight', 'hotel'] },
  { category: 'Pets', keywords: ['pet', 'vet'] },
];

/**
 * Async mock AI categoriser.
 * Waits 900 to 1400 ms, then maps extra words to category names,
 * exercising the new-category creation path. Otherwise returns null (Others).
 */
export async function mockAiCategorise(note: string | null | undefined): Promise<string | null> {
  if (!note || note.trim().length === 0) {
    return null;
  }

  const delayMs = 900 + Math.floor(Math.random() * 500); // 900 to 1400 ms
  await new Promise((resolve) => setTimeout(resolve, delayMs));

  const lower = note.toLowerCase();
  for (const rule of AI_RULES) {
    for (const kw of rule.keywords) {
      if (lower.includes(kw)) {
        return rule.category;
      }
    }
  }

  return null;
}
