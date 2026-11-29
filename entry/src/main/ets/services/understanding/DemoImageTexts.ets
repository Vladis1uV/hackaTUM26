/**
 * The demo images the emulator knows, and the text a real recognizer would read from them.
 * The emulator has no text recognition, so `SimulatedRecognizer` looks an image up here by
 * its file name. The texts are the same as the extraction fixtures of the same id
 * (entry/src/test/understanding/fixtures/), so the night run gets what it is tested on, and
 * the demo script can name the files.
 *
 * To use one in the demo, put the image in the emulator's gallery under a file name that
 * contains its tag, for example `poster-en-concert.jpg`.
 */
export interface DemoImage {
  /** Part of the file name, also the fixture id. */
  tag: string;
  /** What the demo image shows, for people. */
  shows: string;
  text: string;
}

export const DEMO_IMAGES: DemoImage[] = [
  {
    tag: 'poster-en-concert',
    shows: 'A concert poster: The Paper Lanterns, Fri 11 Dec 2026, Old Tram Depot',
    text: 'LIVE at the\nOLD TRAM DEPOT\n\nTHE PAPER\nLANTERNS\n+ support: Hollow Pines\n\nFRI 11 DEC 2026\n20:00\n\n' +
      'tickets 14 EUR / 10 EUR reduced\nat the door only\nOld Tram Depot . Mill Lane 3\n\nno entry under 16 |'
  },
  {
    tag: 'social-post-event-screenshot',
    shows: 'A screenshot of a post: Routesetting Jam, Thursday 3 December, Kletterkeller Nord',
    text: '9:41                         5G  87%\n<   kletterkeller_nord        ...\n\n1.204 likes\n' +
      'kletterkeller_nord ROUTESETTING JAM!!\nthursday 3 december, from 18:00 at\n' +
      'Kletterkeller Nord, Halle 2 - new problems on\nthe comp wall, all grades welcome\n' +
      '#bouldering #newsets ... more\nView all 37 comments\n2 hours ago\n\nHome   Search   +   Reels   Profile'
  },
  {
    tag: 'social-post-recipe-reel',
    shows: 'A screenshot of a recipe reel: 5-minute miso butter noodles',
    text: '18:03                         5G  41%\nReels\n\nnoodle.nerd  Follow\n5-minute miso butter noodles\n' +
      'miso, butter, garlic, chili crisp\nsave this for later!\n#easyrecipes\n12.4k   98   Share'
  },
  {
    tag: 'social-post-hiking-route',
    shows: 'A screenshot of a hiking post: Herzogstand loop from Walchensee',
    text: '9:12                          LTE  64%\n<   bergfex_lena                 ...\n\n' +
      'bergfex_lena Herzogstand loop from\nWalchensee, 4 h, 900 hm. Ridge path\nis icy in the morning, go after 11!\n' +
      '#hiking #alps\n312 likes\nView all 18 comments\n\nHome   Search   +   Reels   Profile'
  }
];

/** Said for an image that is not one of the demo images. */
export const UNKNOWN_IMAGE_TEXT: string = 'A photo the demo does not have text for.';

/** The file name at the end of a uri, decoded and in lower case; '' when there is none. */
export function fileNameOf(uri: string): string {
  const path: string = uri.split('?')[0].split('#')[0];
  const name: string = path.substring(path.lastIndexOf('/') + 1);
  try {
    return decodeURIComponent(name).toLowerCase();
  } catch (e) {
    return name.toLowerCase();
  }
}

/** The demo image whose tag is in the uri's file name, or undefined. */
export function demoImageFor(uri: string): DemoImage | undefined {
  const name: string = fileNameOf(uri);
  if (name.length === 0) {
    return undefined;
  }
  return DEMO_IMAGES.find((image: DemoImage) => name.includes(image.tag));
}
