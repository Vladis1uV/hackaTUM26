import { Suggestion } from '../model/Night';
import { widgetSuggestions } from '../data/SuggestionRules';

/**
 * What the home-screen card shows (T-604), built without Kit imports. The card gets plain
 * values: it cannot run the app's code.
 */

/** One suggestion on the card, with the buttons its fields give. */
export interface WidgetItem {
  id: string;
  title: string;
  why: string;
  calendar: boolean;
  lookUp: boolean;
  callBack: boolean;
}

export interface WidgetData {
  items: WidgetItem[];
  empty: boolean;
  /** True while any shown suggestion is demo data; the card then shows a small "Demo" mark. */
  demo: boolean;
}

/** The card's data: the WIDGET_LIMIT (3) most unusual open suggestions; the app shows all of them. */
export function widgetData(all: Suggestion[]): WidgetData {
  const shown: Suggestion[] = widgetSuggestions(all);
  return {
    items: shown.map((s: Suggestion): WidgetItem => {
      return {
        id: s.id,
        title: s.title,
        why: s.why,
        calendar: s.start.length > 0,
        lookUp: s.searchQuery.length > 0,
        callBack: s.source === 'call' && s.callNumber.length > 0
      };
    }),
    empty: shown.length === 0,
    demo: shown.some((s: Suggestion) => s.demo)
  };
}

/** The search engine "Look it up" opens; the model only ever gives the query. */
export const SEARCH_URL: string = 'https://www.bing.com/search?q=';

export function searchLink(query: string): string {
  return SEARCH_URL + encodeURIComponent(query);
}
