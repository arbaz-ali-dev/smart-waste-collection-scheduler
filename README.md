# Smart Waste Collection Scheduler — 8086 Assembly

![Assembly](https://img.shields.io/badge/8086-Assembly-red)
![EMU8086](https://img.shields.io/badge/EMU8086-MASM-orange)
![Project](https://img.shields.io/badge/COAL-Semester_Project-green)

A menu-driven **8086 Assembly Language** program (EMU8086 / MASM) that schedules
waste collection for a city. It registers areas, tracks each area's **waste
quantity (kg)** and **pending days**, combines both into a **priority score**,
and sorts areas so the most urgent one is collected first — the way a real
collection scheduler should work.

> **COAL (Computer Organization & Assembly Language) semester project** —
> Riphah International University, Sahiwal.

## The idea

Sorting by waste quantity alone is not enough: an area with less waste that
has been waiting for days can become more urgent than a fresh, heavy one.
This scheduler fixes that with a weighted priority score:

```
Priority Score = Waste (kg) + Pending Days × 10
```

One pending day counts as 10 kg of waste. So an area with **50 kg pending for
4 days (score 90)** is collected before an area with **80 kg collected today
(score 80)**.

| Score | Priority |
|---|---|
| ≥ 80 | **High** |
| 50 – 79 | **Medium** |
| < 50 | **Low** |

## Features

```
1. Add Area                        Register an area with waste + pending days
2. Update Waste & Pending Days     Update an area (it becomes Pending again)
3. View All Areas                  Waste, days, score, priority, status
4. Sort by Priority (High to Low)  Bubble sort by priority score
5. Mark Area as Collected          Clears waste/days, status = Collected
6. Show Collection Report          Totals + the NEXT collection (highest score)
7. Exit
```

- Up to **10 areas**, names up to 14 characters
- Waste and pending days are word-sized numbers (0–65535)
- Scores are recalculated before every display, sort and report — never stale
- Collected areas get score 0, so they sink to the bottom automatically

## How to run

1. Open **EMU8086**
2. File → Open → `SmartWasteScheduler.asm`
3. Click **Emulate** (or Compile → Emulate)
4. Choose an option from the menu

The code uses the standard `.MODEL SMALL` / `.STACK 100H` / `END MAIN`
format, so it also assembles with MASM/TASM.

## Sample run (verified)

```
Enter area name: Area A   Waste: 80 kg   Pending days: 0   -> Score 80, High
Enter area name: Area B   Waste: 25 kg   Pending days: 0   -> Score 25, Low
Enter area name: Area C   Waste: 60 kg   Pending days: 0   -> Score 60, Medium

Sort by Priority -> Area A (80), Area C (60), Area B (25)

Collection Report:
Total areas: 3   Pending: 3   Collected: 0
Total pending waste: 165 kg
*** NEXT COLLECTION - HIGHEST PRIORITY ***
Area: Area A - Score: 80 - High
```

## How it works

### Data structures — 5 parallel arrays

```asm
AREA_COUNT    DB 0
AREA_NAMES    DB 10 * 16 DUP('$')   ; 10 slots x 16 bytes, '$'-terminated
WASTE_QTY     DW 10 DUP(0)          ; waste in kg
PENDING_DAYS  DW 10 DUP(0)          ; days since last collection
STATUS        DB 10 DUP(0)          ; 0 = Pending, 1 = Collected
SCORE         DW 10 DUP(0)          ; Waste + Days*10 (Collected = 0)
```

Index `i` in every array belongs to the same area, so during sorting **all
five arrays are swapped together** — otherwise names and data would mismatch.

### Concepts demonstrated

| Concept | Where it is used |
|---|---|
| **Arrays & indexing** | `WASTE_QTY[SI]`, `STATUS[BP]`, parallel-array access |
| **Registers** | AX calculations, BX index, CX loop counter, DX string pointer, SI/DI/BP offsets |
| **Loops** | `LOOP` instruction in display, report counting and bubble sort |
| **CMP & conditional jumps** | `JE / JAE / JB / JA / JBE` for menu, priority levels and swap decisions |
| **Bubble sort** | Descending by score, swapping all 5 arrays together |
| **Procedures** | `ADD_AREA`, `UPDATE_AREA`, `DISPLAY_AREAS`, `SORT_AREAS`, `MARK_COLLECTED`, `COLLECTION_REPORT`, `CALC_ALL_SCORES`, `PRINT_NUM`, `READ_NUM` and more |
| **DOS interrupts** | `INT 21H` — AH=09H print string, AH=01H read char, AH=02H print char, AH=4CH exit |
| **Number I/O** | ASCII → number (`result = result*10 + digit`); number → ASCII (divide by 10, stack reversal) |
| **String handling** | Character-by-character input with `'$'` terminator for DOS printing |

## Project structure

```
smart-waste-collection-scheduler/
├── SmartWasteScheduler.asm              Complete program (single file)
├── SmartWasteScheduler-Project-Report.md  Project report
└── README.md
```

## What I learned

- How parallel arrays model records when there are no structs
- Why sorting must swap every related array, not just the key
- Weighted priority: combining two real-world factors into one sortable score
- Converting between ASCII digits and numbers without library functions
- Structuring a large assembly program into procedures

## Author

**Arbaz Ali** — BSCS student, Riphah International University, Sahiwal.
More projects: [github.com/arbaz-ali-dev](https://github.com/arbaz-ali-dev)

**Keywords:** 8086 assembly project, EMU8086, MASM, COAL project, bubble sort
in assembly, DOS interrupts INT 21H, waste collection scheduler, priority
scheduling, assembly language semester project.
