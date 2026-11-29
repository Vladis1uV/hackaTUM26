import { UserProfile } from '../model/Item';

/**
 * What the app knows about the mock user, sent to the model with every night run. The person
 * is invented and labelled as simulated on screen; nothing here describes a real person.
 */
export const DEMO_PROFILE: UserProfile = {
  likes: [
    'Small indie and folk concerts, rarely big arena shows.',
    'Cooking quick dinners at home, especially noodles and Asian food.',
    'Bouldering with friends.',
    'Board games and co-op video games.',
    'Day hikes in the Alps.'
  ],
  routine: [
    'Works in an office from 9:00 to 17:30 on weekdays.',
    'Goes bouldering on Tuesday and Thursday evenings.',
    'Calls their mother on Sunday evenings.',
    'Does the weekly food shopping on Saturday morning.'
  ],
  habits: [
    'Plays games with friends on Saturday evenings.',
    'Goes hiking on Sunday when the weather is good.',
    'Books concert tickets late, often on the day.',
    'Often forgets to reply to messages during the work day.'
  ]
};
