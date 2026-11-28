import { Capture, Suggestion, SuggestionKind } from '../../model/Capture';
import { isFollowUpKind, scoreFollowUp } from './FollowUp';

/**
 * How unusual a finding is for this user.
 *
 * The rule, in one sentence: a finding is as rare as its kind is uncommon in the user's
 * history, measured against the kind they save most often.
 *
 * So the kind the user saves most scores 0, a kind they have never saved scores 1, and a
 * kind saved half as often as the favourite scores 0.5. Nothing is learned and nothing is
 * weighted; the score can be checked by counting.
 */

/** A score from 0 (usual) to 1 (rare), and one line that says why. */
export interface RarityScore {
  score: number;
  reason: string;
}

/** With fewer past items than this, "rare" would only mean "the history is short". */
export const MIN_HISTORY: number = 5;

/** From this score on, a finding counts as standing out. */
export const STANDS_OUT_FROM: number = 0.5;

export function standsOut(score: number): boolean {
  return score >= STANDS_OUT_FROM;
}

function kindNoun(kind: SuggestionKind, count: number): string {
  const plural: boolean = count !== 1;
  switch (kind) {
    case 'event':
      return plural ? 'events' : 'event';
    case 'product':
      return plural ? 'products' : 'product';
    case 'social_post':
      return plural ? 'social posts' : 'social post';
    case 'note':
      return plural ? 'notes' : 'note';
    case 'call':
      return plural ? 'calls' : 'call';
    case 'message':
      return plural ? 'messages' : 'message';
    default:
      return plural ? 'other items' : 'other item';
  }
}

/** The part of a list that can serve as history: items the phone already understood. */
export function understood(captures: Capture[]): Capture[] {
  return captures.filter((capture: Capture) => capture.suggestion !== undefined &&
    (capture.status === 'digested' || capture.status === 'added' || capture.status === 'dismissed'));
}

/**
 * Scores one finding against the history. History items that were not understood (no
 * suggestion, or still waiting) are ignored. The finding itself must not be in `history`;
 * `historyOf` takes care of that.
 */
export function scoreRarity(finding: Suggestion, history: Capture[]): RarityScore {
  const past: Capture[] = understood(history);
  if (past.length < MIN_HISTORY) {
    return { score: 0, reason: 'Not enough history yet to say what is unusual for you.' };
  }
  const counts: Map<SuggestionKind, number> = new Map();
  let most: number = 0;
  for (let i = 0; i < past.length; i++) {
    const kind: SuggestionKind = (past[i].suggestion as Suggestion).kind;
    const count: number = (counts.get(kind) ?? 0) + 1;
    counts.set(kind, count);
    if (count > most) {
      most = count;
    }
  }
  const same: number = counts.get(finding.kind) ?? 0;
  // Two decimals are plenty for ordering, and keep the stored number readable.
  const score: number = Math.round((1 - same / most) * 100) / 100;
  if (same === 0) {
    return {
      score: score,
      reason: `Unusual for you: the first ${kindNoun(finding.kind, 1)} among ${past.length} saved items.`
    };
  }
  const share: string = `${same} of your ${past.length} saved items ${same === 1 ? 'was a' : 'were'} ` +
    `${kindNoun(finding.kind, same)}`;
  return {
    score: score,
    reason: standsOut(score) ? `Unusual for you: only ${share}.` : `Usual for you: ${share}.`
  };
}

/**
 * Scores any finding with the rule that fits its kind: missed calls and unanswered messages
 * by how often the user followed up before (see FollowUp), everything else by how uncommon
 * its kind is.
 */
export function scoreFinding(finding: Suggestion, history: Capture[]): RarityScore {
  return isFollowUpKind(finding) ? scoreFollowUp(finding, history) : scoreRarity(finding, history);
}

/**
 * The history a capture is measured against: everything saved before it, without the
 * capture itself. Later items are left out, so the score of a capture does not change when
 * something new is saved after it.
 */
export function historyOf(capture: Capture, all: Capture[]): Capture[] {
  return all.filter((other: Capture) => other.id !== capture.id && other.createdAt < capture.createdAt);
}

/**
 * Scores every digested capture in the list against what was saved before it, and writes
 * the score and its reason into the capture's suggestion. Returns how many captures got a
 * score or reason different from the one they had, so the caller knows whether to save.
 *
 * Captures are scored again on every call, not only the first time: a score describes the
 * history it was measured against, so it has to follow when that history is loaded,
 * removed or grows. With an unchanged history the result is the same and nothing changes.
 * Captures the user already acted on, and demo history, are left as they are.
 */
export function applyRarity(captures: Capture[]): number {
  let changed: number = 0;
  for (let i = 0; i < captures.length; i++) {
    const capture: Capture = captures[i];
    const suggestion: Suggestion | undefined = capture.suggestion;
    if (capture.status !== 'digested' || suggestion === undefined) {
      continue;
    }
    const result: RarityScore = scoreFinding(suggestion, historyOf(capture, captures));
    if (suggestion.rarity !== result.score || suggestion.rarityReason !== result.reason) {
      suggestion.rarity = result.score;
      suggestion.rarityReason = result.reason;
      changed++;
    }
  }
  return changed;
}

/**
 * Orders captures for the morning digest: the most unusual first, unscored ones last, and
 * newer before older among equals. Returns a new list.
 */
export function unusualFirst(captures: Capture[]): Capture[] {
  const sorted: Capture[] = captures.slice();
  sorted.sort((a: Capture, b: Capture) => {
    const rarityA: number = a.suggestion?.rarity ?? -1;
    const rarityB: number = b.suggestion?.rarity ?? -1;
    if (rarityA !== rarityB) {
      return rarityB - rarityA;
    }
    return b.createdAt - a.createdAt;
  });
  return sorted;
}
