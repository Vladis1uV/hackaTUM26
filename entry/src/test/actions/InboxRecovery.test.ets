import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import {
  fileTimestamp,
  InboxFiles,
  InboxLoad,
  InboxText,
  loadInbox,
  readInboxText,
  setAsidePath
} from '../../main/ets/data/InboxRecovery';

const PATH: string = '/files/captures.json';
const NOW: number = Date.UTC(2026, 10, 28, 22, 15, 2);
const ASIDE: string = '/files/captures.json.corrupt-20261128T221502Z';
const ONE_CAPTURE: string = '[{"id":"a","createdAt":1,"source":"photo","text":"x","status":"read"}]';

/** An in-memory stand-in for the app sandbox, with switches for the failures that matter. */
class FakeFiles implements InboxFiles {
  readonly contents: Map<string, string> = new Map();
  failExists: boolean = false;
  failRead: boolean = false;
  failRename: boolean = false;
  renames: number = 0;

  exists(path: string): boolean {
    if (this.failExists) {
      throw new Error('exists failed');
    }
    return this.contents.has(path);
  }

  readText(path: string): string {
    if (this.failRead) {
      throw new Error('read failed');
    }
    return this.contents.get(path) as string;
  }

  rename(from: string, to: string): void {
    if (this.failRename) {
      throw new Error('rename failed');
    }
    this.contents.set(to, this.contents.get(from) as string);
    this.contents.delete(from);
    this.renames++;
  }
}

function filesWith(text: string): FakeFiles {
  const files: FakeFiles = new FakeFiles();
  files.contents.set(PATH, text);
  return files;
}

