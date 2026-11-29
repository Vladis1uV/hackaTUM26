/**
 * The night run of CP-05: one model call judges the day against the person's last 30 days.
 * T-602 adds the constants; T-603 adds `NightRequest` and `Suggestion` (CONTRACTS.md, CP-05).
 */

/** A suggestion is shown from this "unusual" score. */
export const UNUSUAL_THRESHOLD: number = 0.5;

/** The widget shows at most this many suggestions. */
export const WIDGET_LIMIT: number = 3;

/** How many days of history the model judges against. */
export const HISTORY_DAYS: number = 30;
