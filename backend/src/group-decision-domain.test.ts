import test from 'node:test';
import assert from 'node:assert/strict';
import { isGroupMealEligible, scoreGroupMeal, type GroupFoodPreference, type GroupMealCandidate } from './group-decision-domain.js';

const meal: GroupMealCandidate = {
  price: 250, cuisine: 'Türk', mealType: 'Öğle', ingredients: ['mercimek', 'su', 'tuz'],
  allergens: [], isVegetarian: true, isVegan: true, isHalal: true, isGlutenFree: true,
};
const preference = (overrides: Partial<GroupFoodPreference> = {}): GroupFoodPreference => ({
  favoriteCuisines: [], preferredMealTypes: [], dislikedIngredients: [], allergens: [],
  vegetarian: false, vegan: false, halalOnly: false, glutenFree: false, lactoseFree: false,
  ...overrides,
});

test('group meal respects the shared budget intersection', () => {
  assert.equal(isGroupMealEligible(meal, [preference()], 100, 300), true);
  assert.equal(isGroupMealEligible(meal, [preference()], 251, 300), false);
});

test('a declared allergen excludes the meal for the whole group', () => {
  assert.equal(isGroupMealEligible({ ...meal, allergens: ['süt'] }, [preference({ allergens: ['SÜT'] })], 0, 500), false);
});

test('missing allergen data is not treated as safe when a member declares an allergy', () => {
  assert.equal(isGroupMealEligible(meal, [preference({ allergens: ['fıstık'] })], 0, 500), false);
});

test('dietary restrictions are hard constraints for every member', () => {
  assert.equal(isGroupMealEligible({ ...meal, isVegan: false }, [preference({ vegan: true })], 0, 500), false);
  assert.equal(isGroupMealEligible({ ...meal, isHalal: false }, [preference({ halalOnly: true })], 0, 500), false);
});

test('disliked ingredients are excluded and unknown ingredient data is conservative', () => {
  assert.equal(isGroupMealEligible(meal, [preference({ dislikedIngredients: ['mercimek'] })], 0, 500), false);
  assert.equal(isGroupMealEligible({ ...meal, ingredients: [] }, [preference({ dislikedIngredients: ['mercimek'] })], 0, 500), false);
});

test('preference matching gives deterministic shared ranking points', () => {
  assert.equal(scoreGroupMeal(meal, [preference({ favoriteCuisines: ['Türk'], preferredMealTypes: ['Öğle'] })]), 5);
});

test('lactose-free preference requires ingredient data and excludes dairy ingredients', () => {
  assert.equal(isGroupMealEligible({ ...meal, ingredients: [] }, [preference({ lactoseFree: true })], 0, 500), false);
  assert.equal(isGroupMealEligible({ ...meal, ingredients: ['mercimek', 'su'] }, [preference({ lactoseFree: true })], 0, 500), true);
  assert.equal(isGroupMealEligible({ ...meal, ingredients: ['mercimek', 'süt'] }, [preference({ lactoseFree: true })], 0, 500), false);
  assert.equal(isGroupMealEligible({ ...meal, ingredients: ['mercimek'], allergens: ['milk'] }, [preference({ lactoseFree: true })], 0, 500), false);
});
