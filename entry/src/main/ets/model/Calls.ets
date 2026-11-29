/** One row of the system call log, as the app reads it (CONTRACTS.md, CP-05). */
export interface CallRecord {
  /** The call log id, as text. */
  id: string;
  number: string;
  name: string;
  /** When the call began, epoch milliseconds. */
  time: number;
  state: 'missed' | 'rejected' | 'answered';
  direction: 'in' | 'out';
  talkSeconds: number;
  /** True for a row written by Demo setup. */
  demo: boolean;
}

/** One caller over the last 30 days. */
export interface CallerStats {
  number: string;
  name: string;
  calls: number;
  answered: number;
  missed: number;
  rejected: number;
  /** The latest call, epoch milliseconds. */
  lastCall: number;
}
