import { Capture, Suggestion } from '../../model/Capture';
import { RarityScore } from './Rarity';

/**
 * How much a missed call or an unanswered message deserves a reminder.
 *
 * The rule, in one sentence: a call or message is worth a reminder as often as the user
 * followed up when the same thing came up before.
 *
 * "The same thing" is an earlier call or message with the same title, for example
 * "Call back Mum". "Followed up" is an earlier item the user accepted (`added`) rather
 * than dismissed. The score uses the scale of `Suggestion.rarity`: leaving unanswered
 * someone you always answer is what would be unusual, so it scores 1.
 */

/** Score for a contact with no earlier call or message: neither usual nor unusual. */
export const NO_PRECEDENT_SCORE: number = 0.5;

function sameTitle(a: string, b: string): boolean {
  return a.trim().toLowerCase() === b.trim().toLowerCase();
}

/** True for the kinds this rule is meant for. */
export function isFollowUpKind(finding: Suggestion): boolean {
  return finding.kind === 'call' || finding.kind === 'message';
}

/**
 * Scores a call or message against earlier ones with the same title that the user has
 * already decided on. Items still waiting for a decision are ignored. The finding itself
 * must not be in `history`.
 */
export function scoreFollowUp(finding: Suggestion, history: Capture[]): RarityScore {
  let decided: number = 0;
  let followedUp: number = 0;
  for (let i = 0; i < history.length; i++) {
    const past: Capture = history[i];
    const suggestion: Suggestion | undefined = past.suggestion;
    if (suggestion === undefined || suggestion.kind !== finding.kind || !sameTitle(suggestion.title, finding.title)) {
      continue;
    }
    if (past.status === 'added') {
      decided++;
      followedUp++;
    } else if (past.status === 'dismissed') {
      decided++;
    }
  }
  const what: string = finding.kind === 'message' ? 'message' : 'call';
  if (decided === 0) {
    return { score: NO_PRECEDENT_SCORE, reason: `No earlier ${what} like this to compare with.` };
  }
  const score: number = Math.round((followedUp / decided) * 100) / 100;
  const times: string = decided === 1 ? 'the one time' : `${followedUp} of the ${decided} times`;
  if (decided === 1) {
    return {
      score: score,
      reason: followedUp === 1 ? `Worth a reminder: you followed up ${times} this came up before.` :
        `Probably fine to skip: you did not follow up ${times} this came up before.`
    };
  }
  return {
    score: score,
    reason: score >= NO_PRECEDENT_SCORE ? `Worth a reminder: you followed up ${times} this came up before.` :
      `Probably fine to skip: you followed up ${times} this came up before.`
  };
}
