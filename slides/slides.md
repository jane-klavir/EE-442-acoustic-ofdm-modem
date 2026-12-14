---
marp: true
theme: default
paginate: true
size: 16:9
title: Acoustic OFDM Transmission System
style: |
  section {
    background: #ffffff;
    color: #222;
    font-family: "Helvetica Neue", Helvetica, Arial, sans-serif;
    font-size: 26px;
    padding: 48px 64px 56px 64px;
    justify-content: center;
  }
  h1 { color: #111; font-size: 44px; margin-bottom: 0.2em; }
  h2 {
    color: #111; font-size: 36px; margin: 0 0 0.5em 0;
    padding-bottom: 0.2em; border-bottom: 3px solid #c8102e;
    display: inline-block; align-self: flex-start;
  }
  strong { color: #c8102e; }
  ul { margin: 0.2em 0; }
  li { margin: 0.3em 0; }
  p { margin: 0.4em 0; }
  p:has(img) { text-align: center; margin: 0.3em 0; line-height: 0; }
  p:has(img) img { margin: 5px 5px; }
  table { font-size: 22px; border-collapse: collapse; margin: 0.3em auto; }
  th { background: #f3f3f3; color: #111; }
  th, td { border: none; border-bottom: 1px solid #ddd; padding: 8px 18px; }
  section::after { color: #999; font-size: 16px; }
  footer { color: #999; font-size: 14px; }

  /* title slide */
  section.title { justify-content: center; padding-left: 96px; }
  section.title h1 {
    font-size: 72px; letter-spacing: -1px; margin: 0.1em 0 0.3em 0;
    padding-bottom: 0.25em; border-bottom: 5px solid #c8102e; display: inline-block;
  }
  section.title p { margin: 0.2em 0; }
  section.title p:first-of-type {
    color: #c8102e; font-size: 20px; font-weight: 600;
    letter-spacing: 2px; text-transform: uppercase;
  }
  section.title h1 + p { font-size: 34px; color: #222; margin-top: 0.4em; }
  section.title p:last-of-type { font-size: 22px; color: #777; }

  /* two side-by-side panels, each: h3, list, figures */
  section.twocol {
    display: grid;
    grid-template-columns: 41% 1fr;
    grid-template-rows: auto auto auto 1fr;
    column-gap: 40px;
    align-items: start;
    align-content: center;
  }
  section.twocol h2 { grid-column: 1 / -1; grid-row: 1; justify-self: start; }
  section.twocol h3 {
    font-size: 26px; margin: 0 0 0.2em 0; color: #111;
    padding-left: 12px; border-left: 5px solid #c8102e;
  }
  section.twocol ul { font-size: 22px; margin: 0; padding-left: 1.1em; }
  section.twocol li { margin: 0.2em 0; }
  section.twocol h3:nth-of-type(1) { grid-column: 1; grid-row: 2; }
  section.twocol ul:nth-of-type(1) { grid-column: 1; grid-row: 3; }
  section.twocol p:nth-of-type(1)  { grid-column: 1; grid-row: 4; }
  section.twocol h3:nth-of-type(2) { grid-column: 2; grid-row: 2; }
  section.twocol ul:nth-of-type(2) { grid-column: 2; grid-row: 3; }
  section.twocol p:nth-of-type(2)  { grid-column: 2; grid-row: 4; }

  /* centred text paragraphs */
  section.center p { text-align: center; }

  /* text left, figures right */
  section.split {
    display: grid;
    grid-template-columns: 34% 1fr;
    grid-template-rows: auto 1fr;
    column-gap: 32px;
    align-items: center;
  }
  section.split h2 { grid-column: 1 / -1; justify-self: start; }
  section.split ul { font-size: 24px; }

  /* image table with column / row labels */
  section.gallery table { margin: 0 auto; font-size: 22px; }
  section.gallery tr, section.gallery th, section.gallery td {
    background: #fff !important; border: none; padding: 2px 6px; text-align: center;
  }
  section.gallery th { color: #111; font-weight: 600; }
  section.gallery td:first-child { font-weight: 600; color: #c8102e; text-align: right; }
  section.gallery p { text-align: center; }

  /* tighter table */
  section.compact table { font-size: 20px; }
  section.compact th, section.compact td { padding: 5px 14px; }
footer: EE-442 Wireless Receivers · Acoustic OFDM
---

<!-- _class: title -->
<!-- _paginate: false -->
<!-- _footer: "" -->

EE-442 · Wireless Receivers: Algorithms and Architectures

# Acoustic OFDM System

by Erva Mutlu and Jane Klavir

EPFL · 15 December 2026

---

<!-- _class: center -->

## System overview

![w:1150](img/fig_block.png)

**N = 512** subcarriers · **B = 2 kHz** (Δf = 3.9 Hz) · CP **256** samples (128 ms) · f<sub>c</sub> = **8 kHz**
Frame: 500-symbol BPSK preamble → 1 training symbol → 50 QPSK data symbols

---

<!-- _class: twocol -->

## Baseline vs phase tracking

### Task 1 · Baseline on channel 1

- **Channel 1:** flat and static, only added noise
- At **100 dB SNR** (ideal): all 51 200 bits correct
- SNR sweep: BER < 1 % from **12 dB**, error-free from 17 dB

![h:245](img/base_1.png)

### Task 2 · Phase tracking on channel 2

- **Channel 2:** also flat, but a growing frequency offset keeps rotating the phase
- **Fix:** each symbol, measure how far the points have rotated and turn them back
- Error-free symbols **8 → 45**; fails once the rotation per symbol exceeds **45°**

![h:245](img/base_2.png) ![h:245](img/base_3.png)

---

## Why phase tracking fails on channel 2

- **Tracked vs true phase:** follows **938°** of rotation, then slips onto a neighbouring QPSK point and, with no further reference symbol, never recovers
- **Frequency offset:** rises to ~0.4 Hz, past the tracking limit Δf = 1/(8T) ≈ **0.33 Hz**
- **Residual SINR:** drops even with ideal phase correction, as the offset is ~10 % of the 3.9 Hz spacing → **ICI**

![h:290](img/phase_track.png) ![h:290](img/phase_cfo.png) ![h:290](img/phase_sinr.png)

---

<!-- _class: compact -->

## Emulated channels 2–5

![h:310](img/chan_1.png) ![h:310](img/chan_2.png) ![h:310](img/chan_3.png)

| Ch | Impairment | Effect on QPSK |
|---|---|---|
| 2 | Growing frequency offset (0.01 → 0.39 Hz) | Breaks tracking at symbol 46 |
| 3 | Echoes at 6 / 12 ms, inside the CP | BER = 0 |
| 4 | 40 dB notch over 48 % of subcarriers | BER = **24 %** floor |
| 5 | Resonance + 9.5 dB gain bursts every 20 symbols | BER = 0 (phase only) |

---

<!-- _class: compact -->

## Spectral efficiency

$$
\eta = \frac{M_b\,N\,N_d}{B\,[\,T_p + (N_t+N_d)\,T\,]} = \frac{2\cdot512\cdot50}{2000\,[\,0.5 + 51\cdot0.384\,]} \approx \mathbf{1.27\ bit/s/Hz}
$$

**2.55 kbit/s** over a 20.1 s frame. Three overheads keep η below M<sub>b</sub> = 2:
CP **⅓** of each symbol · training **1/51** of the symbols · preamble **0.5 s** per frame (η = 1.31 without it)

| Change | Reduces / increases | Limitation |
|---|---|---|
| 16-QAM | M<sub>b</sub> = 4: η × 2 | needs higher SNR and gain tracking (ch 5) |
| Shorter CP | CP overhead | must stay longer than the channel's echoes |
| More subcarriers N | CP overhead | smaller Δf, more sensitive to frequency offset (ch 2) |
| More data symbols N<sub>d</sub> | training + preamble share | the channel drifts over a longer frame |
| Shorter preamble | T<sub>p</sub> | weaker frame synchronization |

---

<!-- _class: center -->

## Over-the-air setup

![h:470](img/photo_setup.jpg)

Speaker → ~50 cm across a wooden desk → microphone · AGC and noise suppression off

---

<!-- _class: split -->

## Real acoustic channel

- **50.3 dB** in-band SNR, ~50 cm
- **51 200 bits, BER = 0** at the full 1.27 bit/s/Hz
- 11.4 dB ripple over 7–9 kHz, notch near 7.5 kHz
- Echoes die out within **21 ms** ≪ 128 ms CP
- Static over 20 s: phase within 2.5°, gain 0.18 dB RMS
- Tracking: worst phase error **41° → 19°**, SNR 18.3 → 20.4 dB

![h:250](img/real_1.png) ![h:250](img/real_2.png)
![h:270](img/real_3.png) ![h:270](img/real_4.png)

---

## Extension 1 · Channel estimation

| Method | Overhead | η | BER static | BER moving |
|---|---|---|---|---|
| Single training | 5 % | 1.20 | 0.75 % | 55.5 % |
| Periodic (K = 5) | 20 % | 1.01 | 0.18 % | 38.6 % |
| Comb pilots, linear (P = 2) | 50 % | 0.63 | 1.49 % | 1.23 % |
| Comb pilots, DFT (P = 2) | 50 % | 0.63 | **0.04 %** | **0.57 %** |

- Moving mic (~1 cm/s): Doppler 0.25–0.48 Hz, phase steps up to 66° > 45°
- Only per-symbol pilots survive; **DFT interpolation** recovers narrow notches that linear interpolation smooths out

---

<!-- _class: gallery -->

## Extension 1 · Static vs moving microphone

| | Single training | Periodic (K = 5) | Comb, linear | Comb + DFT |
|---|---|---|---|---|
| Static | ![h:205](img/ce_s_single.png) | ![h:205](img/ce_s_periodic.png) | ![h:205](img/ce_s_comblin.png) | ![h:205](img/ce_s_combdft.png) |
| Moving | ![h:205](img/ce_m_single.png) | ![h:205](img/ce_m_periodic.png) | ![h:205](img/ce_m_comblin.png) | ![h:205](img/ce_m_combdft.png) |

Moving the microphone smears training-based estimates; **comb pilots keep the clusters**

---

## Extension 2 · Throughput

Periodic training (K = 10) · sweep modulation, CP and bandwidth (Δf kept at 3.9 Hz)

| | Configuration | Rate | BER |
|---|---|---|---|
| Baseline | QPSK, 2 kHz, CP 128 ms | 2.39 kbit/s | ≈ 0 |
| Best < 1 % BER | 16-QAM, 8 kHz, CP 64 ms | **20.8 kbit/s** | 0.89 % |
| Best < 10 % BER | 64-QAM, 6 kHz, CP 64 ms | **23.4 kbit/s** | 3.00 % |

- Wider band: free across the 4–12 kHz speaker passband
- CP 64 ms: **+19 %** for free; 32 ms causes ISI
- Limits: ~20 dB per-subcarrier SNR, ~64 ms reverberation

---

<!-- _class: split -->

## Extension 3 · Image transmission

- 64 × 64 grayscale, 32 768 bits
- Size header × 5, majority vote: **7 / 7**
- A flipped MSB = black/white dot
- **Interleaving** turns notch streaks into scattered dots
- 16-QAM @ 6 kHz: **3.1 s** vs 13.6 s → **4.4× faster**, 3× fewer errors

![h:188](img/img_1.png) ![h:188](img/img_2.png) ![h:188](img/img_3.png) ![h:188](img/img_4.png)
![h:188](img/img_5.png) ![h:188](img/img_6.png) ![h:188](img/img_7.png) ![h:188](img/img_8.png)

---

## Takeaways

- Working acoustic OFDM modem: **1 % BER at 12 dB**, error-free over the air at **1.27 bit/s/Hz**
- Phase tracking is limited to **±45° per symbol** — it needs periodic references
- The real room is gentle in delay (echoes < 21 ms) → the 128 ms CP is oversized
- Pilots in every symbol keep a **moving** microphone working
- Higher-order QAM, wider band and shorter CP give **~10× throughput** (23.4 kbit/s)

<br>

**Thank you!**
