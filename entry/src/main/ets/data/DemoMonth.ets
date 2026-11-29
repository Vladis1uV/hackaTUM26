import { HistoryText } from '../model/History';
import { localDay } from './HistoryRules';

/**
 * The mock month of the demo: 30 days of what an invented person's photos and screenshots
 * said. The person plans shipments at a freight office, takes the 154 bus, shops at the same
 * supermarket, chats with Mom and with their team lead Lena (the demo calls of T-601 are from
 * Mom and Lena). Twice a week they take the RE8 between Hannover and Bremen for the Bremen
 * office, so Bremen, its trains, trams and weather are routine for them. They never save concerts, sport or adverts, so the demo poster and the advert
 * stand out against this month. Everything is invented and marked `demo: true`.
 */

interface DemoDay {
  daysAgo: number;
  source: 'photo' | 'screenshot';
  text: string;
}

const LENA: string = 'Lena Brandt (Team Lead)';

const MONTH: DemoDay[] = [
  // Twice a week to the Bremen office and back on the RE8, with the tram and the weather there.
  { daysAgo: 1, source: 'screenshot', text: 'RE8 Hannover Hbf → Bremen Hbf\nDep. 07:50  Platform 12\nArr. 09:09  Bremen Hbf\nOn time' },
  { daysAgo: 2, source: 'screenshot', text: 'Bremen Hbf → Hannover Hbf\nRE8  Dep. 17:48  Platform 4\nArr. 19:07\n+5 min' },
  { daysAgo: 3, source: 'screenshot', text: 'DB Navigator\nDeutschlandticket\nValid: November 2026\nRegional trains, trams and buses' },
  { daysAgo: 5, source: 'screenshot', text: 'RE8 Hannover Hbf → Bremen Hbf\nDep. 07:50  Platform 12\nArr. 09:09\nToday: platform change to 11' },
  { daysAgo: 5, source: 'photo', text: 'BSAG Tram 6 → Universität\nHauptbahnhof  Dep. 09:18  09:28\nStop: Domsheide' },
  { daysAgo: 6, source: 'screenshot', text: 'Lena Brandt (Team Lead)\nAre you in the Bremen office tomorrow? Then we do the carrier review there.' },
  { daysAgo: 8, source: 'screenshot', text: 'Bremen Hbf → Hannover Hbf\nRE8  Dep. 17:48  Platform 4\nArr. 19:07' },
  { daysAgo: 9, source: 'screenshot', text: 'Weather Bremen\n7°  rain\nH 8°  L 4°\nWind 25 km/h from W' },
  { daysAgo: 12, source: 'screenshot', text: 'RE8 Hannover Hbf → Bremen Hbf\nDep. 07:50  Platform 12\nArr. 09:09\nDelay +8 min' },
  { daysAgo: 12, source: 'photo', text: 'Bremen office\nFreight Coordination\nFloor 3 · Meeting room Weser\nWi-Fi: guest-bremen' },
  { daysAgo: 15, source: 'screenshot', text: 'Bremen Hbf → Hannover Hbf\nRE8  Dep. 18:48  Platform 4\nArr. 20:07' },
  { daysAgo: 16, source: 'photo', text: 'Bäckerei am Bahnhof Bremen\nCoffee 2,40\nPretzel 1,30\nTOTAL EUR 3,70' },
  { daysAgo: 19, source: 'screenshot', text: 'RE8 Hannover Hbf → Bremen Hbf\nDep. 07:50  Platform 12\nArr. 09:09\nOn time' },
  { daysAgo: 19, source: 'photo', text: 'BSAG Tram 6 → Flughafen\nDomsheide  Dep. 17:21  17:31\nTo Hauptbahnhof' },
  { daysAgo: 22, source: 'screenshot', text: 'Bremen Hbf → Hannover Hbf\nRE8  Dep. 17:48  Platform 4\nArr. 19:07\nReplacement bus from Nienburg' },
  { daysAgo: 23, source: 'screenshot', text: 'Weather Bremen\n5°  cloudy\nH 6°  L 2°' },
  { daysAgo: 26, source: 'screenshot', text: 'RE8 Hannover Hbf → Bremen Hbf\nDep. 07:50  Platform 12\nArr. 09:09' },
  { daysAgo: 29, source: 'screenshot', text: 'Bremen Hbf → Hannover Hbf\nRE8  Dep. 17:48  Platform 4\nArr. 19:07\nOn time' },
  { daysAgo: 1, source: 'screenshot', text: `${LENA}\nCan you move the Rotterdam pickup to Thursday?\nThe carrier confirmed 07:30.\n09:12` },
  { daysAgo: 1, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:41  07:56  08:11\nPlatform 3\nDelay +4 min' },
  { daysAgo: 1, source: 'photo', text: 'FRESHMARKT\nOat milk 1,29\nBananas 1,49\nRye bread 2,19\nTOTAL EUR 4,97\nThank you for shopping' },
  { daysAgo: 2, source: 'screenshot', text: 'Mom\nDid you eat something warm today?\nCall me on Sunday, Dad wants to say hi ❤️\n20:14' },
  { daysAgo: 2, source: 'screenshot', text: 'Shipment 4471-B\nStatus: customs cleared\nETA warehouse Mon 08:00\nDock 6' },
  { daysAgo: 3, source: 'screenshot', text: `${LENA}\nWeekly sync moved to 10:00, room Elbe.\nPlease bring the October volumes.` },
  { daysAgo: 3, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:41  07:56\nToday: diversion via Lindenstraße' },
  { daysAgo: 4, source: 'photo', text: 'Shopping list\n- coffee\n- rice\n- tomatoes\n- dish soap\n- batteries AA' },
  { daysAgo: 4, source: 'screenshot', text: 'Mom\nThe doctor said everything is fine, don\'t worry.\nWill you come for lunch next weekend?\n18:02' },
  { daysAgo: 5, source: 'screenshot', text: 'Your parcel is on its way\nDelivery today 14:00–18:00\nSender: officeshop24\nTracking 00340434 1612' },
  { daysAgo: 5, source: 'screenshot', text: `${LENA}\nThanks for covering the Hamburg call. The client was happy.\n17:45` },
  { daysAgo: 6, source: 'photo', text: 'FRESHMARKT\nPasta 0,99\nTomato sauce 1,79\nParmesan 3,49\nApples 2,29\nTOTAL EUR 8,56' },
  { daysAgo: 7, source: 'screenshot', text: 'Mom\nHappy Sunday! Did you sleep well?\nI made your favourite soup, come by anytime.\n10:31' },
  { daysAgo: 8, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:41  07:56  08:11\nPlatform 3' },
  { daysAgo: 8, source: 'screenshot', text: 'Shipment 4459-A\nStatus: delayed at port\nNew ETA Wed 12:00\nReason: crane maintenance' },
  { daysAgo: 9, source: 'screenshot', text: `${LENA}\nCan you send me the carrier rates by Friday?\nSame format as last quarter please.` },
  { daysAgo: 10, source: 'photo', text: 'Electricity bill\nCustomer no. 77810\nPeriod 01.10.–31.10.\nAmount due EUR 41,60\nDirect debit on 15.11.' },
  { daysAgo: 11, source: 'screenshot', text: 'Mom\nRemember to take your jacket, it will rain all week.\n07:05' },
  { daysAgo: 11, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:56  08:11\nStop moved: Marktplatz (temporary)' },
  { daysAgo: 12, source: 'photo', text: 'FRESHMARKT\nOat milk 1,29\nEggs 10 pcs 2,99\nSpinach 1,59\nTOTAL EUR 5,87' },
  { daysAgo: 13, source: 'screenshot', text: `${LENA}\nReminder: timesheets are due today 16:00.` },
  { daysAgo: 14, source: 'screenshot', text: 'Mom\nWe watched the old photos today. You were such a quiet child 😊\n21:40' },
  { daysAgo: 15, source: 'screenshot', text: 'Shipment 4440-C\nStatus: delivered\nSigned by: K. Yilmaz\nDock 2, 09:17' },
  { daysAgo: 15, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:41  07:56  08:11' },
  { daysAgo: 16, source: 'photo', text: 'Shopping list\n- milk\n- onions\n- lentils\n- toilet paper' },
  { daysAgo: 17, source: 'screenshot', text: `${LENA}\nThe Rotterdam client wants a call Tuesday 14:00. Can you join?` },
  { daysAgo: 18, source: 'screenshot', text: 'Mom\nDid you call the landlord about the heating?\n19:22' },
  { daysAgo: 19, source: 'photo', text: 'FRESHMARKT\nCoffee beans 6,99\nBread rolls 1,20\nCheese 2,79\nTOTAL EUR 10,98' },
  { daysAgo: 20, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:41  07:56\nToday: replacement bus at stop 2' },
  { daysAgo: 21, source: 'screenshot', text: 'Mom\nThank you for coming on Sunday. Take the rest of the cake to work!\n16:55' },
  { daysAgo: 22, source: 'screenshot', text: `${LENA}\nGreat work on the October forecast. Sharing it with management.` },
  { daysAgo: 23, source: 'screenshot', text: 'Your parcel was delivered\nPlaced at: front door\nSender: homegoods-direct' },
  { daysAgo: 24, source: 'photo', text: 'FRESHMARKT\nRice 1,89\nChickpeas 0,89\nCarrots 0,99\nTOTAL EUR 3,77' },
  { daysAgo: 25, source: 'screenshot', text: 'Bus 154 → Hauptbahnhof\nDep. 07:41  07:56  08:11\nPlatform 3' },
  { daysAgo: 26, source: 'screenshot', text: 'Mom\nAunt Maria says hello. She asks when you visit.\n12:08' },
  { daysAgo: 27, source: 'screenshot', text: 'Shipment 4418-D\nStatus: picked up\nCarrier: NordFreight\nETA Fri 16:00' },
  { daysAgo: 28, source: 'screenshot', text: `${LENA}\nWelcome back! Can we go through the backlog at 11?` },
  { daysAgo: 29, source: 'photo', text: 'Shopping list\n- coffee\n- oat milk\n- apples\n- bin bags' }
];

/** The mock month, with days counted back from `now` (epoch milliseconds), newest first. */
export function demoMonth(now: number): HistoryText[] {
  const DAY_MS: number = 24 * 60 * 60 * 1000;
  return MONTH.map((entry: DemoDay): HistoryText => {
    return { day: localDay(now - entry.daysAgo * DAY_MS), source: entry.source, text: entry.text, demo: true };
  });
}

/** The stored entries with the demo month: an earlier copy is replaced, so loading twice does not double it. */
export function withDemoMonth(stored: HistoryText[], now: number): HistoryText[] {
  return stored.filter((entry: HistoryText) => entry.demo !== true).concat(demoMonth(now));
}
