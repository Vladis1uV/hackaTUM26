import { hilog } from '@kit.PerformanceAnalysisKit';
import { Suggestion } from '../model/Night';
import { InboxFiles, ListLoad, ListText, loadListFile } from './InboxRecovery';
import { readSentIdsText, readSuggestionsText } from './SuggestionRules';
import { fileNameOf, SandboxFiles, writeAtomically } from './SandboxFile';

const TAG: string = 'SuggestionStore';

/** One JSON list file by CaptureStore's rules: load never throws, an unreadable file is set aside. */
class ListFile<T> {
  private readonly path: string;
  private readonly read: (text: string) => ListText<T>;
  private readonly files: InboxFiles = new SandboxFiles();
  private stuck: boolean = false;

  constructor(path: string, read: (text: string) => ListText<T>) {
    this.path = path;
    this.read = read;
  }

  load(): T[] {
    const loaded: ListLoad<T> = loadListFile<T>(this.files, this.path, Date.now(), this.read);
    this.stuck = loaded.state === 'stuck';
    if (loaded.state === 'setAside') {
      hilog.error(0x0001, TAG, '%{public}s could not be read (%{public}s); kept as %{public}s', fileNameOf(this.path),
        loaded.problem, fileNameOf(loaded.setAsideTo));
    } else if (loaded.state === 'stuck') {
      hilog.error(0x0001, TAG, '%{public}s could not be read or set aside; saving is refused', fileNameOf(this.path));
    } else if (loaded.dropped > 0) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable entries of %{public}s', loaded.dropped,
        fileNameOf(this.path));
    }
    return loaded.entries;
  }

  save(entries: T[]): void {
    if (this.stuck) {
      throw new Error('Saved data could not be read or moved out of the way, so nothing was saved over it.');
    }
    writeAtomically(this.path, JSON.stringify(entries));
  }
}

/**
 * The suggestions of the night runs (`suggestions.json`) and the ids of the captures and calls
 * already sent to the model (`night-sent.json`), so a later run sends neither again.
 */
export class SuggestionStore {
  private readonly suggestions: ListFile<Suggestion>;
  private readonly sent: ListFile<string>;

  constructor(filesDir: string) {
    this.suggestions = new ListFile<Suggestion>(`${filesDir}/suggestions.json`, readSuggestionsText);
    this.sent = new ListFile<string>(`${filesDir}/night-sent.json`, readSentIdsText);
  }

  load(): Suggestion[] {
    return this.suggestions.load();
  }

  save(all: Suggestion[]): void {
    this.suggestions.save(all);
  }

  sentIds(): string[] {
    return this.sent.load();
  }

  saveSentIds(ids: string[]): void {
    this.sent.save(ids);
  }

  /** Demo: forgets every suggestion and what was sent, so the next run judges everything again. */
  reset(): void {
    this.suggestions.save([]);
    this.sent.save([]);
  }
}
