local unit = 8

return table.freeze({
	unit = unit,
	inset = 24,
	gap = 16,
	titleHeight = 56,
	titleSize = 42,
	headerRule = 64,
	pageWidth = 1116,
	compactWidth = 580,
	pageHeight = 580,
	snap = function(value: number, step: number?): number
		local cell = step or unit
		return math.round(value / cell) * cell
	end,
})
