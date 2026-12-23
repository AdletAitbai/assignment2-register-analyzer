# Assignment 2: Registers, Addressing Modes, Processor Flags, and Bitwise Operations

## A. Project Overview

This project implements a NASM x86-64 assembly program (`src/register_analyzer.asm`) developed and verified in SASM. The purpose of the Register and Memory Operations Analyzer is to demonstrate how the x86-64 processor organizes general-purpose and special-purpose registers, calculates memory addresses across different addressing modes, updates arithmetic flags in `RFLAGS`, and performs bitwise manipulation on individual bits.

Summary of implemented functionality:
- Loading 8-bit, 16-bit, and 64-bit data into general-purpose registers and testing sub-register overlaps (`RAX`, `EAX`, `AX`, `AH`, `AL`).
- Observing special-purpose registers (`RIP`, `RSP`, `RBP`, `RFLAGS`) step by step in the SASM debugger.
- Implementing register, immediate, direct, register-indirect, based-indexed, and displacement-indexed memory addressing over a 64-bit integer array.
- Triggering and inspecting `ZF`, `CF`, `SF`, and `OF` after arithmetic instructions.
- Executing `AND`, `OR`, `XOR`, and `NOT` on 8-bit operands and storing every calculated result in memory.

---

## B. Register Organization

### General-Purpose Registers and Register Relationships

General-purpose registers (`RAX`, `RBX`, `RCX`, `RDX`, `RSI`, `RDI`, `R8`–`R15`) are used for arithmetic, logical operations, loop counters, and memory indexing. The four primary legacy registers can be accessed as 64-bit, 32-bit, 16-bit, or 8-bit sub-registers sharing the same underlying bits:

| 64-bit | Lower 32-bit | Lower 16-bit | High 8-bit (bits 8–15) | Low 8-bit (bits 0–7) |
| :--- | :--- | :--- | :--- | :--- |
| `RAX` | `EAX` | `AX` | `AH` | `AL` |
| `RBX` | `EBX` | `BX` | `BH` | `BL` |
| `RCX` | `ECX` | `CX` | `CH` | `CL` |
| `RDX` | `EDX` | `DX` | `DH` | `DL` |

#### Sub-Register Experiment Results

| Step | Instruction | Resulting `RAX` | Effect on Larger Register |
| :--- | :--- | :--- | :--- |
| 1 | `mov rax, 0x123456789ABCDEF0` | `0x123456789ABCDEF0` | Loads all 64 bits of `RAX` |
| 2 | `mov al, 0x55` | `0x123456789ABCDE55` | Overwrites bits 0–7; upper 56 bits remain unchanged |
| 3 | `mov ax, 0x1122` | `0x123456789ABC1122` | Overwrites bits 0–15; upper 48 bits remain unchanged |
| 4 | `mov eax, 0xAABBCCDD` | `0x00000000AABBCCDD` | Overwrites bits 0–31 and **clears upper 32 bits to zero** |

**Why writing to `EAX` clears the upper 32 bits of `RAX`:**  
In x86-64 architecture, modifying an 8-bit (`AL`/`AH`) or 16-bit (`AX`) sub-register leaves the remaining upper bits untouched for backwards compatibility. However, any instruction that writes to a 32-bit register (`EAX`, `EBX`, etc.) automatically **zero-extends** the result into the full 64-bit register, clearing bits 32–63. This rule eliminates false data dependencies on the previous upper 32 bits, allowing modern out-of-order processors to perform register renaming cleanly without partial-register stalls.

### Special-Purpose and Segment Registers

Unlike general-purpose registers (`RAX`, `RBX`, `RCX`, `RDX`, `RSI`, `RDI`, `R8`–`R15`) used for general calculations, the following registers serve dedicated control, stack, or segmentation roles:

