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
  section.title { justify-content: center; }
  section.title h1 { font-size: 56px; }
  section.title p { color: #555; }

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

# Acoustic OFDM Transmission System

Sending bits through the air with a speaker and a microphone

EE-442 Wireless Receivers: Algorithms and Architectures · EPFL

<!-- TODO: names -->

---

<!-- _class: center -->

## System overview

![w:1150](img/fig_block.png)

**N = 512** subcarriers · **B = 2 kHz** (Δf = 3.9 Hz) · CP **256** samples (128 ms) · f<sub>c</sub> = **8 kHz**
Frame: 500-symbol BPSK preamble → 1 training symbol → 50 QPSK data symbols

---

## Baseline & phase tracking

- **Channel 1:** BER < 1 % from **12 dB** SNR, error-free from 17 dB
- **Tracker:** 4th-power phase estimate, common correction (weighted by |Ĥ|²) + ¼ per subcarrier
- **Channel 2:** error-free symbols **8 → 45** with tracking; fails when the phase step exceeds **45°**

![h:285](img/base_1.png) ![h:285](img/base_2.png) ![h:285](img/base_3.png)

---

<!-- _class: split -->

## Phase tracking on channel 2, in detail

- Tracked phase follows the true phase over **938°** of rotation
- Fails once the step per symbol passes **45°**: Δf > 1/(8T) ≈ **0.33 Hz**
- The offset grows to ~0.4 Hz, a tenth of the 3.9 Hz spacing → **ICI** lowers the SINR even after ideal correction

![h:265](img/phase_track.png) ![h:265](img/phase_step.png)
![h:265](img/phase_cfo.png) ![h:265](img/phase_sinr.png)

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

<!-- _class: center -->

## Spectral efficiency

$$
\eta = \frac{M_b\,N\,N_d}{B\,[\,T_p + (N_t+N_d)\,T\,]} = \frac{2\cdot512\cdot50}{2000\,[\,0.5 + 51\cdot0.384\,]} \approx \mathbf{1.27\ bit/s/Hz}
$$

**2.55 kbit/s** over a 20.1 s frame · the CP costs ⅓ of each symbol

![h:370](img/fig_eta_scenarios.png)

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

**Thank you — questions?**
