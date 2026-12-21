# Parking Lot Ticketing & Fee Calculator (emu8086)

A console-based parking lot system written in **8086 Assembly Language** for the **emu8086** emulator.
It manages vehicle entries, tracks which of the 10 slots are occupied, calculates parking fees
(including overnight stays), and reports daily revenue. Everything is stored in memory using
low-level x86 instructions, DOS interrupts and modular procedures.

> Final project requirement for **Computer Organization and Assembly Language** — BSCS 3-2

## Members

- Boisilio, Jewelle Melody
- Gatmen, Alliah
- Guiang, Stephanie Mae

## Features

| Option | Feature | What it does |
|---|---|---|
| 1 | Log Vehicle Entry | Issues a ticket and parks the vehicle in the first vacant slot. Rejects a full lot, duplicate ticket IDs and invalid input. |
| 2 | Vehicle Exit & Fee Checkout | Computes elapsed hours and the fee, prints a receipt, frees the slot and adds the fee to the daily revenue. |
| 3 | Live Parking Slot Map | Shows all 10 slots as `[OCCUPIED]` or `[VACANT]` with ticket, plate, type and entry time. |
| 4 | Search Parked Vehicle | Looks up a ticket ID and shows its details without checking it out. |
| 5 | Daily Parking Summary | Shows occupancy, vehicles served, a count per vehicle type, and total revenue. |
| 6 | Exit Program | Returns to DOS (`INT 21h, AH = 4Ch`). |

## Fee Rules

| Vehicle Type | Hourly Rate |
|---|---|
| 1 - Motorcycle | 30 |
| 2 - Sedan / Car | 50 |
| 3 - SUV / Van | 80 |

- **Same-day stay** (exit hour ≥ entry hour): `hours = exit - entry` (0 hours is charged as 1 hour)
- **Overnight stay** (exit hour < entry hour): `hours = (24 - entry) + exit`
- **Base fee** = hours × hourly rate
- **Surcharge** of **150** is added if the stay is **overnight** or **longer than 8 hours**
- **Total fee** = base fee + surcharge

**Examples**

| Vehicle | Entry | Exit | Hours | Base | Surcharge | Total |
|---|---|---|---|---|---|---|
| Sedan | 09:00 | 14:00 | 5 | 250 | 0 | **250** |
| SUV | 22:00 | 04:00 | 6 (overnight) | 480 | 150 | **630** |

## Input Rules

| Input | Allowed |
|---|---|
| Ticket ID | 1001 – 9999 (must not already be parked) |
| Plate Number | 1 – 11 characters |
| Vehicle Type | 1 – 3 |
| Entry / Exit Hour | 0 – 23 (24-hour format) |

Invalid input shows an error with the allowed range and asks again.

## Data Structure

Slot records are stored in **parallel arrays**: index 0–9 is Slot 1–10.

| Array | Definition | Purpose |
|---|---|---|
| `TICKET_IDS` | `DW 10 DUP(0)` | Active ticket ID per slot (`0` = vacant) |
| `PLATE_STRS` | `DB 120 DUP('$')` | 10 slots × 12 bytes (offset = index × 12) |
| `VEH_TYPE` | `DB 10 DUP(0)` | 1 = Moto, 2 = Sedan, 3 = SUV |
| `ENTRY_HOUR` | `DB 10 DUP(0)` | Entry hour (0–23) |
| `HOURLY_RATES` | `DW 30, 50, 80` | Rate lookup table (offset = (type − 1) × 2) |
| `SLOT_MASK` | `DW 0` | Bits 0–9 mark occupied slots |
| `TOTAL_REVENUE` | `DW 0` | Total fees collected today |

New vehicles go into the **first slot whose ticket ID is 0**, so vacated slots are reused immediately.

## Program Structure

| Procedure | Role |
|---|---|
| `MAIN` | Sets up segments and runs the menu loop |
| `LOG_ENTRY` | Option 1 |
| `PROCESS_EXIT` | Option 2 (calls `PRINT_RECEIPT`) |
| `VIEW_MAP` | Option 3 |
| `SEARCH_VEHICLE` | Option 4 |
| `VIEW_SUMMARY` | Option 5 |
| `FIND_TICKET`, `FIND_EMPTY` | Search the slots (result in `BX`, status in the Carry Flag) |
| `GET_PLATE_PTR` | `DI = PLATE_STRS + slot × 12` |
| `READ_NUM`, `READ_RANGE` | Read and validate typed numbers |
| `PRINT_STR`, `PRINT_NUM`, `PRINT_2DIG`, `PRINT_HOUR`, `PRINT_TYPE`, `PRINT_PLATE`, `PRINT_SPACES`, `PRINT_NEWLINE` | Output helpers |

## How to Run

1. Install **emu8086** (Windows).
2. Clone this repository:
   ```bash
   git clone https://github.com/my-melodie-T-T/PARKING-LOT-TICKETING-FEE-CALCULATOR-EMU8086-.git
   ```
3. Open `parking.asm` in emu8086 (**File → Open**).
4. Click **Emulate**, then **Run**.
5. Press a menu key (1–6). For other prompts, type your answer and press **Enter**.

## Sample Test Run

1. **1** → `4001`, `ABC-1234`, `2`, `9` → Ticket 4001 assigned to Slot 1
2. **1** → `4002`, `XYZ-9876`, `3`, `22` → Ticket 4002 assigned to Slot 2
3. **2** → `4001`, exit `14` → Total fee **250**
4. **2** → `4002`, exit `4` → Total fee **630** (overnight)
5. **1** → `4003`, `MTO-551`, `1`, `11` → reuses Slot 1
6. **1** → `4004`, `DEF-7788`, `2`, `13` → Slot 2
7. **3** → slot map shows 4003 and 4004
8. **5** → 2 / 10 occupied, 4 served, revenue **880**

## Files

| File | Description |
|---|---|
| `parking.asm` | Full source code |
| `README.md` | Information and Instructions |