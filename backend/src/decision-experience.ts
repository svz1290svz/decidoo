/** Evidence-led UX cues. Never manufacture urgency, popularity, scarcity or mood. */
export type DecisionCueInput = {
 verifiedMenu:boolean; priceCheckedAt:Date|null; restaurantConfirmedDietaryInfo:boolean;
 distinctRecentChoices:number|null; recentChoiceWindowDays:number;
 openStatusKnown:boolean; openNow:boolean|null;
 userMood?:'comfort'|'energized'|'adventurous'|'light'|'social';
};
export type DecisionCue = {code:string;label:string;kind:'TRUST'|'SOCIAL_PROOF'|'CONTEXT'};
export const buildDecisionCues=(input:DecisionCueInput,now=new Date()):DecisionCue[]=>{
 const cues:DecisionCue[]=[];
 if(input.verifiedMenu)cues.push({code:'VERIFIED_MENU',label:'Menu verified',kind:'TRUST'});
 if(input.priceCheckedAt){const ageDays=Math.floor((now.getTime()-input.priceCheckedAt.getTime())/86_400_000);if(ageDays>=0&&ageDays<=30)cues.push({code:'PRICE_RECENTLY_CHECKED',label:'Price recently checked',kind:'TRUST'});}
 if(input.restaurantConfirmedDietaryInfo)cues.push({code:'DIETARY_INFO_CONFIRMED',label:'Dietary information confirmed',kind:'TRUST'});
 if(input.openStatusKnown&&input.openNow===true)cues.push({code:'OPEN_NOW_CONFIRMED',label:'Open now',kind:'CONTEXT'});
 if(input.distinctRecentChoices!==null&&input.distinctRecentChoices>=20&&input.recentChoiceWindowDays>0&&input.recentChoiceWindowDays<=7)cues.push({code:'POPULAR_WITH_LOCAL_DINERS',label:'Popular with local diners this week',kind:'SOCIAL_PROOF'});
 if(input.userMood){const labels={comfort:'Comfort food',energized:'Something energizing',adventurous:'Try something new',light:'A lighter option',social:'Good for sharing'} as const;cues.push({code:'MOOD_MATCH',label:labels[input.userMood],kind:'CONTEXT'});}
 return cues;
};
export const DECISION_SHORTLIST_LIMIT=3;
export const DIETARY_SAFETY_POLICY='Dietary restrictions and allergens must be explicitly provided by the user and confirmed from restaurant/menu data. Never infer them from country, language, name, or culture.';
