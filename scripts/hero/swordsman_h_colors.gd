extends RefCounted
## ART-018. The colours swapped in the H swordsman of ART-017 (assets/hero_h/swordsman_h), copied from the art
## drop's pack/colors.json: MAIN[main colour] and TIER[tier] are lists of [from, to] (rrggbb), the same numbers
## as Eco.HERO_MAIN and Eco.HERO_TIER pick from HeroColors for the other looks. The sheet is drawn in main colour
## 0 and tier 2, so those two swap nothing. Only these seven source colours are swapped; hair, face, sash, gloves
## and the blade's trail keep theirs.

const MAIN_NAMES: Array[String] = ["米白", "绿", "红", "紫", "青"]
const MAIN := [
	[],
	[["c59671", "467254"], ["f2cc93", "79b56a"], ["ffebba", "c2e991"]],
	[["c59671", "9a3834"], ["f2cc93", "e25637"], ["ffebba", "ffac68"]],
	[["c59671", "69477c"], ["f2cc93", "a269af"], ["ffebba", "e4a5d0"]],
	[["c59671", "246979"], ["f2cc93", "40acb1"], ["ffebba", "94e8d9"]],
]
const TIER := [
	[["ce7526", "713a29"], ["ffb635", "a55e35"], ["ffe377", "d49755"], ["fff8dd", "ffd99a"]],
	[["ce7526", "99909f"], ["ffb635", "dad6db"], ["ffe377", "fff8f2"], ["fff8dd", "ffffff"]],
	[],
	[["ce7526", "9a2428"], ["ffb635", "ed4432"], ["ffe377", "ff8851"], ["fff8dd", "ffd092"]],
]
