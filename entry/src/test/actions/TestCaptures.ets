import { Capture, CaptureSource, CaptureStatus, Suggestion, SuggestionKind } from '../../main/ets/model/Capture';

/** Small builders shared by the `actions` tests. */

export function suggestionOf(kind: SuggestionKind, title: string): Suggestion {
  return {
    kind: kind,
    title: title,
    start: '',
    end: '',
    location: '',
    summary: title,
    actionable: true,
    confidence: 'high'
  };
}

export function captureOf(id: string, createdAt: number, source: CaptureSource, status: CaptureStatus,
  kind?: SuggestionKind): Capture {
  const capture: Capture = { id: id, createdAt: createdAt, source: source, text: `text of ${id}`, status: status };
  if (kind !== undefined) {
    capture.suggestion = suggestionOf(kind, `title of ${id}`);
  }
  return capture;
}

/** `count` understood captures of one kind, with ids `<prefix>-1`…, created at `firstAt`, `firstAt + 1`… */
export function pastOf(kind: SuggestionKind, count: number, prefix: string, firstAt: number): Capture[] {
  const captures: Capture[] = [];
  for (let i = 0; i < count; i++) {
    captures.push(captureOf(`${prefix}-${i + 1}`, firstAt + i, 'note', 'added', kind));
  }
  return captures;
}
