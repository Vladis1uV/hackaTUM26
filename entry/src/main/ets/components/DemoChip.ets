import { Capture } from '../model/Capture';
import { DemoLabel, demoLabel } from './DemoLabels';

function chipText(label: DemoLabel): Resource {
  switch (label) {
    case 'simulatedCall':
      return $r('app.string.label_simulated_call');
    case 'simulatedMessage':
      return $r('app.string.label_simulated_message');
    default:
      return $r('app.string.label_demo_data');
  }
}

/** A visible "not real" label: demo data, or a simulated call or message. Nothing for real captures. */
@Builder
export function DemoChip(capture: Capture) {
  if (demoLabel(capture) !== 'none') {
    Text(chipText(demoLabel(capture)))
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.demo_label_text'))
      .backgroundColor($r('app.color.demo_label_background'))
      .borderRadius(6)
      .padding({ left: 6, right: 6, top: 2, bottom: 2 })
  }
}