| Register | Category | Role / Purpose |
| :--- | :--- | :--- |
| `RIP` | Special-purpose | **Instruction Pointer** — holds the memory address of the next instruction to execute. |
| `RFLAGS` | Special-purpose | **Processor Flags** — stores status flags (`ZF`, `CF`, `SF`, `OF`, etc.) and control flags describing CPU state. |
| `RSP` | Special-purpose | **Stack Pointer** — points to the current top of the call stack. |
| `RBP` | Special-purpose | **Base Pointer** — marks the base of the current stack frame for referencing local variables and parameters. |
| `CS` | Segment | **Code Segment** — identifies the segment containing executable machine instructions. |
| `DS` | Segment | **Data Segment** — historically identifies the default segment for program data. |
| `SS` | Segment | **Stack Segment** — identifies the memory segment used by stack operations. |
| `ES` | Segment | **Extra Segment** — secondary data segment used in string/memory operations. |

*(In 64-bit flat memory mode, segment registers `CS`, `DS`, `SS`, and `ES` are managed by the operating system and are not modified in user-level x86-64 programs.)*

**How `RIP` changes during execution:**  
When stepping through the program in SASM, `RIP` automatically advances after each instruction by the exact byte length of the executed machine instruction (for instance, a 10-byte 64-bit `mov` increases `RIP` by 10 bytes, while a 2-byte `mov al, 0x55` increases `RIP` by 2 bytes). On control-flow instructions such as `call`, `jmp`, or `ret`, `RIP` is loaded with the target address.

### Register Verification Screenshots

**Initial 64-bit value in `RAX` (with `RIP`, `RSP`, `RFLAGS`):**
![Initial RAX](docs/screenshots/01_reg_initial.png)

**After modifying `AL` (`0x55`):**
![After AL](docs/screenshots/02_reg_after_al.png)

**After modifying `AX` (`0x1122`):**
![After AX](docs/screenshots/03_reg_after_ax.png)

**After modifying `EAX` (`0xAABBCCDD`) — upper 32 bits zeroed:**
![After EAX](docs/screenshots/04_reg_after_eax.png)

---

## C. Addressing Modes

### Register vs. Immediate Addressing

In NASM syntax (`instruction destination, source`), **register addressing** reads from and writes directly to CPU registers, whereas **immediate addressing** encodes a fixed constant directly inside the instruction itself.

| Instruction | Addressing Mode | Destination | Source | Explanation |
| :--- | :--- | :--- | :--- | :--- |
| `mov rax, rbx` | Register addressing | `RAX` | `RBX` | Copies the value stored in register `RBX` into `RAX`. |
| `mov rcx, 100` | Immediate addressing | `RCX` | `100` | Loads the decimal constant `100` directly into `RCX`. |
| `mov rdx, 0x1234` | Immediate addressing | `RDX` | `0x1234` | Loads the hexadecimal constant `0x1234` directly into `RDX`. |

### Memory Addressing and Effective Address Calculation

The array `numbers dq 10, 20, 30, 40, 50` holds five 64-bit integers (`dq`), meaning each element occupies **8 bytes** in memory.

In x86-64, the CPU calculates the effective memory address using the general formula:

`Effective Address = Base + (Index * Scale) + Displacement`

- **Base:** a register holding the starting address of the structure (`RBX`, loaded with `lea rbx, [numbers]`).
- **Index:** a register holding the element position (`RCX`).
- **Scale:** element size multiplier (`1`, `2`, `4`, or `8`; here `8` because each `dq` element is 8 bytes).
- **Displacement:** a fixed constant byte offset added to the address (such as `+ 8`).

| Task | Addressing Mode | Instruction | Effective Address | Value Loaded | Stored Variable |
| :--- | :--- | :--- | :--- | :---: | :--- |
| 1 | Direct memory | `mov rax, [numbers]` | `numbers` (`+0`) | `10` | `addr_direct` |
| 2 | Register indirect | `mov rax, [rbx]` | `RBX` (`+0`) | `10` | `addr_indirect` |
| 3 | Based-indexed | `mov rax, [rbx + rcx*8]` (`rcx=2`) | `RBX + 2*8` (`+16`) | `30` | `addr_based_idx` |
| 4a | Displacement (Base + Disp) | `mov rax, [rbx + 8]` | `RBX + 8` (`+8`) | `20` (`numbers[1]`) | `elem_second` |
| 4b | Displacement + Indexed | `mov rax, [rbx + rcx*8 + 8]` (`rcx=1`) | `RBX + 1*8 + 8` (`+16`) | `30` (`numbers[2]`) | `elem_third` |
| 4c | Displacement + Indexed | `mov rax, [rbx + rcx*8 + 8]` (`rcx=3`) | `RBX + 3*8 + 8` (`+32`) | `50` (`numbers[4]`) | `elem_fifth` |

