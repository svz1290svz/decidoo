import assert from 'node:assert/strict';
import test from 'node:test';
import {buildDecisionCues,DECISION_SHORTLIST_LIMIT} from './decision-experience.js';
test('social proof requires real minimum volume in the last seven days',()=>{
 const base={verifiedMenu:false,priceCheckedAt:null,restaurantConfirmedDietaryInfo:false,openStatusKnown:false,openNow:null,userMood:undefined};
 assert.equal(buildDecisionCues({...base,distinctRecentChoices:19,recentChoiceWindowDays:7}).some(c=>c.kind==='SOCIAL_PROOF'),false);
 assert.equal(buildDecisionCues({...base,distinctRecentChoices:20,recentChoiceWindowDays:7}).some(c=>c.kind==='SOCIAL_PROOF'),true);
 assert.equal(buildDecisionCues({...base,distinctRecentChoices:100,recentChoiceWindowDays:30}).some(c=>c.kind==='SOCIAL_PROOF'),false);
});
test('trust cues require evidence and confirmed open status',()=>{
 const cues=buildDecisionCues({verifiedMenu:true,priceCheckedAt:new Date('2027-01-01T00:00:00Z'),restaurantConfirmedDietaryInfo:true,distinctRecentChoices:null,recentChoiceWindowDays:7,openStatusKnown:true,openNow:false},new Date('2027-01-02T00:00:00Z'));
 assert.deepEqual(cues.map(c=>c.code),['VERIFIED_MENU','PRICE_RECENTLY_CHECKED','DIETARY_INFO_CONFIRMED']);
});
test('first decision screen is capped at three options',()=>assert.equal(DECISION_SHORTLIST_LIMIT,3));
