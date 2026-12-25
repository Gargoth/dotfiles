import assert from "node:assert/strict"
import { test } from "node:test"
import { formatShare, goMeterLines } from "./format.mjs"

test("formats Go allowance meters with reset labels", () => {
  const lines = goMeterLines({
    rolling: { percent: 17, limited: false, resetsAt: new Date(2026, 11, 25, 16, 0).getTime() },
    weekly: { percent: 11, limited: false, resetsAt: new Date(2026, 11, 28, 13, 0).getTime() },
    monthly: { percent: 69, limited: false, resetsAt: new Date(2027, 0, 7, 9, 44).getTime() },
  })

  assert.deepEqual(lines, [
    "Rolling: 17% · resets 16:00",
    "Weekly: 11% · resets Mon 13:00",
    "Monthly: 69% · resets Jan 7",
  ])
})

test("marks limited Go allowance meters", () => {
  const resetsAt = new Date(2026, 11, 25, 16, 0).getTime()
  const lines = goMeterLines({
    rolling: { percent: 100, limited: true, resetsAt },
    weekly: { percent: 0, limited: false, resetsAt },
    monthly: { percent: 0, limited: false, resetsAt },
  })

  assert.equal(lines[0], "Rolling: 100% · limited · resets 16:00")
})

test("shows unavailable for missing Go meter data", () => {
  const resetsAt = new Date(2026, 11, 25, 16, 0).getTime()
  const lines = goMeterLines({
    rolling: { limited: false, resetsAt },
    weekly: undefined,
    monthly: undefined,
  })

  assert.deepEqual(lines, [
    "Rolling: unavailable",
    "Weekly: unavailable",
    "Monthly: unavailable",
  ])
})

test("formats local spend share as a percentage of the month", () => {
  assert.equal(formatShare(5, 100), "5% of month")
  assert.equal(formatShare(2, 100), "2% of month")
  assert.equal(formatShare(0, 0), "0% of month")
  assert.equal(formatShare(5, 0), "0% of month")
  assert.equal(formatShare(undefined, 100), "unavailable")
  assert.equal(formatShare(5, undefined), "unavailable")
})