### Memory Verification Screenshot

![Memory Addressing](docs/screenshots/05_addressing_memory.png)

---

## D. Processor Flags

Arithmetic instructions automatically update status bits inside `RFLAGS`:
- **ZF (Zero Flag):** Set to `1` when the result of an operation is `0`.
- **CF (Carry Flag):** Set to `1` when an unsigned addition produces a carry-out from the most significant bit (MSB) or an unsigned subtraction requires a borrow.
- **SF (Sign Flag):** Equals the MSB of the result (`1` means negative in two's complement representation).
- **OF (Overflow Flag):** Set to `1` when a signed arithmetic result exceeds the representable signed range for that operand width.

### Flag Analysis Table

| Operation | Result | ZF | CF | SF | OF |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `25 - 25` (64-bit) | `0` | `1` | `0` | `0` | `0` |
| `3 - 5` (16-bit) | `0xFFFE` | `0` | `1` | `1` | `0` |
| `127 + 1` (8-bit) | `0x80` | `0` | `0` | `1` | `1` |

### Why Each Operation Produces Its Flag Combination

1. **`25 - 25` (`ZF = 1`):** Subtracting 25 from 25 yields `0`. Because all bits in `RAX` are zero, `ZF` is set to `1`. No borrow occurs (`CF = 0`), the MSB is `0` (`SF = 0`), and the result stays within signed limits (`OF = 0`).
2. **`3 - 5` in 16-bit `AX` (`CF = 1`, `SF = 1`):** In unsigned 16-bit arithmetic, subtracting `5` from `3` requires a borrow from bit 16, setting `CF = 1` and wrapping around to `0xFFFE` (`65534`). In binary, `0xFFFE` is `1111 1111 1111 1110`, so its MSB (bit 15) is `1`, which directly sets `SF = 1`. Interpreted as signed arithmetic, `3 - 5 = -2`, which fits cleanly inside the 16-bit signed range (`-32768` to `+32767`), so `OF = 0`.
3. **`127 + 1` in 8-bit `AL` (`OF = 1`, `SF = 1`, `CF = 0`):** The maximum positive signed 8-bit integer is `+127` (`0x7F = 0111 1111`). Adding `1` gives `0x80` (`1000 0000`), which is `-128` in signed two's complement. Because adding two positive numbers produced a negative sign bit, `OF = 1` and `SF = 1`.
4. **Signed Overflow (`OF`) vs. Unsigned Carry (`CF`):** The processor runs the same binary arithmetic regardless of how software interprets the numbers and updates `CF` and `OF` independently. `CF` detects out-of-range **unsigned** results (for unsigned 8-bit, `127 + 1 = 128` fits in `0..255`, so `CF = 0`). `OF` detects sign corruption in **signed** two's complement arithmetic (for signed 8-bit, `127 + 1` crosses `+127` into `-128`, so `OF = 1`).

### RFLAGS Verification Screenshots

**Part A — Zero Flag (`25 - 25 = 0`):**
![Zero Flag](docs/screenshots/06_flag_zf.png)

**Parts B & C — Carry Flag and Sign Flag (`3 - 5 = 0xFFFE`):**
![Carry and Sign Flags](docs/screenshots/07_flag_cf_sf.png)

**Part D — Overflow Flag (`127 + 1 = 0x80`):**
![Overflow Flag](docs/screenshots/08_flag_of.png)

---

## E. Bitwise Operations

Using 8-bit operands `bit_a = 0x3C` (`00111100`) and `bit_b = 0x0F` (`00001111`) in `AL`:

| Operation | Operand A | Operand B | Result | 8-bit Binary Operation | Stored Variable |
| :--- | :---: | :---: | :---: | :--- | :--- |
| `AND` | `0x3C` | `0x0F` | `0x0C` | `00111100 & 00001111 = 00001100` | `res_and` |
| `OR` | `0x3C` | `0x0F` | `0x3F` | `00111100 \| 00001111 = 00111111` | `res_or` |
| `XOR` | `0x3C` | `0x0F` | `0x33` | `00111100 ^ 00001111 = 00110011` | `res_xor` |
| `NOT` | `0x3C` | — | `0xC3` | `~00111100 = 11000011` | `res_not` |

- **`AND`:** Compares each pair of bits and outputs `1` only when **both** bits are `1`. Only bits 2 and 3 remain set (`00001100` = `0x0C`). Commonly used for masking or clearing specific bits.
- **`OR`:** Outputs `1` when **at least one** of the corresponding bits is `1`. Bits 0, 1, 2, 3, 4, and 5 are set in the result (`00111111` = `0x3F`). Commonly used to turn on specific flags or bits.
- **`XOR`:** Outputs `1` only where the two corresponding bits **differ**. Bits 0, 1, 4, and 5 differ between `0x3C` and `0x0F`, giving `00110011` (`0x33`). Used for toggling bits and zeroing registers (`xor rax, rax`).
- **`NOT`:** Unary operation that flips every bit (`0 → 1`, `1 → 0`), inverting `00111100` into `11000011` (`0xC3`).
- **Why `NOT` does not modify processor flags:** By x86-64 ISA specification, `NOT` performs a pure bitwise one's-complement inversion rather than a comparison or arithmetic test. Leaving `RFLAGS` untouched lets programs invert a bitmask without overwriting status flags from a previous instruction.

### Bitwise Operation Screenshots

**AND (`0x0C`):**
![Bitwise AND](docs/screenshots/09_bitwise_and.png)

**OR (`0x3F`):**
![Bitwise OR](docs/screenshots/10_bitwise_or.png)

**XOR (`0x33`):**
![Bitwise XOR](docs/screenshots/11_bitwise_xor.png)

**NOT (`0xC3`) and all bitwise results in memory:**
![Bitwise NOT](docs/screenshots/12_bitwise_not_all.png)

---

## F. Instructions to Compile and Run

### Environment Configuration
- **IDE:** SASM (SimpleASM)
- **Assembler:** NASM
- **Mode / Architecture:** `x64` (x86-64)
- **Source File:** `src/register_analyzer.asm`

### How to Open, Assemble, and Run in SASM
1. Open **SASM**.
2. Go to **Settings → Settings → Build**, select **Mode: `x64`** and **Assembler: `NASM`**, then click **OK**.
3. Open `src/register_analyzer.asm` via **File → Open**.
4. Click **Build** (`Ctrl + F9`) to assemble and link the program.
5. Run with **Build and Run** (`F9`), or debug with **Debug → Debug** (`F5`):
   - Place breakpoints on the lines immediately following the target instructions.
   - Open **Debug → Show registers** and **Debug → Show memory** to verify register values, `RFLAGS`, and stored memory variables.

---

## G. Reflection

In this assignment, I learned how CPU registers work in x86-64. I saw in SASM that one big register like `RAX` has smaller parts like `EAX`, `AX`, and `AL`. When I changed `AL` or `AX`, the other bits stayed the same. When I changed `EAX`, the top 32 bits became zero. I also learned about addressing modes. They help the program find and get data from memory. For the `numbers` array, each number is 8 bytes, so I used a base register, an index, and `+ 8` to get the right element.

Processor flags are very important because they show the result of math operations. Flags like `ZF`, `CF`, `SF`, and `OF` tell the CPU when a result is zero, negative, or too big for the register. Programs need these flags for `if` conditions and loops. I also practiced bitwise operations (`AND`, `OR`, `XOR`, and `NOT`). In real programs, people use them for bit masks, turning settings on or off, checking permissions, and making a register zero. During this work, I had a few problems. First, I wrote `section.text` without a space, and NASM gave an error. Also, in the SASM memory window, I wrote size `8` instead of `1`, so it showed too many numbers. Finally, I learned to put breakpoints on the next line after math instructions so I can see the real flags before they change.