# 🎮 **Minesweeper FPGA – Basys 3 (VHDL Implementation)**

Project ini merupakan implementasi penuh permainan **Minesweeper** pada FPGA **Basys 3 (Artix-7)** menggunakan **bahasa VHDL**. Seluruh proses game mulai dari pembacaan input keyboard PS/2, pemrosesan logika permainan, hingga rendering tampilan VGA dibangun menggunakan **rangkaian digital paralel tanpa CPU** dan tanpa software-level processing.

Game berjalan secara real-time pada resolusi **VGA 640×480 @ 60 Hz** dan semua elemen grafis digambar melalui sistem logika hardware.

---

## 🎯 **Tujuan Proyek**

* Mengimplementasikan permainan Minesweeper menggunakan **logika digital murni**.
* Menggunakan **keyboard PS/2** sebagai input kontrol navigasi & aksi pemain.
* Menampilkan permainan secara penuh melalui **VGA 640×480**.
* Mengelola state permainan:

  * membuka tile
  * memasang flag
  * mendeteksi bom
  * menampilkan kondisi menang/kalah
* Membuat rendering grafis berbasis pixel secara real-time.

---

# 👥 **Penulis**

Proyek ini dikembangkan oleh mahasiswa **Teknik Komputer – Universitas Brawijaya**:

| Nama                     | NIM             |
| ------------------------ | --------------- |
| Abdillah Fatah Suryanto  | 245150300111008 |
| Christama Ezra Yudianto  | 245150307111009 |
| Jahzeel Erason Nicodemus | 245150300111002 |
| Layla ‘Afifah Ramadhani  | 245150301111007 |
| Salwa Hafizhah Zhahirah  | 245150301111006 |
| Zaskia Fitri Nur Azizah  | 245150300111005 |

---

# 🧩 **Arsitektur Sistem**

Sistem terdiri dari tiga subsistem utama:

## **1. Input Handling (PS/2 Keyboard)**

Menangani seluruh input dari keyboard PS/2:

* Membaca sinyal **PS2_CLK** dan **PS2_DATA**
* Melakukan **debounce** untuk menghilangkan glitch
* Menerjemahkan scan code menjadi aksi:

  * WSAD (navigasi)
  * ENTER (open tile)
  * SPACE (flag)
  * ESC, Y, N (menu & reset)

**Modul terkait:**

* `ps2_keyboard.vhd`
* `debounce.vhd`
* `ctrl_key_decoder.vhd`

---

## **2. Game Logic Controller**

Merupakan pusat kendali Minesweeper, dibangun sebagai **Finite State Machine (FSM)** dengan state:

* IDLE
* MOVE_CURSOR
* OPEN_TILE
* FLAG_TILE
* CHECK_MINE
* REDRAW
* WIN / LOSE

**Modul terkait:**

* `ctrl_game_block.vhd`
* `cl_check.vhd` → perhitungan jumlah bom sekitar
* `cl_mines.vhd` → peta bom & status tile
* `ctrl_rounds_rom.vhd` → ROM angka (counter)
* `ctrl_8x16_rom.vhd` → ROM font
* `cl_square.vhd`, `cl_text.vhd`, `cl_borders.vhd` → modul grafis

---

## **3. Video Generator (VGA 640×480)**

Menghasilkan sinyal VGA:

* Pixel coordinate X, Y
* HSYNC & VSYNC
* Sinyal display enable
* Timing VGA standard 640×480 @ 60Hz

**Modul inti:**
`vga_ctrl640x480.vhd`

---

# 🔄 **Alur Kerja Sistem (Ringkas)**

```
Keyboard PS/2
        ↓
ps2_keyboard → debounce → ctrl_key_decoder
        ↓ (menjadi sinyal WSAD, ENTER, SPACE, ...)
ctrl_game_block (FSM Minesweeper)
        ↓
Hitung bom → update tile → cek win/lose
        ↓
Modul grafis (square, borders, text, number)
        ↓
vga_ctrl640x480
        ↓
Output VGA (RGB + HSYNC + VSYNC)
```

### Penjelasan

