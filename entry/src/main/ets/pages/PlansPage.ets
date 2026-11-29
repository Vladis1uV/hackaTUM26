import { AmbientBackground } from '../components/Ambient';
import { Item, PLAN_GROUPS, PlanGroup } from '../model/Item';
import { PlanGroupTile } from '../components/ItemCard';
import { ScreenHeader } from '../components/Parts';
import { GroupedPlans, plansByGroup } from '../services/actions/Ranking';
import { PLAN_GROUP_ROUTE } from './Routes';

/** The readable name of a plan group. */
export function groupName(group: PlanGroup): Resource {
  switch (group) {
    case 'concerts':
      return $r('app.string.group_concerts');
    case 'films':
      return $r('app.string.group_films');
    case 'games':
      return $r('app.string.group_games');
    case 'cooking':
      return $r('app.string.group_cooking');
    case 'reading':
      return $r('app.string.group_reading');
    case 'trips':
      return $r('app.string.group_trips');
    case 'shopping':
      return $r('app.string.group_shopping');
    case 'sport':
      return $r('app.string.group_sport');
    case 'learning':
      return $r('app.string.group_learning');
    default:
      return $r('app.string.group_other');
  }
}

/** "Nothing yet", "1 plan" or "3 plans". */
export function planCountText(count: number): Resource {
  if (count === 0) {
    return $r('app.string.plans_count_none');
  }
  return count === 1 ? $r('app.string.plans_count_one') : $r('app.string.plans_count_many', count);
}

/** Plans: every group as a tile with its count. A tile opens the group's plans. */
@Component
export struct PlansPage {
  @Consume('items') items: Item[];
  /** The app's navigation stack. */
  pages: NavPathStack | undefined = undefined;

  /** How many open plans a group holds. */
  private countOf(group: PlanGroup): number {
    const found: GroupedPlans | undefined = plansByGroup(this.items).find((g: GroupedPlans) => g.group === group);
    return found === undefined ? 0 : found.plans.length;
  }

  build() {
    NavDestination() {
      Column() {
        AmbientBackground()
        ScreenHeader($r('app.string.plans_title'), () => {
          if (this.pages !== undefined) {
            this.pages.pop();
          }
        })
        Text($r('app.string.plans_subtitle'))
          .fontSize(14)
          .lineHeight(20)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .padding({ left: 24, right: 24, bottom: 8 })

        Grid() {
          ForEach(PLAN_GROUPS, (group: PlanGroup) => {
            GridItem() {
              PlanGroupTile(`group-${group}`, groupName(group), planCountText(this.countOf(group)), () => {
                if (this.pages !== undefined) {
                  this.pages.pushPathByName(PLAN_GROUP_ROUTE, group);
                }
              })
            }
          }, (group: PlanGroup) => `${group}|${this.countOf(group)}`)
        }
        .id('plansGrid')
        .columnsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16, top: 8, bottom: 16 })
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_base'))
  }
}
