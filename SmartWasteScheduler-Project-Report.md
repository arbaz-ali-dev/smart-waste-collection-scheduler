# Smart Waste Collection Scheduler

## 8086 Assembly Language Project Report

| | |
|---|---|
| **Project Title** | Smart Waste Collection Scheduler |
| **Course / Subject** | Computer Organization & Assembly Language (COAL) |
| **Student Name** | Arbaz Ali |
| **Program** | BSCS |
| **University** | Riphah International University, Sahiwal |
| **Date** | December 2026 |
| **Roll No. / Section** | *(fill in before submission)* |
| **Submitted To** | *(teacher's name — fill in before submission)* |

---

## 1. Abstract

Smart Waste Collection Scheduler is a menu-driven 8086 Assembly Language program that manages waste collection for residential areas. It registers areas, records the quantity of waste (in kg) in each area **and the number of days since the area was last collected**, and combines both facts into a single priority score, so that the most urgent area is always collected first.

The project is built around five parallel arrays — one each for area names, waste quantities, pending days, collection status and priority score — and demonstrates the core ideas of the course: arrays, loops, sorting, conditional jumps, procedures, and DOS interrupts. The complete program is contained in a single file, `SmartWasteScheduler.asm`, and runs in EMU8086.

This project is different from the earlier WasteWise project: WasteWise ranked areas by waste quantity alone and allowed 5 areas. This scheduler ranks by **waste quantity + pending days**, allows **10 areas**, tracks **Pending / Collected status**, and produces a **collection report**.

---

## 2. Objectives

1. To register areas and record their waste quantities and pending days using arrays.
2. To calculate a priority score from waste quantity and pending days.
3. To display all registered areas with their waste, days, score, priority level and status.
4. To update the waste quantity and pending days of any area after they change.
5. To sort areas by priority score (highest to lowest) using Bubble Sort.
6. To mark an area as Collected after the truck visits it, clearing its waste.
7. To produce a collection report: total, pending and collected areas, total pending waste, and the next area to collect.
8. To demonstrate arrays, loops, sorting, conditional jumps and procedures in 8086 Assembly.

---

## 3. Problem Statement

In a residential area, waste is not equal everywhere, and it does not wait equally either. Some areas produce far more waste than others, and some areas have been waiting for days while others were collected yesterday. Collection trucks usually visit areas in a fixed order, so a dirty area that has also been waiting longest can be left until last, while a clean, recently collected area is visited unnecessarily.

Ranking by waste alone does not solve this: a 50 kg area waiting for 4 days is more urgent than an 80 kg area that filled up today. This scheduler solves the problem by keeping a live record of waste **and** pending days per area, combining them into one score, and always ranking areas by that score. The collection team can see at a glance which area needs the truck first, which areas are already done, and how much waste is still waiting.

---

## 4. System Overview

The program runs in a loop and shows a main menu. The user picks an option by pressing a single digit (1–7). After each option finishes, the menu appears again until the user chooses Exit.

### 4.1 Main Menu

| Option | Function |
|---|---|
| 1 | Add Area — register a new area name, its waste in kg, and its pending days |
| 2 | Update Waste & Pending Days — change the waste and days of an existing area (back to Pending) |
| 3 | View All Areas — list every area with waste, days, score, priority and status |
| 4 | Sort by Priority (High to Low) — Bubble Sort, descending by priority score |
| 5 | Mark Area as Collected — set status to Collected, waste and days to 0 |
| 6 | Show Collection Report — totals, pending/collected counts, total pending waste, next collection |
| 7 | Exit |

### 4.2 Design Decisions (confirmed before building)

| Decision | Choice | Reason |
|---|---|---|
| How many areas? | **10 areas** | Easy to manage, yet more realistic and impressive than 5 |
| Priority on what basis? | **Waste quantity + pending days (both)** | Waste alone leaves an old pending area behind; days make the scheduler behave like a real one |

### 4.3 Limits

- Maximum **10 areas** (`MAX_AREAS EQU 10` — can be increased by changing one value).
- Area name: maximum **14 characters**.
- Waste quantity: **0 – 65535 kg** (a 16-bit word).
- Pending days: **0 – 65535** (normally 0–30).

---

## 5. Tools and Environment

| Item | Detail |
|---|---|
| Language | 8086 Assembly Language |
| Assembler / Emulator | EMU8086 |
| Program model | `.MODEL SMALL`, `.STACK 100H` |
| Input / Output | DOS interrupts, `INT 21H` |
| Source file | `SmartWasteScheduler.asm` (single file, ~1,030 lines) |

### How to Run (EMU8086)

1. Open EMU8086.
2. File → Open → `SmartWasteScheduler.asm`.
3. Click **Emulate** (or Compile → Emulate).
4. Use the menu: press `1` to add an area, `3` to view, `4` to sort, `5` to mark collected, `6` for the report.

---

## 6. System Design

### 6.1 Data Structures — Five Parallel Arrays

The five most important data items are stored as parallel arrays: the name, waste, days, status and score at index `i` always belong to the same area.

```asm
AREA_COUNT    DB 0
AREA_NAMES    DB 10 * 16 DUP('$')   ; 10 slots x 16 bytes, '$'-terminated names
WASTE_QTY     DW 10 DUP(0)          ; 10 words
PENDING_DAYS  DW 10 DUP(0)          ; 10 words, days since last collection
STATUS        DB 10 DUP(0)          ; 10 bytes, 0 = Pending, 1 = Collected
SCORE         DW 10 DUP(0)          ; 10 words, Waste + Days*10 (Collected = 0)
```

Example in memory after three areas are added:

| Index | Area name | Waste | Days | Score | Priority | Status |
|---|---|---|---|---|---|---|
| 0 | Area A | 80 kg | 0 | 80 | High | Pending |
| 1 | Area B | 25 kg | 0 | 25 | Low | Pending |
| 2 | Area C | 60 kg | 0 | 60 | Medium | Pending |

Because the arrays are parallel, **sorting must swap all five arrays together**. If only the scores were swapped, the names would end up attached to the wrong quantities. `SORT_AREAS` therefore swaps the score word, the waste word, the days word, the status byte and the 16-byte name slot, all at the same time.

### 6.2 Priority Score and Priority Levels

```
Score = Waste (kg) + Pending Days x 10
```

One pending day counts the same as 10 kg of waste. The weighting is a deliberate, explainable choice: it is strong enough that waiting matters, but a very heavy fresh area can still outrank a light old one.

| Score | Priority |
|---|---|
| >= 80 | **High** |
| 50 – 79 | **Medium** |
| < 50 | **Low** |

The score is never stored once and trusted afterwards. `CALC_ALL_SCORES` recomputes it for every area before each display, sort and report, so the score can never go stale after an update or a collection. Collected areas always get a score of 0, so they sink to the bottom when sorted and can never be chosen as the next collection.

### 6.3 Program Flow

```
Start
  |
  v
Print title banner + formula
  |
  v
Show main menu, read choice (1-7)
  |
  +-- 1 --> ADD_AREA --------------+
  +-- 2 --> UPDATE_AREA -----------+
  +-- 3 --> DISPLAY_AREAS ---------+
  +-- 4 --> SORT_AREAS ------------+--> back to menu
  +-- 5 --> MARK_COLLECTED --------+
  +-- 6 --> COLLECTION_REPORT -----+
  +-- 7 --> Print goodbye, exit to DOS
  |
  +-- other -> "Invalid choice", back to menu
```

### 6.4 Procedures

| Procedure | Purpose |
|---|---|
| `MAIN` | Sets up the data segment, prints the banner and formula, runs the menu loop |
| `ADD_AREA` | Reads an area name (char by char, max 14), its waste and its pending days; stores all four values, sets status to Pending, calculates the score, increments `AREA_COUNT` |
| `UPDATE_AREA` | Shows the list, reads an area number, validates it (1 – count), stores the new waste and days, puts the area back to Pending, recalculates its score |
| `CALC_ALL_SCORES` | Recomputes `SCORE` for every area: `Waste + Days*10`, or 0 if Collected |
| `PRINT_PRIORITY` | Prints `High`, `Medium` or `Low` for the score in `AX` (80 / 50 thresholds) |
| `DISPLAY_AREAS` | Loops over all areas and prints `1. Area A - 80 kg - 0 days - Score: 80 - High - Pending` |
| `SORT_AREAS` | Bubble Sort, descending by score — swaps all five parallel arrays together |
| `MARK_COLLECTED` | Validates the area number, rejects an already-collected area, otherwise sets status to Collected and clears waste, days and score to 0 |
| `COLLECTION_REPORT` | Counts pending and collected areas, sums pending waste, and finds the highest-score pending area by linear scan |
| `PRINT_NUM` | Prints the unsigned number in `AX` as decimal digits |
| `READ_NUM` | Reads a decimal number from the keyboard until Enter |
| `NEWLINE` | Prints carriage return + line feed |

---

## 7. Key Algorithms

### 7.1 Priority Score — `CALC_ALL_SCORES`

```
for i = 0 to COUNT-1:
    if STATUS[i] = Collected:
        SCORE[i] = 0
    else:
        SCORE[i] = WASTE_QTY[i] + PENDING_DAYS[i] * 10
```

In Assembly the multiplication is `MOV AX, PENDING_DAYS[SI]` followed by `MUL BX` with `BX = 10`, then `ADD AX, WASTE_QTY[SI]`. It runs before every display, sort and report, so no other procedure has to remember to update the score.

### 7.2 Reading a Number — `READ_NUM`

The keyboard returns ASCII characters, so `'5'` arrives as 53, not 5. The procedure converts each digit and builds the number:

```
result = 0
repeat:
    key = read character (echoed)
    if key == Enter: stop
    if key is a digit:
        digit  = key - '0'
        result = result * 10 + digit
return result
```

Non-digit keys are ignored, so a typing mistake cannot crash the program.

### 7.3 Printing a Number — `PRINT_NUM`

Division by 10 gives the digits in reverse order, so the remainders are pushed on the stack and then popped off to print them in the correct order:

```
if AX == 0: print '0'
else:
    while AX != 0:
        push (AX % 10)      ; remainder = one digit
        AX = AX / 10
    while stack not empty:
        print pop() + '0'
```

### 7.4 Bubble Sort (Descending by Score) — `SORT_AREAS`

```
passes = COUNT - 1
repeat passes times:
    for j = 0 to (passes remaining - 1):
        if SCORE[j] < SCORE[j+1]:
            swap SCORE[j]  <-> SCORE[j+1]
            swap WASTE[j]  <-> WASTE[j+1]
            swap DAYS[j]   <-> DAYS[j+1]
            swap STATUS[j] <-> STATUS[j+1]   (one byte)
            swap NAME[j]   <-> NAME[j+1]     (all 16 bytes)
```

After each pass the largest remaining score has moved to its final position, so the next pass can compare one fewer pair. With at most 10 areas this is simple and easy to follow — the right choice for a small list.

### 7.5 Next Collection — `COLLECTION_REPORT`

The report first counts pending areas and sums only their waste (collected areas contribute nothing), then finds the next collection with a single linear scan:

```
max = SCORE[0], max_index = 0
for i = 1 to COUNT-1:
    if SCORE[i] > max:
        max = SCORE[i], max_index = i
```

Only a strictly greater value replaces the maximum (`JBE` skips equal values), so if two areas tie, the first one registered is shown — a fair and predictable rule. If no area is pending, the report says "All areas collected! No pending work." instead of naming an area.

### 7.6 Collection Status — `MARK_COLLECTED`

```
read area number, validate 1 - COUNT
if STATUS[area] = Collected: show "already Collected", stop
else:
    STATUS[area] = 1
    WASTE_QTY[area] = 0
    PENDING_DAYS[area] = 0
    SCORE[area] = 0
```

Clearing the waste is deliberate: the area is clean now, so it should no longer count in the total pending waste. Updating the area later (option 2) puts it back to Pending with its new waste and days.

---

## 8. Concepts Demonstrated

| Course concept | Where it appears in the code |
|---|---|
| Arrays | Five parallel arrays (`AREA_NAMES`, `WASTE_QTY`, `PENDING_DAYS`, `STATUS`, `SCORE`), accessed by index: `WASTE_QTY[SI]`, `STATUS[BP]` |
| Registers | `AX` for calculations, `BX` for index/serial, `CX` for loop counts, `DX` for string pointers, `SI` for word offsets, `DI` for name offsets, `BP` for byte index |
| Loops | `LOOP` instruction in display, report counting, and both Bubble Sort loops |
| CMP | Score comparison in sort and priority, validation of menu choice and area number |
| Conditional jumps | `CMP` with `JE / JAE / JB / JA / JBE` — menu choice, priority levels, swap decision, maximum search, already-collected check |
| Sorting | Bubble Sort, descending by priority score, in `SORT_AREAS` |
| Procedures | Twelve procedures, each with one job; registers are saved with `PUSH`/`POP` where needed |
| DOS interrupts | `INT 21H` — `AH=09H` print string, `AH=01H` read character, `AH=02H` print character, `AH=4CH` exit |
| String handling | Name input character by character, terminated with `'$'` for `AH=09H` |
| Number I/O | ASCII ↔ number conversion in `READ_NUM` and `PRINT_NUM` |

---

## 9. Testing and Sample Output

The program was tested with three areas. The sorting logic, the priority scores and the totals were checked by hand against the program's output.

**Input:** Area A 80 kg, 0 days; Area B 25 kg, 0 days; Area C 60 kg, 0 days.

**Before sorting (option 3):**

```
--- Registered Areas ---
1. Area A - 80 kg - 0 days - Score: 80 - High - Pending
2. Area B - 25 kg - 0 days - Score: 25 - Low - Pending
3. Area C - 60 kg - 0 days - Score: 60 - Medium - Pending
```

**After sorting (option 4, then option 3):**

```
Areas sorted by priority (High to Low).
--- Registered Areas ---
1. Area A - 80 kg - 0 days - Score: 80 - High - Pending
2. Area C - 60 kg - 0 days - Score: 60 - Medium - Pending
3. Area B - 25 kg - 0 days - Score: 25 - Low - Pending
```

**Collection report (option 6):**

```
--- Collection Report ---
Total areas: 3
Pending areas: 3
Collected areas: 0
Total pending waste: 165 kg
*** NEXT COLLECTION - HIGHEST PRIORITY ***
Area: Area A - Score: 80 - High
Collection order = sorted list (option 4, then option 3).
```

**After marking Area A as Collected (option 5, then option 6):**

```
Area marked as Collected. Waste cleared (0 kg).
--- Collection Report ---
Total areas: 3
Pending areas: 2
Collected areas: 1
Total pending waste: 85 kg
*** NEXT COLLECTION - HIGHEST PRIORITY ***
Area: Area C - Score: 60 - Medium
```

**Pending days changing the order — the key test of this design:**

```
Area D: 50 kg, 4 days  ->  Score = 50 + 4x10 = 90 -> High
Area A: 80 kg, 0 days  ->  Score = 80 -> High
Sort ke baad order: Area D (90), Area A (80), Area C (60)
```

Only 50 kg despite that, Area D comes first, because it has been waiting for 4 days. This is the behaviour that waste-only ranking cannot produce.

**Checks performed:**

| Test | Expected | Result |
|---|---|---|
| Add area with empty name | Area not added, warning shown | Pass |
| Add an 11th area | "List is full" message | Pass |
| Update with area number 0 or 9 | "Invalid area number" | Pass |
| Sort with fewer than 2 areas | "Need at least 2 areas to sort" | Pass |
| Display / report with no areas | "No areas registered yet" | Pass |
| Score and priority (80→High, 60→Medium, 25→Low) | Matches thresholds | Pass |
| Sort order, next collection, total (80 + 25 + 60) | A, C, B; next A; 165 kg | Pass |
| Pending days push (50 kg + 4 days = 90) | D overtakes A | Pass |
| Mark collected, then report | Pending 2, collected 1, pending waste 85 kg, next C | Pass |
| Mark an already-collected area again | "already Collected" message | Pass |

---

## 10. Limitations

1. **Maximum 10 areas.** This keeps the program simple for a lab project; raising `MAX_AREAS` raises the limit, but the name array size must grow with it.
2. **Data is not saved.** Areas are lost when the program exits — there is no file handling. Saving to a file is listed under Future Work.
3. **Names are short (14 characters).** Long area names are cut off at 14 characters.
4. **No negative or decimal quantities.** Waste is a whole number of kilograms, 0–65535; days are whole days.
5. **The days weight (x10) is fixed.** It is a sensible, explainable choice, but a real city might weight waiting time differently for different areas.
6. **Single-user, keyboard-only.** There is no graphical interface; interaction is through the DOS text screen.

---

## 11. Future Work

- Save and load areas from a file, so records survive between runs.
- Let the user change the days weight (the `x10`) at run time, or set a different weight per area type (residential vs. market).
- Record the actual date of the last collection per area instead of a day count typed by hand.
- Add a low-priority warning, e.g. flag areas below a score threshold as "no visit needed today".
- Allow more than 10 areas, or make the limit configurable at run time.

---

## 12. Conclusion

Smart Waste Collection Scheduler shows how a real management problem — deciding which area to collect first — can be solved with the basic building blocks of Assembly Language, once the right quantity is defined. Five parallel arrays hold the data, a single formula (`Waste + Days x 10`) turns two facts into one comparable score, loops walk through the arrays, Bubble Sort ranks them, a linear scan finds the next collection, and procedures keep each job separate and readable. The result is a small, complete system: register an area, track its waste and its waiting time, mark it collected when the truck has been, and always know where the truck should go next.

---

## Appendix — Source Code

The full, commented source code is in **`SmartWasteScheduler.asm`** (same folder as this report). The file is organized as: header comment (including the confirmed design and the score formula) → `.MODEL SMALL` → `.DATA` (messages and the five arrays) → `.CODE` (`MAIN` plus the twelve procedures) → `END MAIN`. The README file in the same folder (`README.md`) gives the short version: how to run it, the data layout, and viva points.