1. **Input diterima** dari keyboard PS/2 → difilter → di-decode.
2. **Game FSM** memproses aksi (move, open, flag, check mine).
3. **Grafis dibangun pixel-by-pixel** berdasarkan kondisi permainan.
4. **VGA controller** menampilkan gambar pada layar secara real-time.

---

# 🧠 **Penjelasan Modul (Detailed Summary)**

### ✔ `top_minesweeper.vhd`

* Modul top-level
* Menghubungkan hardware (PS2, VGA, reset, LED) dengan seluruh logic.
* Menginstansiasi:

  * `ctrl_main_block`
  * Clock 25 MHz untuk VGA

---

### ✔ `ctrl_main_block.vhd`

* Menghubungkan tiga blok utama:

  1. **Keyboard Controller**
  2. **VGA Controller**
  3. **Game Logic Controller**
* Mengirim koordinat pixel & input user ke game logic
* Meneruskan output RGB ke VGA

---

### ✔ `ctrl_key_decoder.vhd`

* Mengubah PS/2 scan code → sinyal logika:

  ```
  wsad, enter, space, Y, N, Esc
  ```
* Digunakan untuk navigasi & aksi player.

---

### ✔ `ps2_keyboard.vhd`

* Membaca frame PS/2 11 bit
* Verifikasi parity & timing
* Menghasilkan byte scan code yang stabil

---

### ✔ `debounce.vhd`

* Membersihkan sinyal input dari glitch / noise
* Sangat penting pada sinyal PS2_CLK & PS2_DATA

---

### ✔ `vga_ctrl640x480.vhd`

* Menghasilkan timing VGA standard:

  ```
  640 active
  16 front porch
  96 sync
  48 back porch
  Total: 800 pixel per line
  ```
* Output:

  * `HSYNC`
  * `VSYNC`
  * `pixel_x`, `pixel_y`
  * `disp` (display enable)

---

### ✔ `ctrl_game_block.vhd` (Game Engine)

* Menyimpan peta bom
* Menyimpan state tile (open, close, flagged)
* Menghitung jumlah bom sekitar tile
* Mengontrol kondisi WIN/LOSE
* Menggambar semua objek grafis ke layar

---

# 📁 **Struktur File dan Modul (Hierarchy Lengkap)**

```
top_minesweeper (top_minesweeper.vhd)
│
└── x_MAIN_BLOCK : ctrl_main_block (ctrl_main_block.vhd)
    │
    ├── x_keyboard : ctrl_key_decoder (ctrl_key_decoder.vhd)
    │   │
    │   └── x_key : ps2_keyboard (ps2_keyboard.vhd)
    │       ├── debounce_ps2_clk : debounce (debounce.vhd)
    │       └── debounce_ps2_data : debounce (debounce.vhd)
    │
    ├── x_vga_ctrl640x480 : vga_ctrl640x480 (vga_ctrl640x480.vhd)
    │
    └── x_ctrl_game_block : ctrl_game_block (ctrl_game_block.vhd)
        │
        ├── x_check : cl_check (cl_check.vhd)
        │
        ├── x_mines : cl_mines (cl_mines.vhd)
        │   ├── x_rounds : ctrl_rounds_rom (ctrl_rounds_rom.vhd)
        │   └── x_char_rom2 : ctrl_8x16_rom (ctrl_8x16_rom.vhd)
        │
        ├── x_square : cl_square (cl_square.vhd)
        │
        ├── x_borders : cl_borders (cl_borders.vhd)
        │
        └── x_text : cl_text (cl_text.vhd)
            ├── x_select_text : cl_select_text (cl_select_text.vhd)
            └── x_char_rom : ctrl_8x16_rom (ctrl_8x16_rom.vhd)
```

---

# 📚 **Sumber / Referensi**

Proyek ini mengadaptasi struktur dan ide dari:
**Kapitanov (hukenovs), MinesweeperFPGA, GitHub, 2018**
[https://github.com/hukenovs/MinesweeperFPGA/tree/master/src](https://github.com/hukenovs/MinesweeperFPGA/tree/master/src)