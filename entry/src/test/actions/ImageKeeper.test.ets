import { describe, expect, it } from '@ohos/hypium';
import { keptImageName, keptImagePath } from '../../main/ets/data/ImageKeeper';

export default function imageKeeperTest() {
  describe('kept image names', () => {
    it('keeps the extension of the picked uri, in lower case', 0, () => {
      expect(keptImageName('file://media/Photo/12/IMG_2026/IMG_0001.JPG', 'c1')).assertEqual('c1.jpg');
      expect(keptImageName('file://media/Photo/7/shot/screenshot.png', 'c2')).assertEqual('c2.png');
    });

    it('does not take a query or a fragment for the extension', 0, () => {
      expect(keptImageName('file://media/Photo/12/a/b.heic?networkid=1.5#x.y', 'c1')).assertEqual('c1.heic');
    });

    it('uses the bare id when the uri has no extension', 0, () => {
      expect(keptImageName('file://media/Photo/12', 'c1')).assertEqual('c1');
      expect(keptImageName('file://media.host/Photo/12', 'c1')).assertEqual('c1');
      expect(keptImageName('', 'c1')).assertEqual('c1');
    });

    it('puts the copy in the images folder of the base folder it is given', 0, () => {
      expect(keptImagePath('/data/storage/el2/database/entry', 'file://media/Photo/1/a.jpg', 'c1'))
        .assertEqual('/data/storage/el2/database/entry/images/c1.jpg');
    });
  });
}
