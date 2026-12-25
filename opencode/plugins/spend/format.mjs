const WEEKDAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

function pad(value) {
  return String(value).padStart(2, "0")
}

function formatReset(kind, resetsAt) {
  const date = new Date(resetsAt)
  if (Number.isNaN(date.getTime())) return undefined
  const time = `${pad(date.getHours())}:${pad(date.getMinutes())}`
  if (kind === "rolling") return time
  if (kind === "weekly") return `${WEEKDAYS[date.getDay()]} ${time}`
  return `${MONTHS[date.getMonth()]} ${date.getDate()}`
}

export function goMeterLines(go) {
  if (!go) return []
  const meters = [
    ["Rolling", "rolling", go.rolling],
    ["Weekly", "weekly", go.weekly],
    ["Monthly", "monthly", go.monthly],
  ]
  return meters.map(([label, kind, meter]) => {
    if (!meter || !Number.isFinite(meter.percent)) return `${label}: unavailable`
    const limited = meter.limited ? " · limited" : ""
    const reset = formatReset(kind, meter.resetsAt)
    const resets = reset ? ` · resets ${reset}` : ""
    return `${label}: ${meter.percent}%${limited}${resets}`
  })
}

export function formatShare(part, month) {
  if (part === undefined || month === undefined) return "unavailable"
  if (month <= 0) return "0% of month"
  return `${Math.round((part / month) * 100)}% of month`
}
