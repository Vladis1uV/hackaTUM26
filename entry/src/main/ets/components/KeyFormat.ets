/** How the model key is shown after saving: only the last four characters. */
export function maskedKey(key: string): string {
  return key.length <= 4 ? '••••' : `••••${key.substring(key.length - 4)}`;
}

const KEY_FILLER: RegExp = new RegExp('[\\s\\u200B-\\u200D\\u2060\\uFEFF]', 'g');
const KEY_CHARACTERS: RegExp = new RegExp('^[A-Za-z0-9_-]+$');

/**
 * The API key as it should be stored: spaces, line breaks and invisible characters removed,
 * since they are never part of a key. Returns '' when what is left still holds a character
 * no key contains (for example a letter changed by autocorrect), so it is not saved.
 */
export function cleanApiKey(input: string): string {
  const key: string = input.replace(KEY_FILLER, '');
  return KEY_CHARACTERS.test(key) ? key : '';
}
