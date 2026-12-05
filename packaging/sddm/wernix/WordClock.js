// The time in words, to the nearest five minutes, in English and in Urdu (Urdu script, right to left).
//   phrase(date, "en")  ->  "twenty past eleven"
//   phrase(date, "ur")  ->  "گیارہ بج کر بیس منٹ"
// Both read the hours and minutes of the Date you give them and nothing else.
.pragma library

const EN_NUM = ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"];
const EN_MIN = { 5: "five", 10: "ten", 15: "quarter", 20: "twenty", 25: "twenty-five" };

// Urdu hour names 1..12 (index = hour % 12, so 0 is twelve) and minute names.
const UR_NUM = ["بارہ", "ایک", "دو", "تین", "چار", "پانچ", "چھ", "سات", "آٹھ", "نو", "دس", "گیارہ"];
const UR_MIN = { 5: "پانچ", 10: "دس", 20: "بیس", 25: "پچیس" };

// [hour (0..11) the words speak of, minutes past or to it, "o" | "past" | "half" | "to"] after rounding.
function slot(date) {
    let total = date.getHours() * 60 + date.getMinutes();
    total = Math.round(total / 5) * 5;                 // 11:58 reads as twelve o'clock
    const h = Math.floor(total / 60) % 24, m = total % 60;
    return { h: h % 12, m };
}

function english(date) {
    const { h, m } = slot(date);
    const next = EN_NUM[(h + 1) % 12];
    if (m === 0) return EN_NUM[h] + " o'clock";
    if (m === 30) return "half past " + EN_NUM[h];
    if (m < 30) return EN_MIN[m] + " past " + EN_NUM[h];
    return EN_MIN[60 - m] + " to " + next;
}

function urdu(date) {
    const { h, m } = slot(date);
    const next = UR_NUM[(h + 1) % 12];
    if (m === 0) return UR_NUM[h] + " بجے";
    if (m === 15) return "سوا " + UR_NUM[h] + " بجے";
    if (m === 30) return (h === 1 ? "ڈیڑھ" : h === 2 ? "ڈھائی" : "ساڑھے " + UR_NUM[h]) + " بجے";
    if (m === 45) return "پونے " + next + " بجے";
    if (m < 30) return UR_NUM[h] + " بج کر " + UR_MIN[m] + " منٹ";
    return next + " بجنے میں " + UR_MIN[60 - m] + " منٹ";
}

function phrase(date, lang) { return lang === "ur" ? urdu(date) : english(date); }