export default function inboxRecoveryTest() {
  describe('readInboxText', () => {
    it('reads empty and blank text as an inbox with nothing in it', 0, () => {
      const cases: string[] = ['', ' ', '\n', ' \t\r\n '];
      for (let i = 0; i < cases.length; i++) {
        const inbox: InboxText = readInboxText(cases[i]);
        expect(inbox.corrupt).assertFalse();
        expect(inbox.captures.length).assertEqual(0);
      }
    });

    it('reads an empty list as an inbox with nothing in it', 0, () => {
      expect(readInboxText('[]').corrupt).assertFalse();
      expect(readInboxText(' [ ] \n').corrupt).assertFalse();
    });

    it('reads a list of captures', 0, () => {
      const inbox: InboxText = readInboxText(ONE_CAPTURE);
      expect(inbox.corrupt).assertFalse();
      expect(inbox.captures.length).assertEqual(1);
      expect(inbox.dropped).assertEqual(0);
    });

    it('keeps the usable entries of a list with some broken ones', 0, () => {
      const inbox: InboxText = readInboxText(`[null,{"id":7},${ONE_CAPTURE.substring(1, ONE_CAPTURE.length - 1)}]`);
      expect(inbox.corrupt).assertFalse();
      expect(inbox.captures.length).assertEqual(1);
      expect(inbox.dropped).assertEqual(2);
    });

    it('calls text that is not JSON corrupt', 0, () => {
      const cases: string[] = ['{', '[{"id":"a"', 'not json at all', ONE_CAPTURE.substring(0, 30), '\u0000\u0000\u0000'];
      for (let i = 0; i < cases.length; i++) {
        const inbox: InboxText = readInboxText(cases[i]);
        expect(inbox.corrupt).assertTrue();
        expect(inbox.problem).assertEqual('the file is not valid JSON');
      }
    });

    it('calls JSON that is not a list corrupt', 0, () => {
      const cases: string[] = ['null', '{}', '{"captures":[]}', '"text"', '7', 'true'];
      for (let i = 0; i < cases.length; i++) {
        const inbox: InboxText = readInboxText(cases[i]);
        expect(inbox.corrupt).assertTrue();
        expect(inbox.problem).assertEqual('the file does not hold a list');
      }
    });

    it('calls a list in which nothing is a capture corrupt', 0, () => {
      const inbox: InboxText = readInboxText('[{"title":"from another app"},{"title":"x"},7]');
      expect(inbox.corrupt).assertTrue();
      expect(inbox.problem).assertEqual('none of the 3 entries in the file is a capture');
    });
  });

  describe('fileTimestamp and setAsidePath', () => {
    it('writes the time in UTC, sortable and without characters a file name cannot hold', 0, () => {
      expect(fileTimestamp(NOW)).assertEqual('20261128T221502Z');
      expect(fileTimestamp(Date.UTC(2027, 0, 5, 3, 4, 9))).assertEqual('20270105T030409Z');
    });

    it('names the file after the inbox and the time', 0, () => {
      expect(setAsidePath(new FakeFiles(), PATH, NOW)).assertEqual(ASIDE);
    });

    it('does not reuse the name of an earlier set-aside file', 0, () => {
      const files: FakeFiles = new FakeFiles();
      files.contents.set(ASIDE, 'earlier');
      expect(setAsidePath(files, PATH, NOW)).assertEqual(`${ASIDE}-2`);
      files.contents.set(`${ASIDE}-2`, 'earlier');
      expect(setAsidePath(files, PATH, NOW)).assertEqual(`${ASIDE}-3`);
    });
  });

  describe('loadInbox', () => {
    it('treats a missing file as nothing saved yet', 0, () => {
      const files: FakeFiles = new FakeFiles();
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('missing');
      expect(loaded.captures.length).assertEqual(0);
      expect(files.renames).assertEqual(0);
      expect(files.contents.size).assertEqual(0);
    });

    it('treats an empty or blank file as nothing saved yet and leaves it alone', 0, () => {
      const cases: string[] = ['', '  \n', '[]'];
      for (let i = 0; i < cases.length; i++) {
        const files: FakeFiles = filesWith(cases[i]);
        const loaded: InboxLoad = loadInbox(files, PATH, NOW);
        expect(loaded.state).assertEqual('empty');
        expect(files.renames).assertEqual(0);
        expect(files.contents.get(PATH)).assertEqual(cases[i]);
      }
    });

    it('reads a good file and leaves it alone', 0, () => {
      const files: FakeFiles = filesWith(ONE_CAPTURE);
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('read');
      expect(loaded.captures.length).assertEqual(1);
      expect((loaded.captures[0] as Capture).id).assertEqual('a');
      expect(files.renames).assertEqual(0);
    });

    it('keeps the usable entries of a partly broken file and leaves it alone', 0, () => {
      const files: FakeFiles = filesWith(`[null,${ONE_CAPTURE.substring(1, ONE_CAPTURE.length - 1)}]`);
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('read');
      expect(loaded.captures.length).assertEqual(1);
      expect(loaded.dropped).assertEqual(1);
      expect(files.renames).assertEqual(0);
    });

    it('sets a file that cannot be parsed aside, byte for byte, and starts empty', 0, () => {
      const broken: string = ONE_CAPTURE.substring(0, 40);
      const files: FakeFiles = filesWith(broken);
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('setAside');
      expect(loaded.captures.length).assertEqual(0);
      expect(loaded.setAsideTo).assertEqual(ASIDE);
      expect(loaded.problem).assertEqual('the file is not valid JSON');
      // The inbox path is free for the next save, and the old content is intact next to it.
      expect(files.contents.has(PATH)).assertFalse();
      expect(files.contents.get(ASIDE)).assertEqual(broken);
    });

    it('sets a file that is not a list aside', 0, () => {
      const files: FakeFiles = filesWith('{"captures":[]}');
      expect(loadInbox(files, PATH, NOW).state).assertEqual('setAside');
      expect(files.contents.get(ASIDE)).assertEqual('{"captures":[]}');
    });

    it('sets a file that cannot be read at all aside', 0, () => {
      const files: FakeFiles = filesWith(ONE_CAPTURE);
      files.failRead = true;
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('setAside');
      expect(loaded.problem).assertEqual('the file could not be read');
      expect(files.contents.get(ASIDE)).assertEqual(ONE_CAPTURE);
    });

    it('finds nothing to set aside on the load after', 0, () => {
      const files: FakeFiles = filesWith('{');
      expect(loadInbox(files, PATH, NOW).state).assertEqual('setAside');
      expect(loadInbox(files, PATH, NOW + 1000).state).assertEqual('missing');
      expect(files.renames).assertEqual(1);
    });

    it('keeps every unreadable file when it happens twice in the same second', 0, () => {
      const files: FakeFiles = filesWith('first broken file');
      loadInbox(files, PATH, NOW);
      files.contents.set(PATH, 'second broken file');
      const second: InboxLoad = loadInbox(files, PATH, NOW);
      expect(second.setAsideTo).assertEqual(`${ASIDE}-2`);
      expect(files.contents.get(ASIDE)).assertEqual('first broken file');
      expect(files.contents.get(`${ASIDE}-2`)).assertEqual('second broken file');
    });

    it('reports being stuck when the unreadable file cannot be renamed', 0, () => {
      const files: FakeFiles = filesWith('{');
      files.failRename = true;
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('stuck');
      expect(loaded.captures.length).assertEqual(0);
      expect(loaded.setAsideTo).assertEqual('');
      // The unreadable file is still where it was.
      expect(files.contents.get(PATH)).assertEqual('{');
    });

    it('never throws, whatever the file operations do', 0, () => {
      const files: FakeFiles = filesWith(ONE_CAPTURE);
      files.failExists = true;
      files.failRead = true;
      files.failRename = true;
      const loaded: InboxLoad = loadInbox(files, PATH, NOW);
      expect(loaded.state).assertEqual('stuck');
      expect(loaded.problem).assertEqual('the file could not be checked');
    });
  });
}
