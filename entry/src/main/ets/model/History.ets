/** One text from the person's last 30 days: what a photo or a screenshot said on that day. */
export interface HistoryText {
  /** The local day it was saved, YYYY-MM-DD. */
  day: string;
  source: 'photo' | 'screenshot';
  text: string;
  /** True for the mock month of the demo. Removing demo data touches only these. */
  demo: boolean;
}
