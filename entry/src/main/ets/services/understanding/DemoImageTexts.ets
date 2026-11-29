/**
 * The texts of the demo images, for the simulated recognizer on the emulator. Each text is
 * the one of the fixture with the same id under entry/src/test/understanding/fixtures/; a
 * unit test keeps the two equal. An image is matched when its file name contains the id,
 * for example `poster-en-concert.jpg`.
 */
export interface DemoImage {
  fixtureId: string;
  text: string;
}

export const DEMO_IMAGES: DemoImage[] = [
  {
    fixtureId: 'poster-en-concert',
    text: 'LIVE at the\nOLD TRAM DEPOT\n\nTHE PAPER\nLANTERNS\n+ support: Hollow Pines\n\nFRI 11 DEC 2026\n20:00\n\n' +
      'tickets 14 EUR / 10 EUR reduced\nat the door only\nOld Tram Depot . Mill Lane 3\n\nno entry under 16 |'
  },
  {
    fixtureId: 'social-post-event-screenshot',
    text: '9:41                         5G  87%\n<   kletterkeller_nord        ...\n\n1.204 likes\n' +
      'kletterkeller_nord ROUTESETTING JAM!!\nthursday 3 december, from 18:00 at\n' +
      'Kletterkeller Nord, Halle 2 - new problems on\nthe comp wall, all grades welcome\n' +
      '#bouldering #newsets ... more\nView all 37 comments\n2 hours ago\n\nHome   Search   +   Reels   Profile'
  }
];

/** What the simulated recognizer returns for an image it has no text for. */
export const UNKNOWN_IMAGE_TEXT: string = 'A photo the demo does not have text for.';

/** The file name of a uri or path, lower case, without query or fragment. */
function fileNameOf(uri: string): string {
  let name: string = uri;
  const cut: number = name.search(/[?#]/);
  if (cut >= 0) {
    name = name.substring(0, cut);
  }
  return name.substring(name.lastIndexOf('/') + 1).toLowerCase();
}

/** The demo image whose fixture id is in the file name of `uri`, or undefined. */
export function findDemoImage(uri: string): DemoImage | undefined {
  const name: string = fileNameOf(uri);
  return DEMO_IMAGES.find((image: DemoImage) => name.includes(image.fixtureId));
}
