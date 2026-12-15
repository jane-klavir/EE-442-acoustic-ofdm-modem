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
    grid-template-columns: 37% 1fr;
    grid-template-rows: auto auto auto 1fr;
    column-gap: 24px;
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
  section.twocol p:nth-of-type(1)  { grid-column: 1; grid-row: 3 / 5; align-self: end; }
  section.twocol h3:nth-of-type(2) { grid-column: 2; grid-row: 2; }
  section.twocol ul:nth-of-type(2) { grid-column: 2; grid-row: 3; }
  section.twocol p:nth-of-type(2)  { grid-column: 2; grid-row: 3 / 5; align-self: end; margin-bottom: 40px; }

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
  section.small ul { font-size: 21px; }
  section.se > p:first-of-type { font-size: 19px; color: #555; text-align: center; margin: 4px 0; }
  section.se .katex-display, section.se mjx-container { margin: 8px 0; }
  section.se td:first-child { white-space: nowrap; }
  section.se table { font-size: 18px; margin-top: 10px; }
  section.se th, section.se td { padding: 4px 12px; }
  section.tight table { font-size: 17px; margin-top: 4px; }
  section.tight th, section.tight td { padding: 1px 12px; line-height: 1.3; }
  section.small li { margin: 2px 0; }
footer: EE-442 Wireless Receivers · Acoustic OFDM
---

<!-- _class: title -->
<!-- _paginate: false -->
<!-- _footer: "" -->

EE-442 · Wireless Receivers: Algorithms and Architectures

# Acoustic OFDM System

by Elif Erva Mutlu and Jane Klavir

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

- **Channel 1:** flat, static, AWGN
- At **100 dB SNR:** all 51 200 bits correct
- SNR sweep: BER < 1 % from **12 dB**, error-free from 17 dB

![h:330](img/base_1.png)

### Task 2 · Phase tracking on channel 2

- **Channel 2:** also flat; growing frequency offset → phase rotation
- **Fix:** measure phase error, derotate
- **Result:** first **45** symbols error-free, instead of the first **8**

![h:266](img/base_2.png) ![h:266](img/base_3.png)

---

<!-- _class: small -->

## Why phase tracking fails on channel 2

- **Phase:** tracking holds until symbol 46, then slips and never recovers
- **Frequency offset:** grows to ~0.4 Hz, beyond the tracker's **0.33 Hz** limit

![h:430](img/phase_track.png) ![h:430](img/phase_cfo.png)

---

<!-- _class: tight -->

## Emulated channels 2–5

![h:375](img/chan_1.png) ![h:375](img/chan_2.png) ![h:375](img/chan_3.png)

| Ch | Domain | Key impairment | QPSK impact |
|---|---|---|---|
| **2** *(orange)* | Phase *(Task 2)* | **CFO drift:** $0.01 \to 0.39$ Hz | Slips at **symbol 46** |
| **3** *(yellow)* | Delay **(b)** | **Echoes:** 6, 12 ms (< 128 ms CP) | **BER = 0** *(no ISI)* |
| **4** *(purple)* | Freq **(a)** | **40 dB notch** (48 % of tones) | **24 % BER** floor |
| **5** *(green)* | Freq **(a)** + Time **(c)** | Resonance + **+9.5 dB bursts** | **BER = 0** *(phase only)* |

---

<!-- _class: se -->

## Spectral efficiency

N<sub>d</sub> = 50 data · N = 512 subcarriers · QPSK (M<sub>b</sub> = 2) · B = 2 kHz · T<sub>p</sub> = 0.5 s · N<sub>t</sub> = 1 · N<sub>cp</sub> = 256 → T<sub>sym</sub> = 0.384 s

$$
\eta = \frac{N_d N M_b}{B\,[\,T_p + (N_t+N_d)\,T_{\text{sym}}\,]} = \frac{50\cdot512\cdot2}{2000\,[\,0.5 + 51\cdot0.384\,]} \approx \mathbf{1.275\ bit/s/Hz}
$$

$$
\eta = \frac{M_b}{\left(1+\frac{N_{\text{cp}}}{N}\right)\left(1+\frac{N_t}{N_d}\right)+\frac{B\,T_p}{N_d N}}
$$

| Trade-off | Gain | Limitation |
|---|---|---|
| **Higher modulation**<br>(M<sub>b</sub> > 2) | 16-QAM doubles η to **2.55** bit/s/Hz | higher SNR, tighter phase tracking, amplitude equalization (ch. 5) |
| **Shorter CP**<br>(N<sub>cp</sub>/N) | smaller (1 + N<sub>cp</sub>/N) penalty, e.g. 128 → 32 ms | ISI once the CP is shorter than the room delay spread (~20 ms) |
| **Less framing overhead**<br>(N<sub>d</sub>, N<sub>t</sub>, T<sub>p</sub>) | fixed overhead spread over more data | longer frames: channel aging, phase drift; shorter preamble: worse sync at low SNR |

---

<!-- _class: center -->

## Over-the-air setup

![h:470](img/photo_setup.jpg)

Speaker → ~50 cm across a wooden desk → microphone · AGC and noise suppression off

---

<!-- _class: split -->

## Real acoustic channel

- **50.3 dB** in-band SNR (~50 cm link)
- **51,200 bits, BER = 0** (1.27 bit/s/Hz)
- **11.4 dB** ripple (7–9 kHz), notch at 7.5 kHz
- Echoes decay in **21 ms** (≪ 128 ms CP → no ISI)
- Slow drift over 20 s: 2.5° phase, 0.18 dB gain RMS
- Tracking: max phase error **41° → 19°**, SNR 18.3 → 20.4 dB

![h:215](img/real_1.png) ![h:215](img/real_2.png)
![h:300](img/real_3.png) ![h:300](img/real_4.png)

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
